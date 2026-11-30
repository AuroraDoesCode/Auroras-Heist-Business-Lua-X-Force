 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'cayo','Cayo Perico','Complete Cayo Preps','Reset Cayo Planning',
        {'Cayo Skip Cutscene','Cayo Mission Diagnostics','Refresh Status'},'Primary target',{'Tequila','Ruby Necklace','Bearer Bonds','Pink Diamond','Madrazo Files','Panther Statue'},true)
    h.add_field('weapons','Weapon Loadout',{'Unselected','Aggressor','Conspirator','Crackshot','Saboteur','Marksman'})
    h.add_field('truck','Supply Truck',{'Unselected','Airport','North Dock','Main Dock East','Main Dock West','Compound'})

    local A=require('auroraui_enhanced.heists.runtime_api')
    local controller='fm_mission_controller_2020'
    h.connected=true; h.last='Ready; no actions performed'; h.live_actions={}
    h.mission_status={controller=controller,checked=false}
    local function run(fn,...)
        local ok,result=pcall(fn,...)
        h.last=ok and (type(result)=='string' and result or 'Action requested; verify in game') or ('Error: '..tostring(result):gsub('^.-:%d+: ',''))
        note(h.title..': '..h.last); return ok,result
    end
    h.run=run
    local function ready(activity)
        A.ready(activity)
        assert(A.getstat('MPX_IH_SUB_OWNED')%4294967296==1336872304,'Kosatka required')
    end
    local function batch(values)
        for _,v in ipairs(values) do A.setstat(v[1],type(v[2])=='function' and v[2]() or v[2]) end
    end
    local function redraw(name,index,required)
        if not A.active(name) then assert(not required,'Open the relevant planning board first'); return false end
        local hash=A.hash(name); A.local_read(hash,index); A.local_write(name,hash,index,2); return true
    end
    local function mission_hash(name)
        ready(nil); name=name or controller
        assert(A.active(name),'Mission controller inactive: '..name)
        local own,host,reason=A.host(name)
        assert(own~=nil,'Mission host unavailable: '..tostring(reason)); assert(own,'Mission hosted by player '..tostring(host))
        return A.hash(name)
    end
    local function write_mission(fields,name)
        name=name or controller; local hash=mission_hash(name); local values={}
        for i,f in ipairs(fields) do local v=A.local_read(hash,f[1]); values[i]=assert(math.tointeger(type(f[2])=='function' and f[2](v) or f[2]),'Invalid local value') end
        for i,f in ipairs(fields) do A.local_write(name,hash,f[1],values[i]) end
    end
    function h.refresh_mission()
        local status={controller=controller,checked=true}
        local ok,err=pcall(function()
            status.threads=assert(A.threads(controller),'Thread query unavailable')
            if status.threads>0 then status.owned,status.host,status.reason=A.host(controller,true) end
        end)
        if not ok then status.error=tostring(err) end
        h.mission_status=status; h.last=status.error and 'Controller status unavailable' or ('Controller threads: '..status.threads)
        note(h.title..': '..h.last); return ok,status
    end
    local function action(label,fn) h.actions[#h.actions+1]=label; h.live_actions[label]=fn end
    local function planning(label,fn) h.planning_actions=h.planning_actions or {}; h.planning_actions[#h.planning_actions+1]=label; h.live_actions[label]=fn end
    h.actions={}; action('Mission Diagnostics',h.refresh_mission)
    local function cutscene()
        ready(true); assert(A.active(controller),'Mission controller unavailable')
        assert(assert(A.binding('CUTSCENE','IS_CUTSCENE_PLAYING',CUTSCENE and CUTSCENE.IS_CUTSCENE_PLAYING))(),'No cutscene playing')
        assert(A.binding('CUTSCENE','STOP_CUTSCENE_IMMEDIATELY',CUTSCENE and CUTSCENE.STOP_CUTSCENE_IMMEDIATELY))()
        return 'Cutscene skip requested'
    end

    local selectors={{'choice','MPX_H4CNF_TARGET'},{'weapons','MPX_H4CNF_WEAPONS'},{'truck','MPX_H4CNF_TROJAN'}}
    planning('Apply planning selections',function() ready(false); for _,v in ipairs(selectors) do A.setstat(v[2],(v[1]=='choice' and h.choice or h.field_values[v[1]])-1) end; redraw('heist_island_planning',1580,false); return 'Selections applied' end)
    planning('Read planning selections',function() ready(false); for _,v in ipairs(selectors) do local n=A.getstat(v[2])+1; if v[1]=='choice' then if h.choices[n] then h.choice=n end else for _,f in ipairs(h.fields) do if f.key==v[1] and f.items[n] then h.field_values[v[1]]=n end end end end; return 'Planning selections read' end)

    h.live_actions[h.prep]=function() ready(false); batch({
        {"MPX_H4CNF_BS_GEN", 262143},
        {"MPX_H4CNF_BS_ENTR", 63},
        {"MPX_H4CNF_BS_ABIL", 63},
        {"MPX_H4CNF_WEP_DISRP", 3},
        {"MPX_H4CNF_ARM_DISRP", 3},
        {"MPX_H4CNF_HEL_DISRP", 3},
        {"MPX_H4CNF_APPROACH", -1},
        {"MPX_H4CNF_BOLTCUT", 4424},
        {"MPX_H4CNF_UNIFORM", 5256},
        {"MPX_H4CNF_GRAPPEL", 5156},
        {"MPX_H4_MISSIONS", -1},
        {"MPX_H4_PLAYTHROUGH_STATUS", 100}
    }); redraw('heist_island_planning',1580,false); return 'Preparation updated' end
    function h.reset_planning() ready(false); batch({{'MPX_H4LOOT_CASH_I',0},{'MPX_H4LOOT_CASH_I_SCOPED',0},{'MPX_H4LOOT_CASH_C',0},{'MPX_H4LOOT_CASH_C_SCOPED',0},{'MPX_H4LOOT_COKE_I',0},{'MPX_H4LOOT_COKE_I_SCOPED',0},{'MPX_H4LOOT_COKE_C',0},{'MPX_H4LOOT_COKE_C_SCOPED',0},{'MPX_H4LOOT_GOLD_I',0},{'MPX_H4LOOT_GOLD_I_SCOPED',0},{'MPX_H4LOOT_GOLD_C',0},{'MPX_H4LOOT_GOLD_C_SCOPED',0},{'MPX_H4LOOT_WEED_I',0},{'MPX_H4LOOT_WEED_I_SCOPED',0},{'MPX_H4LOOT_WEED_C',0},{'MPX_H4LOOT_WEED_C_SCOPED',0},{'MPX_H4LOOT_PAINT',0},{'MPX_H4LOOT_PAINT_SCOPED',0},{'MPX_H4LOOT_CASH_V',0},{'MPX_H4LOOT_COKE_V',0},{'MPX_H4LOOT_GOLD_V',0},{'MPX_H4LOOT_WEED_V',0},{'MPX_H4LOOT_PAINT_V',0},{'MPX_H4CNF_BS_GEN',0},{'MPX_H4CNF_BS_ENTR',0},{'MPX_H4CNF_BS_ABIL',0},{'MPX_H4CNF_WEP_DISRP',0},{'MPX_H4CNF_ARM_DISRP',0},{'MPX_H4CNF_HEL_DISRP',0},{'MPX_H4CNF_APPROACH',0},{'MPX_H4CNF_BOLTCUT',0},{'MPX_H4CNF_UNIFORM',0},{'MPX_H4CNF_GRAPPEL',0},{'MPX_H4_MISSIONS',0},{'MPX_H4_PLAYTHROUGH_STATUS',0},{'MPX_H4CNF_TARGET',0},{'MPX_H4CNF_WEAPONS',0},{'MPX_H4CNF_TROJAN',0}}); redraw('heist_island_planning',1580,false); return 'Planning reset' end

    h.cut_min=5; h.cut_max=500
    local function board() ready(false); assert(A.active('heist_island_planning'),'Open the relevant heist planning board first') end
    function h.apply_cuts() board(); for i=1,4 do local v=assert(math.tointeger(h.cuts[i])); assert(v>=5 and v<=500 and v%5==0,'Invalid cut'); A.global_write(1980570+831+56+i,v) end; return 'Board cuts applied' end
    function h.read_cuts() board(); for i=1,4 do local v=A.global_read(1980570+831+56+i); if v>=5 and v<=500 and v%5==0 then h.cuts[i]=v end end; h.preset=3; return 'Board cuts read' end
    function h.reset_cuts() for i=1,4 do h.cuts[i]=25 end; h.preset=1; return h.apply_cuts() end

    action('Instant Finish',function() assert(assert(A.binding('STREAMING','IS_IPL_ACTIVE',STREAMING and STREAMING.IS_IPL_ACTIVE,true))('h4_islandx_sea_mines'),'Cayo island not loaded'); write_mission({{56504,9},{58281,50}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)
    planning('Apply Secondary Loot Layout',function() ready(false); batch({
        {"MPX_H4LOOT_CASH_I", 16711680},
        {"MPX_H4LOOT_CASH_I_SCOPED", 16711680},
        {"MPX_H4LOOT_CASH_C", 0},
        {"MPX_H4LOOT_CASH_C_SCOPED", 0},
        {"MPX_H4LOOT_COKE_I", 255},
        {"MPX_H4LOOT_COKE_I_SCOPED", 255},
        {"MPX_H4LOOT_COKE_C", 0},
        {"MPX_H4LOOT_COKE_C_SCOPED", 0},
        {"MPX_H4LOOT_GOLD_I", 0},
        {"MPX_H4LOOT_GOLD_I_SCOPED", 0},
        {"MPX_H4LOOT_GOLD_C", 255},
        {"MPX_H4LOOT_GOLD_C_SCOPED", 255},
        {"MPX_H4LOOT_WEED_I", 65280},
        {"MPX_H4LOOT_WEED_I_SCOPED", 65280},
        {"MPX_H4LOOT_WEED_C", 0},
        {"MPX_H4LOOT_WEED_C_SCOPED", 0},
        {"MPX_H4LOOT_PAINT", 127},
        {"MPX_H4LOOT_PAINT_SCOPED", 127},
        {"MPX_H4LOOT_CASH_V", 83250},
        {"MPX_H4LOOT_COKE_V", 202500},
        {"MPX_H4LOOT_GOLD_V", 333333},
        {"MPX_H4LOOT_WEED_V", 135000},
        {"MPX_H4LOOT_PAINT_V", 180000},
    }); redraw('heist_island_planning',1580,false); return 'Secondary layout updated' end)
    action('Read Cayo Loot Take',function() return 'Loot take: $'..A.local_read(mission_hash(),61415) end)
    planning('Clear Cayo cooldown',function() ready(false); batch({{'MPX_H4_COOLDOWN',0},{'MPX_H4_COOLDOWN_HARD',0},{'MPPLY_H4_COOLDOWN',0}}); return 'Cooldown stats updated' end)


    local backup=A.backups(); local ticks={}; local stops={}
    function h.tick(now) for _,fn in ipairs(ticks) do fn(now) end end
    function h.shutdown()
        local errors={}; for _,fn in ipairs(stops) do local ok,e=pcall(fn); if not ok then errors[#errors+1]=tostring(e) end end
        local ok,e=pcall(backup.restore_all); if not ok then errors[#errors+1]=tostring(e) end
        assert(#errors==0,table.concat(errors,'; ')); return 'Temporary values restored; automation stopped'
    end
    planning('Restore temporary values',function() ready(nil); return h.shutdown() end)
    local function option(key,title,labels,values,default)
        h.add_field(key,title,labels,default,true)
        return function() return assert(values[h.field_values[key]],'Invalid selection: '..title) end
    end
    action('Skip Mission Objective',function() ready(true); assert(A.island(),'Cayo island not loaded'); write_mission({{56504+2,function(v) return v|(1<<17) end}}); return 'Objective skip requested' end)
    action('Fail Current Mission',function() ready(true); assert(A.island(),'Cayo island not loaded'); write_mission({{56504+1,function(v) return v|(1<<16)|(1<<20) end}}); return 'Mission failure requested' end)
    local choose_lives=option('team_lives','Team lives',{'1','2','3','5','10','25','50','100'},{1,2,3,5,10,25,50,100},3)
    action('Apply Team Lives',function() ready(true); assert(A.island(),'Cayo island not loaded'); write_mission({{63285+1109+1,choose_lives()}}); return 'Team lives requested' end)
    action('Read Team Lives',function() ready(true); assert(A.island(),'Cayo island not loaded'); return 'Team lives: '..A.local_read(mission_hash(),63285+1109+1) end)
    local grab=false; local grab_next=0; local grab_seen=false
    action('Start Trolley Auto Grab',function() ready(nil); grab=true; grab_seen=false; grab_next=0; return 'Auto grab armed' end)
    action('Stop Trolley Auto Grab',function() grab=false; return 'Auto grab stopped' end)
    action('Inspect Auto Grab',function() return grab and 'Auto grab armed' or 'Auto grab off' end)
    ticks[#ticks+1]=function(now)
        if not grab or now<grab_next then return end; grab_next=now+1000
        if not A.active(controller) then if grab_seen then grab=false end; return end
        local ok,err=pcall(function() ready(true); assert(A.island(),'Cayo island not loaded'); local hash=mission_hash(); grab_seen=true; local state=A.local_read(hash,31275); if state==3 then A.local_write(controller,hash,31275,4) elseif state==4 then A.float_local(controller,hash,31275+14,2.0) end end)
        if not ok then grab=false; h.last='Auto grab stopped: '..tostring(err) end
    end
    stops[#stops+1]=function() grab=false end

    local difficulty=option('difficulty','Setup difficulty',{'Normal','Hard'},{126823,131055})
    local approach=option('approach','Setup approach',{'Kosatka','Alkonost','Velum','Stealth Annihilator','Patrol Boat','Longfin','All Approaches'},{65283,65413,65289,65425,65313,65345,65535},7)
    local names={'None','Cash','Weed','Cocaine','Gold'}; local keys={'NONE','CASH','WEED','COKE','GOLD'}
    local compound=option('compound_loot','Compound loot type',names,keys,5)
    local cmask=option('compound_qty','Compound loot quantity',{'Empty','1','2','3','4','5','6','7','Full'},{0,128,192,196,204,220,252,253,255},9)
    local island=option('island_loot','Island loot type',names,keys,4)
    local imask=option('island_qty','Island loot quantity',{'Empty','1','2','3','4','5','6','Full'},{0,8388608,12582912,12845056,12976128,13500416,14548992,16777215},8)
    local art=option('paint_qty','Painting quantity',{'Empty','1','2','3','4','5','6','Full'},{0,64,96,112,120,122,126,127},8)
    local function apply_loot()
        for key,val in pairs({CASH=74925,WEED=121500,COKE=182250,GOLD=300000}) do
            for _,spec in ipairs({{'C',compound(),cmask()},{'I',island(),imask()}}) do local k='MPX_H4LOOT_'..key..'_'..spec[1]; local mask=spec[2]==key and spec[3] or 0; A.setstat(k,mask); A.setstat(k..'_SCOPED',mask) end
            A.setstat('MPX_H4LOOT_'..key..'_V',val)
        end
        local a=art(); A.setstat('MPX_H4LOOT_PAINT',a); A.setstat('MPX_H4LOOT_PAINT_SCOPED',a); A.setstat('MPX_H4LOOT_PAINT_V',a==0 and 0 or 162000)
    end
    planning('Apply Custom Loot',function() ready(false); apply_loot(); redraw('heist_island_planning',1580,false); return 'Custom loot applied' end)
    planning('Apply Advanced Setup and Preps',function() ready(false); assert(h.field_values.weapons>=2,'Select weapon loadout'); for k,v in pairs({H4_PROGRESS=difficulty(),H4_MISSIONS=approach(),H4CNF_WEAPONS=h.field_values.weapons-1,H4CNF_TARGET=h.choice-1,H4CNF_APPROACH=-1,H4CNF_BS_GEN=-1,H4CNF_BS_ENTR=63,H4CNF_BS_ABIL=63,H4CNF_UNIFORM=-1,H4CNF_GRAPPEL=-1,H4CNF_TROJAN=5,H4CNF_WEP_DISRP=3,H4CNF_ARM_DISRP=3,H4CNF_HEL_DISRP=3,H4_PLAYTHROUGH_STATUS=10}) do A.setstat('MPX_'..k,v) end; apply_loot(); redraw('heist_island_planning',1580,false); return 'Advanced setup applied' end)
    planning('Reload Cayo board',function() ready(false); redraw('heist_island_planning',1580,true); return 'Board refresh requested' end)
    for _,spec in ipairs({{'Solo',1659643454},{'Team',1659429119}}) do planning('Clear '..spec[1]..' cooldown',function() ready(false); batch({{'MPX_H4_TARGET_POSIX',spec[2]},{'MPX_H4_COOLDOWN',0},{'MPX_H4_COOLDOWN_HARD',0}}); return 'Cooldown updated' end) end
    planning('Remove Pavel and Fencing Fees',function() ready(false); for _,n in ipairs({'IH_DEDUCTION_PAVEL_CUT','IH_DEDUCTION_FENCING_FEE'}) do backup.write('tf',A.hash(n),0.0) end; return 'Fees updated' end)
    local take=option('loot_take','Loot take amount',{'$0','$250k','$500k','$1m','$1.5m','$2m'},{0,250000,500000,1000000,1500000,2000000})
    action('Apply Cayo Loot Take',function() ready(true); assert(A.island(),'Cayo island not loaded'); write_mission({{61415,take()}}); return 'Loot take requested' end)
    action('Take Secondary Target',function() ready(true); assert(A.island(),'Cayo island not loaded'); write_mission({{29384,3}}); g_util.yield(500); assert(A.island(),'Cayo island unloaded'); if A.local_read(mission_hash(),29384)==3 then write_mission({{29384,2}}) end; return 'Secondary target requested' end)
    local cap=option('bag_capacity','Bag capacity',{'1800','3600','5400','9000','10000'},{1800,3600,5400,9000,10000})
    local bag_hold=nil; local bag_key=1859395035
    local function restore_bag() bag_hold=nil; backup.restore('ti',bag_key); return 'Original bag capacity restored' end
    action('Apply Bag Capacity',function() ready(nil); backup.write('ti',bag_key,cap()); return 'Bag capacity applied' end)
    action('Read Bag Capacity',function() ready(nil); return 'Bag capacity: '..g_tunables.get_int(bag_key) end)
    action('Restore Bag Capacity',restore_bag)
    action('Hold Bag Through Finale',function() ready(nil); local slot=A.getstat('MPPLY_LAST_MP_CHAR'); assert(slot==0 or slot==1,'Invalid character slot'); local now=A.now(); backup.write('ti',bag_key,cap()); bag_hold={value=cap(),slot=slot,armed=now,next=0,last_ready=now,seen=false,missing=0,unknown=0}; return 'Bag hold armed' end)
    ticks[#ticks+1]=function(now)
        local b=bag_hold; if not b or now<b.next then return end; b.next=now+1000
        if not A.online() or A.transition() then if now-b.last_ready>60000 then restore_bag() end; return end; b.last_ready=now
        if A.getstat('MPPLY_LAST_MP_CHAR')~=b.slot then restore_bag(); return end
        local threads=A.threads(controller); if type(threads)~='number' then b.unknown=b.unknown+1; if b.unknown>=3 then restore_bag() end; return end; b.unknown=0
        if threads>0 and A.island() then b.seen=true; b.missing=0; if g_tunables.get_int(bag_key)~=b.value then backup.write('ti',bag_key,b.value) end
        elseif b.seen then b.missing=b.missing+1; if b.missing>=2 then restore_bag() end
        elseif now-b.armed>=300000 then restore_bag() end
    end
    stops[#stops+1]=function() bag_hold=nil end

    action('Complete Active Minigame',function()
        ready(true); assert(A.island(),'Cayo island not loaded'); local hash=mission_hash(); local copy=A.local_read(hash,1767)
        write_mission({{10490+24,7},{1023+135,3},{31511,6},{1268,2},{1766,copy},{1768,3},{27642,function(v) return v|1 end},{30727,function(v) return v|(1<<9)|(1<<18)|(1<<26)|(1<<28) end}})
        A.float_local(controller,hash,32751+3,100.0)
        if A.local_read(hash,32725)==3 then
            local press=assert(A.binding('PAD','SET_CONTROL_VALUE_NEXT_FRAME',PAD and PAD.SET_CONTROL_VALUE_NEXT_FRAME,true),'Control API unavailable'); local f={{32726,2}}; for n=2,6,2 do f[#f+1]={32726+n,A.local_read(hash,32727+n)} end; write_mission(f); press(2,237,1.0)
        end
        return 'Modern minigame requested'
    end)

    action('Force Ready',function() ready(true); assert(A.island(),'Cayo island not loaded'); mission_hash(); for i=0,3 do A.global_write(1981683+1+i*27+8+i,1) end; return 'Ready flags requested' end)
    h.locations={}; for _,v in ipairs({{'Main Dock',4947.496094,-5168.458008,1.23427,true,true},{'Main Loot',5010.06543,-5751.291504,14.184451,false,true},{'Office',5010.203613,-5753.518555,27.545284,false,true},{'Vault Loot',4999.76416,-5747.86377,14.84,false,true},{'North Safe',4961.050781,-5791.280762,24.966309,false,true},{'Storage 1',5080.922852,-5756.109375,14.529856,false,true},{'Storage 2',5028.794922,-5735.571777,16.565603,false,true},{'Storage 3',5008.02002,-5787.345215,16.531713,false,true},{'Storage 4',5000.289062,-5749.532715,13.540483,false,true},{'Power Station',4477.102539,-4597.295898,4.283014,true,true},{'Comm Tower',5266.018555,-5427.736328,64.297134,false,true},{'Cayo Exit',4990.778809,-5716.004395,18.58021,false,true},{'Airstrip',4437.779785,-4447.757812,3.028435,true,true}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    action('Solo Dual Keycard',function() ready(true); assert(A.island(),'Cayo island not loaded'); write_mission({{69609,7},{21215,1}}); return 'Keycard state requested' end)
    planning('Request Kosatka',function() ready(false); A.global_write(2733326+613,1); return 'Kosatka requested' end)
    for _,v in ipairs({{'Keycard',763},{'Gate Keys',134}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() ready(true); assert(A.island(),'Cayo island not loaded'); assert(A.active(controller),'Controller inactive'); A.teleport_blip(v[2],false); return 'Teleport requested' end end

    return h
end
