 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'cayo','Cayo Perico','Apply & Complete Preps','Reset Cayo Planning',
        {'Cayo Skip Cutscene','Cayo Mission Diagnostics','Refresh Status'},'Primary target',{'Tequila','Ruby Necklace','Bearer Bonds','Pink Diamond','Madrazo Files','Panther Statue'},true)
    h.add_field('weapons','Weapon Loadout',{'Unselected','Aggressor','Conspirator','Crackshot','Saboteur','Marksman'},2)
    h.add_field('truck','Supply Truck',{'Unselected','Airport','North Dock','Main Dock East','Main Dock West','Compound'},6)

    local A=require('auroraui_enhanced.heists.runtime_api')
    local trace=require('auroraui_enhanced.mission_trace')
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
    local loot_hold=require('auroraui_enhanced.heists.cayo_loot_hold')(A,function(tag,msg) trace.event(tag,msg) end)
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
            if status.threads>0 then
                status.owned,status.host,status.reason=A.host(controller,true)
                local hash=A.hash(controller)
                for key,index in pairs({phase=56504,drain=31511,glass=32750,safe=32725,grab=31275,loot_header=61415}) do
                    local got,v=pcall(A.local_read,hash,index); if got then status[key]=v end
                end
                trace.detail('CAYO MISSION STATE',string.format('threads=%s host=%s phase=%s drain=%s glass=%s safe=%s grab=%s loot_header=%s',tostring(status.threads),tostring(status.host),tostring(status.phase),tostring(status.drain),tostring(status.glass),tostring(status.safe),tostring(status.grab),tostring(status.loot_header)))
            end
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
    planning('Apply planning selections',function() ready(false); loot_hold.stop('planning selections changed'); for _,v in ipairs(selectors) do A.setstat(v[2],(v[1]=='choice' and h.choice or h.field_values[v[1]])-1) end; redraw('heist_island_planning',1580,false); return 'Selections applied' end)
    planning('Read planning selections',function() ready(false); for _,v in ipairs(selectors) do local n=A.getstat(v[2])+1; if v[1]=='choice' then if h.choices[n] then h.choice=n end else for _,f in ipairs(h.fields) do if f.key==v[1] and f.items[n] then h.field_values[v[1]]=n end end end end; return 'Planning selections read' end)

    function h.reset_planning() ready(false); loot_hold.stop('planning reset'); if h.stop_cut_hold then h.stop_cut_hold() end; batch({{'MPX_H4LOOT_CASH_I',0},{'MPX_H4LOOT_CASH_I_SCOPED',0},{'MPX_H4LOOT_CASH_C',0},{'MPX_H4LOOT_CASH_C_SCOPED',0},{'MPX_H4LOOT_COKE_I',0},{'MPX_H4LOOT_COKE_I_SCOPED',0},{'MPX_H4LOOT_COKE_C',0},{'MPX_H4LOOT_COKE_C_SCOPED',0},{'MPX_H4LOOT_GOLD_I',0},{'MPX_H4LOOT_GOLD_I_SCOPED',0},{'MPX_H4LOOT_GOLD_C',0},{'MPX_H4LOOT_GOLD_C_SCOPED',0},{'MPX_H4LOOT_WEED_I',0},{'MPX_H4LOOT_WEED_I_SCOPED',0},{'MPX_H4LOOT_WEED_C',0},{'MPX_H4LOOT_WEED_C_SCOPED',0},{'MPX_H4LOOT_PAINT',0},{'MPX_H4LOOT_PAINT_SCOPED',0},{'MPX_H4LOOT_CASH_V',0},{'MPX_H4LOOT_COKE_V',0},{'MPX_H4LOOT_GOLD_V',0},{'MPX_H4LOOT_WEED_V',0},{'MPX_H4LOOT_PAINT_V',0},{'MPX_H4CNF_BS_GEN',0},{'MPX_H4CNF_BS_ENTR',0},{'MPX_H4CNF_BS_ABIL',0},{'MPX_H4CNF_WEP_DISRP',0},{'MPX_H4CNF_ARM_DISRP',0},{'MPX_H4CNF_HEL_DISRP',0},{'MPX_H4CNF_APPROACH',0},{'MPX_H4CNF_BOLTCUT',0},{'MPX_H4CNF_UNIFORM',0},{'MPX_H4CNF_GRAPPEL',0},{'MPX_H4_MISSIONS',0},{'MPX_H4_PLAYTHROUGH_STATUS',0},{'MPX_H4CNF_TARGET',0},{'MPX_H4CNF_WEAPONS',0},{'MPX_H4CNF_TROJAN',0}}); redraw('heist_island_planning',1580,false); return 'Planning reset' end

    h.cut_min=5; h.cut_max=500

    action('Instant Finish',function() assert(assert(A.binding('STREAMING','IS_IPL_ACTIVE',STREAMING and STREAMING.IS_IPL_ACTIVE,true))('h4_islandx_sea_mines'),'Cayo island not loaded'); write_mission({{56504,9},{58281,50}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)
    planning('Clear Cayo cooldown',function() ready(false); batch({{'MPX_H4_COOLDOWN',0},{'MPX_H4_COOLDOWN_HARD',0},{'MPPLY_H4_COOLDOWN',0}}); return 'Cooldown stats updated' end)


    local backup=A.backups(); local ticks={loot_hold.tick}; local stops={function() loot_hold.stop('cleanup') end}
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
    local function set_grab(v)
        if v then ready(nil); grab=true; grab_seen=false; grab_next=0
        else grab=false end
        return grab and 'Auto grab armed' or 'Auto grab stopped'
    end
    ticks[#ticks+1]=function(now)
        if not grab or now<grab_next then return end; grab_next=now+250
        if not A.active(controller) then if grab_seen then grab=false end; return end
        local ok,err=pcall(function() ready(true); assert(A.island(),'Cayo island not loaded'); local hash=mission_hash(); grab_seen=true; local state=A.local_read(hash,31275); if state==3 then assert(mission_hash()==hash and A.local_read(hash,31275)==3,'Grab state changed'); A.local_write(controller,hash,31275,4); assert(A.local_read(hash,31275)==4,'Grab state readback mismatch') elseif state==4 then assert(mission_hash()==hash and A.local_read(hash,31275)==4,'Grab state changed'); A.float_local(controller,hash,31275+14,2.0) end end)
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
    local function apply_loot(target)
        local values={}
        for key,val in pairs({CASH=74925,WEED=121500,COKE=182250,GOLD=300000}) do
            for _,spec in ipairs({{'C',compound(),cmask()},{'I',island(),imask()}}) do
                local k='H4LOOT_'..key..'_'..spec[1]; local mask=spec[2]==key and spec[3] or 0
                values[k]=mask; values[k..'_SCOPED']=mask
            end
            values['H4LOOT_'..key..'_V']=val
        end
        local a=art(); values.H4LOOT_PAINT=a; values.H4LOOT_PAINT_SCOPED=a; values.H4LOOT_PAINT_V=a==0 and 0 or 162000
        for k,v in pairs(values) do A.setstat('MPX_'..k,v) end
        loot_hold.capture(target,values)
    end
    planning('Apply Custom Loot',function() ready(false); loot_hold.stop('new loot selection'); apply_loot(A.getstat('MPX_H4CNF_TARGET')); redraw('heist_island_planning',1580,false); return 'Custom loot applied; hold armed' end)
    local function apply_preps()
        ready(false); assert(h.field_values.weapons>=2,'Select weapon loadout')
        loot_hold.stop('new prep selection')
        for k,v in pairs({H4_PROGRESS=difficulty(),H4_MISSIONS=approach(),H4CNF_WEAPONS=h.field_values.weapons-1,H4CNF_TARGET=h.choice-1,H4CNF_APPROACH=-1,H4CNF_BS_GEN=-1,H4CNF_BS_ENTR=63,H4CNF_BS_ABIL=63,H4CNF_UNIFORM=-1,H4CNF_GRAPPEL=-1,H4CNF_TROJAN=h.field_values.truck-1,H4CNF_WEP_DISRP=3,H4CNF_ARM_DISRP=3,H4CNF_HEL_DISRP=3,H4_PLAYTHROUGH_STATUS=10,H4CNF_BOLTCUT=4424}) do A.setstat('MPX_'..k,v) end
        apply_loot(h.choice-1); redraw('heist_island_planning',1580,false)
        return 'Preps and selections applied; loot hold armed'
    end
    h.live_actions[h.prep]=apply_preps
    table.insert(h.planning_actions,1,h.prep)
    planning('Stop Loot Hold',function() loot_hold.stop('manual stop'); return 'Loot hold stopped' end)
    h.loot_hold_status=loot_hold.status
    planning('Reload Cayo board',function() ready(false); redraw('heist_island_planning',1580,true); return 'Board refresh requested' end)
    for _,spec in ipairs({{'Solo',1659643454},{'Team',1659429119}}) do planning('Clear '..spec[1]..' cooldown',function() ready(false); batch({{'MPX_H4_TARGET_POSIX',spec[2]},{'MPX_H4_COOLDOWN',0},{'MPX_H4_COOLDOWN_HARD',0}}); return 'Cooldown updated' end) end
    planning('Remove Pavel and Fencing Fees',function() ready(false); for _,n in ipairs({'IH_DEDUCTION_PAVEL_CUT','IH_DEDUCTION_FENCING_FEE'}) do backup.write('tf',A.hash(n),0.0) end; return 'Fees updated' end)
    action('Take Secondary Target',function() ready(true); assert(A.island(),'Cayo island not loaded'); write_mission({{29384,3}}); g_util.yield(500); assert(A.island(),'Cayo island unloaded'); if A.local_read(mission_hash(),29384)==3 then write_mission({{29384,2}}) end; return 'Secondary target requested' end)
    local cap=option('bag_capacity','Bag capacity',{'1800','3600','5400','9000','10000','50000','99999'},{1800,3600,5400,9000,10000,50000,99999})
    local bag_hold=nil; local bag_key=1859395035
    local function restore_bag() bag_hold=nil; backup.restore('ti',bag_key); return 'Original bag capacity restored' end
    local function apply_and_hold_bag()
        ready(nil)
        local slot=A.getstat('MPPLY_LAST_MP_CHAR'); assert(slot==0 or slot==1,'Invalid character slot')
        local now=A.now(); local value=cap()
        backup.write('ti',bag_key,value)
        bag_hold={value=value,slot=slot,armed=now,next=0,last_ready=now,seen=false,missing=0,unknown=0}
        return 'Bag capacity applied; hold through finale armed'
    end
     
    h.live_actions['Apply Bag Capacity']=apply_and_hold_bag
    action('Restore Bag Capacity',restore_bag)
    h.live_actions['Hold Bag Through Finale']=apply_and_hold_bag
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

     
     
    local fingerprint_active
    local function active_puzzle()
        ready(true); assert(A.island(),'Cayo island not loaded')
        local hash=mission_hash()
        local states={drain=A.local_read(hash,31511),glass=A.local_read(hash,32750),safe=A.local_read(hash,32725)}
        trace.detail('CAYO MINIGAME STATE',string.format('drain=%d glass=%d safe=%d',states.drain,states.glass,states.safe))
        local matches={}
        if states.drain==4 then matches[#matches+1]='drain' end
        if states.glass==2 then matches[#matches+1]='glass' end
        if states.safe==3 then matches[#matches+1]='safe' end
        if A.local_read(hash,26619)==4 and fingerprint_active and fingerprint_active(hash) then matches[#matches+1]='fingerprint' end
        assert(#matches==1,#matches==0 and 'No mapped active Cayo minigame' or 'Ambiguous Cayo interaction state')
        return hash,matches[1]
    end
    local function check_puzzle(expected,hash)
        local current,kind=active_puzzle()
        assert(current==hash and kind==expected,'Interaction changed')
    end
    local function complete_puzzle(expected)
        local hash,kind=active_puzzle()
        assert(not expected or expected==kind,'Start the selected minigame first')
        if kind=='drain' then
            check_puzzle(kind,hash)
            A.local_write(controller,hash,31511,6)
            assert(A.local_read(hash,31511)==6,'Drainage state readback mismatch')
            return 'Drainage completion requested; verify in game'
        elseif kind=='fingerprint' then
            check_puzzle(kind,hash)
            A.local_write(controller,hash,26619,5)
            assert(A.local_read(hash,26619)==5,'Fingerprint state readback mismatch')
            trace.event('CAYO FINGERPRINT','Active fingerprint state 4->5; waiting for normal success processing')
            return 'Fingerprint success requested; wait for the game to finish the hack'
        elseif kind=='glass' then
            check_puzzle(kind,hash)
            A.float_local(controller,hash,32754,100.0)
            return 'Plasma cutter progress requested; verify in game'
        else
             
             
            assert(A.local_read(hash,32727)==3,'Unexpected safe code array length')
            local values={}
            for i=0,2 do
                local v=A.local_read(hash,32729+i*2)
                assert(v>=0 and v<=99,'Invalid safe code digit pair')
                values[i+1]=v
            end
            for i=0,2 do
                check_puzzle(kind,hash)
                A.float_local(controller,hash,32728+i*2,values[i+1]+0.0)
            end
            check_puzzle(kind,hash)
            A.local_write(controller,hash,32726,2)
            assert(A.local_read(hash,32726)==2,'Safe selection readback mismatch')
            return 'Safe code filled; press the normal accept control in game'
        end
    end
    action('Complete Active Minigame',function() return complete_puzzle() end)
    action('Fingerprint',function() return complete_puzzle('fingerprint') end)
    action('Drainage Tunnel',function() return complete_puzzle('drain') end)
    action('Plasma Cutter',function() return complete_puzzle('glass') end)
    action('Enter Safe Code',function() return complete_puzzle('safe') end)

     
     
    planning('Force Ready',function()
        ready(nil)
        assert(A.active('heist_island_planning'),'Open the Cayo planning board first')
        local pid_fn=assert(A.binding('PLAYER','PLAYER_ID',PLAYER and PLAYER.PLAYER_ID,true),'Player ID unavailable')
        local net_fn=assert(A.binding('PLAYER','NETWORK_PLAYER_ID_TO_INT',PLAYER and PLAYER.NETWORK_PLAYER_ID_TO_INT,true),'Network player index unavailable')
        local pid=assert(math.tointeger(pid_fn()),'Invalid player ID')
        local index=assert(math.tointeger(net_fn()),'Invalid network player index')
        assert(pid>=0 and pid<32 and index>=0 and index<32,'Invalid player index')
        assert(A.global_read(1980570+1092)==pid,'Only the current Cayo planning leader can request readiness')
        local slot=1981683+1+index*27+8
        A.global_write(slot,1)
        assert(A.global_read(slot)==1,'Ready flag readback mismatch')
        trace.detail('CAYO READY',string.format('player=%d network_index=%d slot=%d',pid,index,slot))
        return 'Planning leader ready flag requested; verify board'
    end)
    h.locations={}; for _,v in ipairs({{'Main Dock',4947.496094,-5168.458008,1.23427,true,true},{'Main Loot',5010.06543,-5751.291504,14.184451,false,true},{'Office',5010.203613,-5753.518555,27.545284,false,true},{'Vault Loot',4999.76416,-5747.86377,14.84,false,true},{'North Safe',4961.050781,-5791.280762,24.966309,false,true},{'Storage 1',5080.922852,-5756.109375,14.529856,false,true},{'Storage 2',5028.794922,-5735.571777,16.565603,false,true},{'Storage 3',5008.02002,-5787.345215,16.531713,false,true},{'Storage 4',5000.289062,-5749.532715,13.540483,false,true},{'Power Station',4477.102539,-4597.295898,4.283014,true,true},{'Comm Tower',5266.018555,-5427.736328,64.297134,false,true},{'Cayo Exit',4990.778809,-5716.004395,18.58021,false,true},{'Airstrip',4437.779785,-4447.757812,3.028435,true,true}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
     
     
     
     
     
     
    local exp_registry=require('auroraui_enhanced.native_registry')
    local exp_transport={}
    local function exp_native(ns,name,...)
        local key=ns..'.'..name
        local definition=assert(exp_registry.describe(key),'Unknown native: '..key)
        local function valid(v)
            if definition.return_type=='BOOL' then
                if v==true or v==1 then return true end
                if v==false or v==0 then return false end
            elseif definition.return_type=='Vector3' then
                local ok,x,y,z=pcall(function() return v.x,v.y,v.z end)
                if ok and type(x)=='number' and type(y)=='number' and type(z)=='number' and math.abs(x)<math.huge and math.abs(y)<math.huge and math.abs(z)<math.huge then return v end
            elseif type(v)=='number' then
                local i=math.tointeger(v)
                if i and (name~='NETWORK_GET_NUM_CONNECTED_PLAYERS' or (i>=1 and i<=32)) then return i end
            end
        end
        local candidates,seen,failures={},{},{}
        local function add(fn,label)
            if type(fn)=='function' and not seen[fn] then seen[fn]=true; candidates[#candidates+1]={fn=fn,label=label} end
        end
        local scope=_G[ns]
        local short=name:gsub('^'..ns..'_','')
        if scope then
            for _,alias in ipairs({name,short,name:lower(),short:lower()}) do add(scope[alias],'wrapper.'..alias) end
        end
        add(A.binding(ns,name,scope and scope[name],true),'heist binding')
        if exp_registry.has(key) then add(function(...) return exp_registry.call(key,...) end,'full registry') end
        for _,candidate in ipairs(candidates) do
            local ok,value=pcall(candidate.fn,...)
            local result
            if ok then result=valid(value) end
            if result~=nil then
                if exp_transport[key]~=candidate.label then
                    exp_transport[key]=candidate.label
                    trace.detail('CAYO NATIVE TRANSPORT',key..' via '..candidate.label)
                end
                return result
            end
            failures[#failures+1]=candidate.label..': '..(ok and ('invalid result '..tostring(value)) or tostring(value))
        end
        error('Native unavailable: '..key..' ('..table.concat(failures,' | ')..')',2)
    end
    local function exp_context()
        ready(true); assert(A.island(),'Cayo island not loaded')
        assert(A.threads(controller)==1,'Require exactly one Cayo controller')
        local hash=mission_hash()
        assert(A.local_read(hash,69376)==32,'Unexpected player broadcast array')
        local participant=A.local_read(hash,21072)
        assert(participant>=0 and participant<32,'Invalid local participant')
        local slot=69376+1+participant*293
        assert(A.local_read(hash,slot+221)==8 and A.local_read(hash,slot+231)==2,'Unexpected interaction arrays')
        assert(A.local_read(hash,21124)==8,'Unexpected local interaction array')
        local count=A.local_read(hash,slot+230)
        assert(count>=0 and count<=8,'Invalid active interaction count')
        return hash,slot,count
    end
    local function exp_object(hash,idx,count)
        if idx<0 or idx>=count then return nil end
        local entry=21124+1+idx*11
        if (A.local_read(hash,entry+8)&1)~=0 then return nil end
        local id=A.local_read(hash,entry)
        local total=A.global_read(4980736+29173)
        assert(total>=0 and total<=60,'Invalid interaction metadata count')
        if id<0 or id>=total then return nil end
        local meta=4980736+29174+1+id*333
        return id,A.global_read(meta+2),A.global_read(meta+1)
    end
     
     
    fingerprint_active=function(hash)
        if A.local_read(hash,29373)~=7 then return false end
        local current,slot,count=exp_context()
        if current~=hash or A.local_read(hash,26610)~=4 then return false end
        for i=0,count-1 do
            local id,kind=exp_object(hash,i,count)
            if id then return kind==10 and A.local_read(hash,slot+222+i)==id end
        end
        return false
    end
    local function exp_near(hash,id,model)
         
        local idx=A.global_read(4980736+7125)+A.global_read(4980736+51387)+id
        assert(A.local_read(hash,60852)==80 and idx>=0 and idx<80,'Invalid object network index')
        local net=A.local_read(hash,60852+1+idx)
        if net<=0 then return false,'reader network ID missing (index='..idx..', id='..net..')' end
        if exp_native('NETWORK','NETWORK_DOES_NETWORK_ID_EXIST',net)~=true then return false,'reader network ID not resolved: '..net end
        local obj=exp_native('NETWORK','NET_TO_OBJ',net)
        if type(obj)~='number' or obj<=0 or exp_native('ENTITY','DOES_ENTITY_EXIST',obj)~=true then return false,'reader entity not resolved: '..tostring(obj) end
        local actual=exp_native('ENTITY','GET_ENTITY_MODEL',obj)
        if type(actual)~='number' or (actual&0xffffffff)~=(model&0xffffffff) then return false,'reader model mismatch: expected '..tostring(model)..', got '..tostring(actual) end
        local ped=exp_native('PLAYER','PLAYER_PED_ID')
        assert(type(ped)=='number' and ped>0,'Local ped unavailable')
        local p=exp_native('ENTITY','GET_ENTITY_COORDS',ped,true)
        local q=exp_native('ENTITY','GET_ENTITY_COORDS',obj,true)
        local dx,dy,dz=p.x-q.x,p.y-q.y,p.z-q.z
        local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
        return distance<=3,string.format('reader distance %.2f m (limit 3 m; network ID %d)',distance,net)
    end
    local loot_models={'h4_prop_h4_cash_stack_01a','h4_prop_h4_weed_stack_01a','h4_prop_h4_coke_stack_01a','h4_prop_h4_gold_stack_01a'}
    local function exp_loot_model(model)
        for _,name in ipairs(loot_models) do if (model&0xffffffff)==(A.hash(name)&0xffffffff) then return true end end
        return false
    end
    local exp_pickup=false; local exp_next=0
    h.tool_toggles={{key='cayo_trolley_auto_grab',title='Trolley Auto Grab',category=5,get=function() return grab end,set=set_grab},{key='experimental_secondary_pickup',title='Exp. loot pickup',get=function() return exp_pickup end,set=function(v)
        if v then exp_context(); assert(not grab,'Turn Trolley Auto Grab off first'); exp_next=0 end
        exp_pickup=v==true; trace.event('CAYO EXP LOOT',exp_pickup and 'armed' or 'off')
        return exp_pickup and 'Experimental secondary pickup armed; start collecting a stack normally' or 'Experimental secondary pickup off'
    end}}
    ticks[#ticks+1]=function(now)
        if not exp_pickup or now<exp_next then return end; exp_next=now+250
        local ok,err=pcall(function()
            assert(not grab,'Legacy trolley auto grab is active')
            local hash,slot,count=exp_context()
             
             
            if A.local_read(hash,31304)~=3 or A.local_read(hash,31275)~=3 then return end
            local idx=A.local_read(hash,31278)
            local id,kind,model=exp_object(hash,idx,count)
            if not id or kind~=6 or not exp_loot_model(model) or not exp_near(hash,id,model) then return end
            if exp_native('HUD','IS_PAUSE_MENU_ACTIVE')~=false then return end
            local scene=exp_native('NETWORK','NETWORK_GET_LOCAL_SCENE_FROM_NETWORK_ID',A.local_read(hash,31284))
            if type(scene)~='number' or scene<0 or exp_native('PED','IS_SYNCHRONIZED_SCENE_RUNNING',scene)~=true then return end
            local current,cur_slot,cur_count=exp_context()
            if current~=hash or cur_slot~=slot or cur_count~=count or A.local_read(hash,31278)~=idx or A.local_read(hash,31304)~=3 or A.local_read(hash,31275)~=3 then return end
            local current_id,current_kind,current_model=exp_object(hash,idx,count)
            if current_id~=id or current_kind~=kind or current_model~=model then return end
            A.local_write(controller,hash,31275,4)
            assert(A.local_read(hash,31275)==4,'Grab request readback mismatch')
            trace.detail('CAYO EXP LOOT REQUEST','object='..id..' model='..model..' state=3->4; game handles loot accounting')
        end)
        if not ok then exp_pickup=false; h.last='Experimental loot stopped: '..tostring(err); trace.event('CAYO EXP LOOT STOP',err) end
    end
    stops[#stops+1]=function() exp_pickup=false end
     
    local trigger_on=false
    local function swipe_context(expected)
        local hash,slot,count=exp_context()
        assert(not A.transition(),'Session transition')
        local players=exp_native('NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS')
        assert(players==1,'Solo connected-player count not verified: '..tostring(players))
        local root=A.global_read(4718592+139431)&0xffffffff
        assert(root~=0 and root~=0xffffffff,'Mission root unavailable')
        if expected then assert(root==expected,'Mission root changed') end
        assert(A.local_read(hash,21071)==A.local_read(hash,21072),'Participant mismatch')
        assert(A.local_read(hash,21584)==2,'Unexpected insertion bitset')
        return hash,slot,count,root
    end
    local function swipe_word(id) return 21585+id//32,1<<(id%32) end
    local function signed_word(v) v=v&0xffffffff; return v>=0x80000000 and v-0x100000000 or v end
    local function swipe_has(hash,id)
        local index,mask=swipe_word(id); return (A.local_read(hash,index)&mask)~=0
    end
    local function swipe_pair(hash,slot,count)
        local id,kind,model,entry
         
        for i=0,count-1 do
            local a,b,c=exp_object(hash,i,count)
            if a then id,kind,model,entry=a,b,c,i; break end
        end
        if not id or kind~=4 then return nil,'no active dual reader' end
        if A.local_read(hash,slot+222+entry)~=id then return nil,'broadcast reader mismatch' end
        local total=A.global_read(4980736+29173)
        assert(A.local_read(hash,21507)==60,'Unexpected pairing array')
        local partner=A.local_read(hash,21508+id)
        if partner<0 or partner>=total or partner==id or A.local_read(hash,21508+partner)~=id then return nil,'invalid reciprocal pair' end
        if A.global_read(4980736+29174+1+partner*333+2)~=4 then return nil,'partner not a keycard reader' end
        return {id=id,partner=partner,slot=slot,model=model},'active reciprocal reader'
    end
     
     
     
     
     
     
     
     
    local trigger_root,trigger_attempt,trigger_owned,trigger_trace
    local trigger_next=0
    local function trigger_log(tag,msg) trace.event('CAYO KEYCARD TRIGGER '..tag,msg) end
    local function trigger_clear(reason)
        if not trigger_owned then return end
        local own=trigger_owned; trigger_owned=nil
        local ok,err=pcall(function()
            local hash,slot=swipe_context(own.root)
            assert(hash==own.hash and slot==own.slot,'Controller or participant changed')
            local index,mask=swipe_word(own.partner)
            local old=A.local_read(hash,index)
            if (old&mask)~=0 then
                A.local_write(controller,hash,index,signed_word(old&~mask))
                assert(not swipe_has(hash,own.partner),'Partner bit cleanup readback mismatch')
            end
        end)
        trigger_log(ok and 'CLEANUP' or 'CLEANUP SKIPPED',reason..(ok and '' or ': '..tostring(err)))
    end
    local function trigger_stop(reason)
        trigger_clear(reason); trigger_on=false; trigger_root=nil; trigger_attempt=nil; trigger_trace=nil
        trigger_log('STOP',reason)
    end
    local function trigger_token(c) return c.slot..':'..c.id..':'..c.partner end
    local function trigger_partner(hash,slot,root,c,a,now)
        if swipe_has(hash,c.partner) then return end
        if a.tries>=3 then return end
        local index,mask=swipe_word(c.partner)
        local old=A.local_read(hash,index)
        trigger_owned={hash=hash,slot=slot,root=root,partner=c.partner}
        a.tries=a.tries+1; a.last=now
        A.local_write(controller,hash,index,signed_word(old|mask))
        assert(swipe_has(hash,c.partner),'Partner flag readback mismatch')
        trigger_log('FLAG','reader='..c.id..' partner='..c.partner..' attempt='..a.tries)
    end
    h.tool_toggles[#h.tool_toggles+1]={key='cayo_solo_keycard_trigger',title='Solo Keycard',get=function() return trigger_on end,set=function(v)
        if not v then trigger_stop('manual'); return 'Cayo solo keycard trigger off' end
        local _,_,_,root=swipe_context(); trigger_root=root; trigger_on=true; trigger_next=0; trigger_attempt=nil; trigger_trace=nil
        trigger_log('ARM','root='..root..'; waiting for entered reader interaction')
        return 'Cayo solo keycard trigger armed; enter a reader interaction normally'
    end}
    ticks[#ticks+1]=function(now)
        if not trigger_on or now<trigger_next then return end; trigger_next=now+100
        local ok,err=pcall(function()
            local hash,slot,count,root=swipe_context(trigger_root)
            local state=A.local_read(hash,slot+234); local anim=A.local_read(hash,29373)
            local c,why=swipe_pair(hash,slot,count); local token=c and trigger_token(c)
            local report='state='..state..' animation='..anim..' active_count='..count..' '..why..(c and (' reader='..c.id..' partner='..c.partner) or '')
            if report~=trigger_trace then trigger_log('STATE',report); trigger_trace=report end
            local a=trigger_attempt
            if a and (not c or token~=a.token or state==0 or state==1 or state==3 or state==7 or state==8 or now-a.first>15000) then
                trigger_clear('interaction ended, failed or timed out')
                 
                 
                if not c or token~=a.token or state==0 or state==1 then trigger_attempt=nil; a=nil end
                if a then a.finished=true end
            end
            if not c or exp_native('HUD','IS_PAUSE_MENU_ACTIVE')~=false then return end
            if a and a.finished then return end
            if not a and state==2 and anim==7 then
                if swipe_has(hash,c.id) or A.local_read(hash,21588)~=0 then return end
                local h2,s2,n2=swipe_context(trigger_root); local again=swipe_pair(h2,s2,n2)
                if h2~=hash or s2~=slot or not again or trigger_token(again)~=token or A.local_read(hash,slot+234)~=2 or A.local_read(hash,29373)~=7 then return end
                a={token=token,first=now,tries=0,last=-100}; trigger_attempt=a
                trigger_partner(hash,slot,root,c,a,now)
                A.local_write(controller,hash,slot+234,4)
                assert(A.local_read(hash,slot+234)==4,'Swipe start readback mismatch')
                trigger_log('START','reader='..c.id..' partner='..c.partner..' state=2->4; normal insertion event pending')
            elseif a and (state==4 or state==5 or state==6) and now-a.last>=100 and not swipe_has(hash,c.partner) then
                local h2,s2,n2=swipe_context(trigger_root); local again=swipe_pair(h2,s2,n2)
                if h2==hash and s2==slot and again and trigger_token(again)==token and A.local_read(hash,slot+234)==state then trigger_partner(hash,slot,root,c,a,now) end
            end
        end)
        if not ok then trigger_stop(tostring(err)); h.last='Cayo solo keycard trigger stopped: '..tostring(err) end
    end
    stops[#stops+1]=function() if trigger_on then trigger_stop('unload') end end
     
     
    local payout_backup=A.backups()
    local payout_pending=nil
    local primary_names={'IH_PRIMARY_TARGET_VALUE_TEQUILA','IH_PRIMARY_TARGET_VALUE_PEARL_NECKLACE','IH_PRIMARY_TARGET_VALUE_BEARER_BONDS','IH_PRIMARY_TARGET_VALUE_PINK_DIAMOND','IH_PRIMARY_TARGET_VALUE_MADRAZO_FILES','IH_PRIMARY_TARGET_VALUE_SAPPHIRE_PANTHER_STATUE'}
    local function popcount(value,bits)
        local n=0; for i=0,bits-1 do n=n+((value>>i)&1) end; return n
    end
    local function payout_restore(reason)
        payout_backup.restore_all(); payout_pending=nil
        trace.event('CAYO PAYOUT RESTORE',reason)
    end
    action('Instant Finish ($2m target)',function()
        ready(true); assert(A.island(),'Cayo island not loaded'); assert(not payout_pending,'Payout request already pending')
        local hash=mission_hash(); assert(A.threads(controller)==1 and A.global_read(2685155+25)==1,'Cayo finale not verified')
        assert(exp_native('NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS')==1,'Solo finale required')
        local pid=exp_native('PLAYER','PLAYER_ID'); assert(pid>=0 and pid<32,'Invalid player index')
        assert(A.global_read(2686124+6802)==100,'Requires a verified 100% solo cut; use ordinary Instant Finish otherwise')
        local row=1982548+1+pid*53+5
        local target=A.global_read(row+9); assert(target>=0 and target<=5 and target==A.getstat('MPX_H4CNF_TARGET'),'Primary target not verified')
        local difficulty=A.global_read(4718592+3771); assert(difficulty==1 or difficulty==2,'Difficulty not verified')
        local getf=assert(SCRIPT and SCRIPT.GET_GLOBAL_F,'Float global reader unavailable')
        local mult=getf(262145+29590+difficulty)
        local fee=getf(262145+29594); local pavel=getf(262145+29595)
        assert(type(mult)=='number' and mult>=1 and mult<=1.2 and type(fee)=='number' and fee>=-.2 and fee<=0 and type(pavel)=='number' and pavel>=-.1 and pavel<=0,'Unexpected payout tunables')
        local min_factor=1+fee+pavel; local max_factor=1+pavel
        local raw_secondary=A.local_read(hash,59986+1376+60)
        local cap=A.global_read(262145+29370); assert(cap>=0 and cap<=1000000,'Unexpected safe loot cap')
        for i=0,4 do
            local count=i==4 and popcount(A.global_read(row+10+17),7) or (popcount(A.global_read(row+10+1+i),24)+popcount(A.global_read(row+10+9+i),8))
            local value=A.global_read(row+10+19+i); assert(value>=0 and value<=10000000,'Unexpected scoped loot value')
            cap=cap+count*value
        end
        assert(raw_secondary>=0 and raw_secondary<=100000000,'Unexpected secondary take')
        local secondary=math.min(cap,raw_secondary)
        local primary_index=262145+29585+target
        local key=A.hash(primary_names[target+1]); local old=A.global_read(primary_index)
        assert(old>0 and old<=10000000 and g_tunables.get_int(key)==old,'Primary tunable transport mismatch')
        local function round(n) return math.floor(n+.5) end
        local wanted=math.max(old,math.ceil((math.ceil(2000000/min_factor)-secondary)/mult))
        local gross=round(wanted*mult)+secondary
        assert(round(gross*min_factor)>=2000000,'Payout calculation below target')
        if wanted>old then assert(round(gross*max_factor)<=2550000,'Payout estimate above conservative ceiling; use ordinary Instant Finish') end
        trace.event('CAYO PAYOUT TARGET',string.format('target=%d difficulty=%d primary=%d->%d secondary=%d cap=%d gross=%d estimate=%d..%d',target,difficulty,old,wanted,raw_secondary,cap,gross,round(gross*min_factor),round(gross*max_factor)))
        if wanted>old then
            local deadline=A.now()+180000
            local ok,err=pcall(function()
                payout_backup.write('ti',key,wanted)
                assert(A.global_read(primary_index)==wanted,'Primary global readback mismatch')
                assert(mission_hash()==hash,'Mission changed')
                payout_pending={deadline=deadline,root=A.global_read(4718592+139431),missing=0,next=0}
                h.live_actions['Instant Finish']()
            end)
            if not ok then payout_restore('finish request failed'); error(err,0) end
        else h.live_actions['Instant Finish']() end
        return 'Finish requested; estimated solo payout at least $2m before any server adjustments'
    end)
    ticks[#ticks+1]=function(now)
        local p=payout_pending; if not p or now<p.next then return end; p.next=now+1000
        local threads=A.threads(controller)
        if threads==0 then p.missing=p.missing+1 elseif type(threads)=='number' then p.missing=0 end
        if p.missing>=2 or now>=p.deadline then payout_restore(p.missing>=2 and 'controller ended' or 'timeout')
        elseif A.online() and not A.transition() and A.global_read(4718592+139431)~=p.root then payout_restore('mission changed') end
    end
    stops[#stops+1]=function() if payout_pending then payout_restore('manual stop/unload') end end
     
    for i,n in ipairs(h.actions) do
        if n=='Instant Finish ($2m target)' then table.remove(h.actions,i); table.insert(h.actions,1,n); break end
    end
    for i,n in ipairs(h.actions) do
        if n=='Instant Finish' then table.remove(h.actions,i); table.insert(h.actions,2,n); break end
    end
    planning('Request Kosatka',function() ready(false); A.global_write(2733326+613,1); return 'Kosatka requested' end)
    for _,v in ipairs({{'Keycard',763},{'Gate Keys',134}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() ready(true); assert(A.island(),'Cayo island not loaded'); assert(A.active(controller),'Controller inactive'); A.teleport_blip(v[2],false); return 'Teleport requested' end end

    require('auroraui_enhanced.heists.cut_hold').install(h,A,ready,function(tag,msg) require('auroraui_enhanced.mission_trace').event(tag,msg) end)
    return h
end
