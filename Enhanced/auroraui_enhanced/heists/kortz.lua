 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'kortz','Kortz Center','Complete Kortz Preps','Inspect Kortz Planning Progress',
        {'Kortz Mission Diagnostics','Refresh Status'},'Difficulty',{'Normal','Hard'},false)

    local A=require('auroraui_enhanced.heists.runtime_api')
    local controller='fm_mission_controller_v3'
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
        local owned=false; for _,n in ipairs({'AJ','MD','TH'}) do if A.getstat('MPX_MANSION_'..n..'_PLANNING_ROOM')>0 then owned=true end end; assert(owned,'Mansion planning room required')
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
    h.add_field('painting','Painting target',{'La Derniere Debauche','Hare Oneself Think','The Downfall of Rome','Brother Brother','A Cast of Characters','Gone To Seed','True Love','Breathless','Consumato','I Hear Voices','Winter, Nowhere in Particular','The Girl With the Pearl Necklace','Chat on Fruit','Pumpkin','Twindifference','Stacks Study V','I, Fruit','To Beat About the Bush','In Excess of Success','Juiced','A Winding Road Home','Teckels','Trust','Until Death','What Are Melons?','The Outcome of Endeavour','Mi O Melee'})
    h.reset='Reset Kortz Planning'
    local function plan() ready(nil); for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do assert(A.threads(n)==0,'Mission running or thread query unavailable') end end
    local function target() return assert(math.tointeger(A.getstat('MPX_K26_HEIST_TARGET')),'Target unavailable') end
    h.live_actions[h.prep]=function() plan(); local t=target(); local old=A.getstat('MPX_K26_GENERAL_BS'); batch({{'MPX_K26_GENERAL_BS2',-1},{'MPX_K26_ROBBERY_PROG',65535},{'MPX_K26_SCOPING_BS',-1},{'MPX_K26_POI_BS',-1},{'MPX_K26_GENERAL_BS',(~(1<<28))|(old&(1<<28))},{'MPX_K26_HEIST_TARGET',t}}); return 'Preps updated; board may be cached' end
    function h.reset_planning() plan(); local t=target(); batch({{'MPX_K26_GENERAL_BS2',0},{'MPX_K26_ROBBERY_PROG',1},{'MPX_K26_SCOPING_BS',-1},{'MPX_K26_POI_BS',-1},{'MPX_K26_GENERAL_BS',0},{'MPX_K26_HEIST_TARGET',t}}); local i=1985024+1+PLAYER.PLAYER_ID()*149+137; A.global_write(i,A.global_read(i)&~(1<<28)); return 'Planning reset' end
    planning('Apply target and difficulty',function() plan(); A.setstat('MPX_K26_HEIST_TARGET',h.field_values.painting-1); local i=1985024+1+PLAYER.PLAYER_ID()*149+137; local mask=1<<28; local function change(v) return h.choice==2 and (v|mask) or (v&~mask) end; A.setstat('MPX_K26_GENERAL_BS',change(A.getstat('MPX_K26_GENERAL_BS'))); A.global_write(i,change(A.global_read(i))); return 'Planning selections applied' end)
    planning('Inspect planning progress',function() ready(nil); return 'Target: '..target()..' / progress: '..A.getstat('MPX_K26_ROBBERY_PROG') end)
    local function signed32(v) v=v&0xffffffff; return v>=0x80000000 and v-0x100000000 or v end
    local function context()
        ready(true); assert(A.threads(controller)==1,'Exactly one Kortz controller required')
        for _,other in ipairs({'fm_mission_controller','fm_mission_controller_2020'}) do assert(A.threads(other)==0,'Other controller active or unavailable') end
        local id=signed32(A.global_read(4718592+139431)); assert(id~=0 and id~=-1,'Mission identifier unavailable')
        local variant; for i,v in ipairs({97645458,-1784228215,1207616054,-1792579181,-425660339,-1938166757,2029245399}) do if id==v then variant=i+15 end end
        if not variant then for i=3,9 do local ok,v=pcall(A.global_read,262145+37988+1+i); if ok and signed32(v)==id then variant=i+13; break end end end
        assert(variant==21 or variant==22,'Recognised Kortz finale required'); return mission_hash(),id,variant
    end
    local trace_log=require('auroraui_enhanced.mission_trace')
    local function completion_snapshot(hash,id,variant)
        local out={'id='..id,'variant='..variant}
        local fields={{'phase',57250},{'flags1',57251},{'flags3',57253},{'flags4',57254},{'team count',57250+1499},{'team state count',57250+1501},{'additional loot',60737+1376+60},{'fingerprint state',26866},{'vault state',27914},{'collection state',29366},{'hack interaction',31114},{'team result bits',57250+1577},{'team score 0',57250+1776+1},{'team outcome 0',57250+3068+1},{'team result pending 0',57250+3276+1},{'team participant count 0',57250+1510+1}}
        local phase
        for _,f in ipairs(fields) do local ok,v=pcall(A.local_read,hash,f[2]);if not ok then v='Unavailable' end;if f[1]=='phase' then phase=v end;out[#out+1]=f[1]..'='..tostring(v) end
        return table.concat(out,' | '),phase
    end
    local completion_trace={enabled=false}
    action('Inspect completion state',function() local hash,id,variant=context();local s,phase=completion_snapshot(hash,id,variant);trace_log.event('KORTZ COMPLETION SNAPSHOT',s);return 'Phase: '..tostring(phase)..'; details in trace' end)
    action('Start Kortz Completion Trace',function() ready(nil); completion_trace={enabled=true,next=0,armed=A.now()};trace_log.event('KORTZ TRACE START','Waiting for finale');return 'Read-only completion trace armed' end)
    local function stop_completion(reason) completion_trace.enabled=false;trace_log.event('KORTZ TRACE STOP',reason) end
    action('Stop Kortz Completion Trace',function()stop_completion('Manual stop');return 'Completion trace stopped' end)
    action('Inspect Completion Trace',function()return completion_trace.enabled and 'Read-only completion trace armed / active' or 'Completion trace off' end)
    action('Instant Finish (Experimental)',function() local hash,id,variant=context(); assert(A.local_read(hash,57250)==6,'Finale not active'); local h2,id2,v2=context(); assert(hash==h2 and id==id2 and variant==v2,'Finale context changed'); A.local_write(controller,hash,57250,9); return 'Experimental end-job requested; verify result' end)
    action('Skip Cutscene',cutscene)


    local backup=A.backups(); local ticks={}; local stops={}
    ticks[#ticks+1]=function(now)
        local t=completion_trace;if not t.enabled or now<t.next then return end;t.next=now+1000
        if now-t.armed>=300000 and not t.id then stop_completion('Launch timeout');return end
        local ok,hash,id,variant=pcall(context)
        if not ok then if t.id then stop_completion('Finale context lost') end;return end
        if t.id and t.id~=id then stop_completion('Mission changed');return end;t.id=id
        local s=completion_snapshot(hash,id,variant);if s~=t.last then t.last=s;trace_log.detail('KORTZ COMPLETION TRACE',s) end
    end
    stops[#stops+1]=function()if completion_trace.enabled then stop_completion('Cleanup')end end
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

    local kbase={481250,304500,305000,305500,306000,306500,307000,307500,308000,308500,309000,309500,310000,310500,311000,311500,312000,312500,313000,313500,314000,314500,315000,315500,316000,365000,317000}
    local mult=option('target_mult','Target multiplier',{'1x','1.25x','1.5x','2x','3x','4x'},{1,1.25,1.5,2,3,4})
    local custom=option('target_payout','Target payout',{'$250k','$500k','$750k','$1m','$1.5m','$2m'},{250000,500000,750000,1000000,1500000,2000000})
    local bag=option('bag_capacity','Bag capacity',{'100','500','1000','2500','5000','10000'},{100,500,1000,2500,5000,10000})
    local weekly=option('weekly_mult','Weekly multiplier',{'1x','2x','3x','4x'},{1.0,2.0,3.0,4.0})
    local take=option('loot_take','Additional loot',{'$0','$250k','$500k','$1m','$1.5m','$2m'},{0,250000,500000,1000000,1500000,2000000})
    local lives=option('team_lives','Team lives',{'1','2','3','5','10','25','50','100'},{1,2,3,5,10,25,50,100},3)
    local function target_index() local i=target()+1; assert(kbase[i],'Select valid target'); return i end
    planning('Apply target multiplier',function() plan(); local i=target_index(); backup.write('i',262145+38004+i,math.floor(kbase[i]*mult())); return 'Target multiplier applied' end)
    planning('Apply custom target payout',function() plan(); backup.write('i',262145+38004+target_index(),custom()); return 'Target payout applied' end)
    planning('Inspect target payout',function() ready(nil); return 'Payout: '..A.global_read(262145+38004+target_index()) end)
    planning('Restore target payout',function() ready(nil); backup.restore('i',262145+38004+target_index()); return 'Target payout restored' end)
    planning('Reset target to base payout',function() plan(); local i=target_index(); backup.write('i',262145+38004+i,kbase[i]); return 'Base payout applied' end)
    planning('Apply bag capacity',function() ready(nil); backup.write('i',262145+38037,bag()); return 'Bag capacity applied' end)
    planning('Inspect bag capacity',function() ready(nil); return 'Bag: '..A.global_read(262145+38037) end)
    planning('Restore bag capacity',function() ready(nil); backup.restore('i',262145+38037); return 'Bag capacity restored' end)
    planning('Apply weekly multiplier',function() ready(nil); backup.write('f',262145+38199,weekly()); return 'Weekly multiplier applied' end)
    planning('Inspect weekly multiplier',function() ready(nil); return 'Multiplier: '..assert(SCRIPT.GET_GLOBAL_F)(262145+38199) end)
    planning('Restore weekly multiplier',function() ready(nil); backup.restore('f',262145+38199); return 'Weekly multiplier restored' end)
    planning('Unlock all paintings',function() plan(); A.setstat('MPX_K26_TARGETS_OWNED_BS',-1); return 'Paintings unlocked' end)
    local function k_write(fields) local hash,id,variant=context(); local h2,id2,v2=context(); assert(hash==h2 and id==id2 and variant==v2,'Finale context changed'); write_mission(fields) end
    action('Apply Team Lives',function() k_write({{64049+1109+1,lives()}}); return 'Team lives requested' end)
    action('Read Team Lives',function() return 'Team lives: '..A.local_read(context(),64049+1109+1) end)
    action('Data Crack',function() local f={}; for i=0,7 do f[#f+1]={1388+1+i*4,1} end; f[#f+1]={1388,1}; k_write(f); return 'Data crack requested' end)
    action('Fingerprint',function() k_write({{26866,5}}); return 'Fingerprint requested' end)
    action('Vault Door',function() k_write({{27914,5}}); return 'Vault door requested' end)
    action('Disable Lasers',function() k_write({{70416,4294784}}); backup.write('i',1935711,1); return 'Lasers updated' end)
    action('Restore Laser Global',function() ready(nil); backup.restore('i',1935711); return 'Laser global restored' end)
    local cases={"Venus d'Algernon",'Gemstone','Horse','Coquard Carcanet','Memento Non Mori'}
    local function cut_glass(first,last) local hash=context(); for i=first,last do assert(context()==hash,'Finale changed'); A.float_local(controller,hash,32855+1+i*13+3,100.0) end; return 'Glass cutting requested' end
    for i,n in ipairs(cases) do action('Cut '..n,function() return cut_glass(i-1,i-1) end) end
    action('Cut All Glass',function() return cut_glass(0,4) end)
    action('Apply Additional Loot Take',function() k_write({{60737+1376+60,take()}}); return 'Loot take requested' end)
    action('Inspect Additional Loot Take',function() return 'Loot: '..A.local_read(context(),60737+1376+60) end)

    h.locations={}; for _,v in ipairs({{'Kortz Center Entrance',-2243,-325,33.0,false,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    h.locations[#h.locations+1]='Teleport: Vault Door'; h.live_actions['Teleport: Vault Door']=function() context(); A.teleport(2634.33,5862.16,-61,false,false); return 'Vault door teleport requested' end
    local prep_groups={{'High Priority',{{'Unmarked Weapons','K26_ROBBERY_PROG',128},{'Getaway Vehicle','K26_ROBBERY_PROG',256},{'Guard Routes','K26_GENERAL_BS',32},{'Glass Cutter','K26_GENERAL_BS',64},{'Power Drills','K26_GENERAL_BS',128}}},
            {'Required',{{'Scope Out','K26_ROBBERY_PROG',1},{'Alpha Mail Disguise','K26_ROBBERY_PROG',2},{'Staff Key Card','K26_ROBBERY_PROG',8},{'Hacking Device','K26_ROBBERY_PROG',32},{'Access Code','K26_ROBBERY_PROG',64}}},
            {'Optional',{{'Hazmat Suit','K26_ROBBERY_PROG',4},{'Tactical Equipment','K26_ROBBERY_PROG',16},{'Annihilator Stealth','K26_ROBBERY_PROG',512},{'Manchez','K26_ROBBERY_PROG',1024},{'EMP Charges','K26_ROBBERY_PROG',2048},{'Guard Shipments','K26_ROBBERY_PROG',4096}}},
            {'Upgrades',{{'Vault Keypad','K26_GENERAL_BS',16},{'EMP Upgrade','K26_GENERAL_BS',256},{'Street Loadout','K26_GENERAL_BS',512},{'Security Loadout','K26_GENERAL_BS',1024},{'Military Loadout','K26_GENERAL_BS',2048},{'Staff Entrance','K26_GENERAL_BS',4096},{'Sewer','K26_GENERAL_BS',32768},{'Manhole Key Location','K26_GENERAL_BS',65536},{'Red Manchez','K26_GENERAL_BS',131072},{'Blue Manchez','K26_GENERAL_BS',262144},{'Green Manchez','K26_GENERAL_BS',524288},{'Yellow Manchez','K26_GENERAL_BS',1048576},{'Advanced Avionics','K26_GENERAL_BS',8388608},{'Manhole Key','K26_GENERAL_BS',134217728},{'Weak Guards','K26_GENERAL_BS',0x80000000}}}}
    local prep_fields={}
    for gi,g in ipairs(prep_groups) do for fi,f in ipairs(g[2]) do local key='prep_'..gi..'_'..fi; h.add_field(key,f[1],{'Unchanged','Off','On'},1,true); prep_fields[#prep_fields+1]={key,f[2],f[3]} end end
    for _,f in ipairs({{'poi','Points of Interest','MPX_K26_POI_BS'},{'scope','Secondary Targets','MPX_K26_SCOPING_BS'}}) do h.add_field(f[1],f[2],{'Unchanged','Off','On'},1,true) end
    planning('Apply individual preps',function()
        plan(); for _,f in ipairs(prep_fields) do local selection=h.field_values[f[1]]; if selection~=1 then local key='MPX_'..f[2]; local v=A.getstat(key); A.setstat(key,signed32(selection==3 and (v|f[3]) or (v&~f[3]))); if f[2]=='K26_ROBBERY_PROG' and f[3]==1 and selection==3 then A.setstat('MPX_K26_SCOPING_BS',-1); A.setstat('MPX_K26_POI_BS',-1) end end end
        for _,f in ipairs({{'poi','MPX_K26_POI_BS'},{'scope','MPX_K26_SCOPING_BS'}}) do local n=h.field_values[f[1]]; if n~=1 then A.setstat(f[2],n==3 and -1 or 0) end end; return 'Selected preps applied'
    end)
    planning('Read individual preps',function() ready(nil); for _,f in ipairs(prep_fields) do h.field_values[f[1]]=(A.getstat('MPX_'..f[2])&f[3])~=0 and 3 or 2 end; for _,f in ipairs({{'poi','MPX_K26_POI_BS'},{'scope','MPX_K26_SCOPING_BS'}}) do h.field_values[f[1]]=A.getstat(f[2])==-1 and 3 or 2 end; return 'Prep selections read' end)
    planning('Clear Kortz cooldown',function() plan(); A.setstat('MPX_K26_HEIST_COOLDOWN',0); A.setstat('MPX_K26_HEIST_COOLDOWN_HARD',0); backup.write('i',262145+38102,0); backup.write('i',262145+38103,0); backup.write('ti',1182453353,0); return 'Cooldown updated' end)
    planning('Adjust weekly reset',function() plan(); local week=A.getstat('MPX_K26_WEEK_ID'); backup.write('ti',1372139704,week>=6 and 0 or week+1); return 'Weekly value updated' end)
    local function solo_b2() for _,i in ipairs({0,1,5,6,7,20,21}) do local b=4980736+1+29174+i*333; backup.write('i',b+68,0); backup.write('i',b+143,0) end end
    planning('Prepare Solo Run',function() h.live_actions[h.prep](); solo_b2(); return 'Solo preparation applied' end)
    action('Enable Solo B2 Targets',function() if A.active(controller) then context() else plan() end; solo_b2(); return 'B2 access requested' end)
    action('Inspect Solo B2 Access',function() ready(nil); local count=0; for _,i in ipairs({0,1,5,6,7,20,21}) do local b=4980736+1+29174+i*333; if A.global_read(b+68)==0 and A.global_read(b+143)==0 then count=count+1 end end; return 'B2 access: '..count..'/7' end)
    action('Restore Solo B2 Access',function() ready(nil); local count=0; for _,i in ipairs({0,1,5,6,7,20,21}) do local b=4980736+1+29174+i*333; for _,j in ipairs({b+68,b+143}) do if backup.has('i',j) then backup.restore('i',j); count=count+1 end end end; return 'Restored '..count..' B2 values' end)
    local function press(key) local f=assert(A.binding('PAD','SET_CONTROL_VALUE_NEXT_FRAME',PAD and PAD.SET_CONTROL_VALUE_NEXT_FRAME,true),'Control API unavailable'); assert(f(0,key,1.0)~=false,'Control rejected') end
    action('Enter Access Code',function() k_write({{32821,0},{32823,0},{32825,0}}); press(237); return 'Code requested' end)
    action('Take Primary Target',function() k_write({{29366,15}}); k_write({{29366,17}}); press(237); return 'Primary target requested' end)
    action('Take Secondary Target',function() k_write({{29366,3}}); press(219); return 'Secondary target requested' end)
    for _,s in ipairs({{'Easy',1,0},{'Hard',0,1}}) do action('Laser Mode: '..s[1],function() context(); assert(A.threads('fmmc_lasers')==1,'Laser interaction unavailable'); write_mission({{1060,s[2]},{1061,s[3]}},'fmmc_lasers'); return 'Laser mode requested' end) end
    action('No Laser Damage',function() context(); assert(A.threads('fmmc_lasers')==1,'Laser interaction unavailable'); write_mission({{1062,1}},'fmmc_lasers'); return 'Laser damage state requested' end)
    action('Inspect Glass Cases',function() local hash=context(); local vals={}; for i=0,4 do local v=SCRIPT.GET_LOCAL_F(hash,32855+1+i*13+3); vals[#vals+1]=type(v)=='number' and string.format('%.1f',v) or '--' end; return 'Glass cases: '..table.concat(vals,' / ') end)
    local auto={enabled=false,next=0,seen=false,attempted={},count=0}
    local function auto_stop(reason) auto.enabled=false; auto.next=0; auto.seen=false; auto.id=nil; auto.attempted={}; h.last='Auto hack stopped: '..reason end
    action('Start Auto Hack',function() ready(nil); auto={enabled=true,next=0,seen=false,attempted={},count=0}; return 'Auto hack armed' end)
    action('Stop Auto Hack',function() auto_stop('disabled'); return h.last end)
    action('Inspect Auto Hack',function() return (auto.enabled and 'Armed' or 'Off')..' | requests: '..auto.count end)
    ticks[#ticks+1]=function(now)
        if not auto.enabled or now<auto.next then return end; auto.next=now+150
        local ok,hash,id=pcall(context); if not ok then if auto.seen then auto_stop('finale context lost') end; return end
        if auto.id and auto.id~=id then auto_stop('mission changed'); return end; auto.seen=true; auto.id=id
        local phase=A.local_read(hash,57250); if phase==9 then auto_stop('settlement started'); return end; if phase~=6 then return end
        if A.local_read(hash,31114)~=3 then auto.attempted={}; return end
        local eligible={}; for _,i in ipairs({26866,27914}) do local v=A.local_read(hash,i); if v==4 then eligible[#eligible+1]=i elseif v>=0 and v<=3 then auto.attempted[i]=nil end end
        if #eligible~=1 then return end; local i=eligible[1]; if auto.attempted[i] then return end
        local h2,id2=context(); if h2~=hash or id2~=id or A.local_read(hash,57250)~=6 or A.local_read(hash,31114)~=3 or A.local_read(hash,i)~=4 then return end
        auto.attempted[i]=true; k_write({{i,5}}); auto.count=auto.count+1; h.last='Auto hack requested: '..auto.count
    end
    stops[#stops+1]=function() if auto.enabled then auto_stop('restore or unload') end end

    return h
end
