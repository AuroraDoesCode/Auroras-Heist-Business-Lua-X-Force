 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'casino','Diamond Casino','Complete Casino Preps','Reset Casino Planning',
        {'Casino Skip Cutscene','Casino Mission Diagnostics','Refresh Status'},'Approach',{'Unselected','Silent & Sneaky','The Big Con','Aggressive'},true)
    h.add_field('vault','Vault Target',{'Money','Gold','Artwork','Diamonds'})
    h.add_field('gunman','Gunman',{'Unselected','Karl Abolaji','Gustavo Mota','Charlie Reed','Chester McCoy','Patrick McReary'})
    h.add_field('driver','Driver',{'Unselected','Karim Deniz','Taliana Martinez','Eddie Toh','Zach Nelson','Chester McCoy'})
    h.add_field('hacker','Hacker',{'Unselected','Rickie Lukens','Christian Feltz','Yohan Blair','Avi Schwartzman','Paige Harris'})
    h.add_field('last_approach','Last Approach', {'Unselected','Silent & Sneaky','The Big Con','Aggressive'})
    h.add_field('hard_approach','Hard Approach', {'Unselected','Silent & Sneaky','The Big Con','Aggressive'})

    local A=require('auroraui_enhanced.heists.runtime_api')
    local controller='fm_mission_controller'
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
        assert(A.getstat('MPX_ARCADE_OWNED')>0,'Required heist property not owned')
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
    h.add_field('masks','Masks',{'Unselected','Geometric','Hunter','Oni Half Mask','Emoji','Ornate Skull','Lucky Fruit','Gorilla','Clown','Animal','Riot','Oni','Hockey'})
    h.add_field('loadout','Weapon Loadout',{'Loadout 1','Loadout 2'})
    h.add_field('getaway','Getaway Vehicle',{'Vehicle 1','Vehicle 2','Vehicle 3','Vehicle 4'})

    local selectors={{'choice','MPX_H3OPT_APPROACH'},{'vault','MPX_H3OPT_TARGET'},{'gunman','MPX_H3OPT_CREWWEAP'},{'driver','MPX_H3OPT_CREWDRIVER'},{'hacker','MPX_H3OPT_CREWHACKER'},{'last_approach','MPX_H3_LAST_APPROACH'},{'hard_approach','MPX_H3_HARD_APPROACH'},{'masks','MPX_H3OPT_MASKS'},{'loadout','MPX_H3OPT_WEAPS'},{'getaway','MPX_H3OPT_VEHS'}}
    planning('Apply planning selections',function() ready(false); for _,v in ipairs(selectors) do A.setstat(v[2],(v[1]=='choice' and h.choice or h.field_values[v[1]])-1) end; return 'Selections applied' end)
    planning('Unlock Additional Objectives',function() ready(false);local slot=A.getstat('MPPLY_LAST_MP_CHAR');assert(slot==0 or slot==1,'Invalid character slot');local set=assert(STATS and STATS.SET_PACKED_STAT_BOOL,'Packed stat setter unavailable');local get=assert(STATS.GET_PACKED_STAT_BOOL,'Packed stat getter unavailable');assert(set(26969,true,slot)~=false,'Packed stat write rejected');local v=get(26969,slot);assert(v==true or v==1,'Packed stat readback mismatch');return 'Additional objectives applied' end)
    planning('Read planning selections',function() ready(false); for _,v in ipairs(selectors) do local n=A.getstat(v[2])+1; if v[1]=='choice' then if h.choices[n] then h.choice=n end else for _,f in ipairs(h.fields) do if f.key==v[1] and f.items[n] then h.field_values[v[1]]=n end end end end; return 'Planning selections read' end)

    h.live_actions[h.prep]=function() ready(false); batch({
        {"MPX_H3OPT_BITSET0", -1},
        {"MPX_H3OPT_BITSET1", -1},
        {"MPX_H3OPT_ACCESSPOINTS", -1},
        {"MPX_H3OPT_POI", -1},
        {"MPX_H3OPT_BODYARMORLVL", 3},
        {"MPX_H3OPT_DISRUPTSHIP", 3},
        {"MPX_H3OPT_KEYLEVELS", 2},
        {"MPX_CAS_HEIST_FLOW", -1}
    }); return 'Preparation updated' end
    function h.reset_planning() ready(false); batch({{'MPX_H3OPT_APPROACH',0},{'MPX_H3OPT_TARGET',0},{'MPX_H3OPT_CREWWEAP',0},{'MPX_H3OPT_CREWDRIVER',0},{'MPX_H3OPT_CREWHACKER',0},{'MPX_H3_LAST_APPROACH',0},{'MPX_H3_HARD_APPROACH',0},{'MPX_H3OPT_MASKS',0},{'MPX_H3OPT_WEAPS',0},{'MPX_H3OPT_VEHS',0},{'MPX_H3OPT_BITSET0',0},{'MPX_H3OPT_BITSET1',0},{'MPX_H3OPT_ACCESSPOINTS',0},{'MPX_H3OPT_POI',0},{'MPX_H3OPT_BODYARMORLVL',0},{'MPX_H3OPT_DISRUPTSHIP',0},{'MPX_H3OPT_KEYLEVELS',0},{'MPX_CAS_HEIST_FLOW',0}}); return 'Planning reset' end

    h.cut_min=5; h.cut_max=500
    local function board() ready(false); assert(A.active('gb_casino_heist_planning'),'Open the relevant heist planning board first') end
    function h.apply_cuts() board(); for i=1,4 do local v=assert(math.tointeger(h.cuts[i])); assert(v>=5 and v<=500 and v%5==0,'Invalid cut'); A.global_write(1973762+1497+736+92+i,v) end; return 'Board cuts applied' end
    function h.read_cuts() board(); for i=1,4 do local v=A.global_read(1973762+1497+736+92+i); if v>=5 and v<=500 and v%5==0 then h.cuts[i]=v end end; h.preset=3; return 'Board cuts read' end
    function h.reset_cuts() for i=1,4 do h.cuts[i]=25 end; h.preset=1; return h.apply_cuts() end

    action('Instant Finish',function()  write_mission({{20412,12},{20412+1062,5},{20412+1740+1,80},{20412+2686,10000000},{29326+1,99999},{32785+1+68,99999}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)
    planning('Clear Casino cooldown',function() ready(false); batch({{'MPPLY_H3_COOLDOWN',0},{'MPX_H3_COMPLETEDPOSIX',0}}); return 'Cooldown updated' end)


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
    action('Skip Mission Objective',function() ready(true);  write_mission({{20412+2,function(v) return v|(1<<17) end}}); return 'Objective skip requested' end)
    action('Fail Current Mission',function() ready(true);  write_mission({{20412+1,function(v) return v|(1<<16)|(1<<20) end}}); return 'Mission failure requested' end)
    local choose_lives=option('team_lives','Team lives',{'1','2','3','5','10','25','50','100'},{1,2,3,5,10,25,50,100},3)
    action('Apply Team Lives',function() ready(true);  write_mission({{26838+1325+1,choose_lives()}}); return 'Team lives requested' end)
    action('Read Team Lives',function() ready(true);  return 'Team lives: '..A.local_read(mission_hash(),26838+1325+1) end)
    local grab=false; local grab_next=0; local grab_seen=false
    action('Start Trolley Auto Grab',function() ready(nil); grab=true; grab_seen=false; grab_next=0; return 'Auto grab armed' end)
    action('Stop Trolley Auto Grab',function() grab=false; return 'Auto grab stopped' end)
    action('Inspect Auto Grab',function() return grab and 'Auto grab armed' or 'Auto grab off' end)
    ticks[#ticks+1]=function(now)
        if not grab or now<grab_next then return end; grab_next=now+1000
        if not A.active(controller) then if grab_seen then grab=false end; return end
        local ok,err=pcall(function() ready(true);  local hash=mission_hash(); grab_seen=true; local state=A.local_read(hash,10713); if state==3 then A.local_write(controller,hash,10713,4) elseif state==4 then A.float_local(controller,hash,10713+14,2.0) end end)
        if not ok then grab=false; h.last='Auto grab stopped: '..tostring(err) end
    end
    stops[#stops+1]=function() grab=false end
    local solo=require('auroraui_enhanced.heists.solo_runtime')({
        now=A.now,online=A.online,transition=A.transition,controller=function() return A.active('fm_mission_controller') or A.active('fm_mission_controller_2020') or A.active('fm_mission_controller_v3') end,
        active=A.active,read_global=A.global_read,write_global=A.global_write,read_local=function(n,i) return A.local_read(A.hash(n),i) end,write_local=function(n,i,v) return A.local_write(n,A.hash(n),i,v) end,log=function(msg) h.last=msg end})
    h.solo_busy=solo.busy
    action('Arm Solo Launch',function() ready(nil); if h.claim_solo then h.claim_solo() end; solo.start('Casino'); return solo.status() end)
    action('Stop Solo and Restore',function() solo.stop('manual restore'); return solo.status() end)
    action('Inspect Solo Launch',function() return solo.status() end)
    ticks[#ticks+1]=function() if solo.busy() then solo.tick() end end
    stops[#stops+1]=function() if solo.busy() then solo.stop('unload'); assert(not solo.busy(),'Solo restoration pending') end end

    h.add_field('disruption','Guard equipment',{'Elite','Pro','Unit','Rookie'},1,true)
    h.add_field('security_pass','Security pass',{'None','Level 1','Level 2'},1,true)
    planning('Apply security selections',function() ready(false); A.setstat('MPX_H3OPT_DISRUPTSHIP',h.field_values.disruption-1); A.setstat('MPX_H3OPT_KEYLEVELS',h.field_values.security_pass-1); redraw('gb_casino_heist_planning',219,false); return 'Security selections applied' end)
    planning('Reload planning boards',function() ready(false); redraw('gb_casino_heist_planning',219,true); return 'Board refresh requested' end)
    planning('Match hard mode to approach',function() ready(false); local a=A.getstat('MPX_H3OPT_APPROACH'); assert(a>=1 and a<=3,'Select approach first'); A.setstat('MPX_H3_HARD_APPROACH',a); redraw('gb_casino_heist_planning',219,false); return 'Hard approach updated' end)
    for _,spec in ipairs({{'Silent & Sneaky',1,3,127,1,262399},{'Big Con',2,3,799,0,913623},{'Aggressive',3,1,799,1,1835223}}) do
        planning(spec[1]..' Diamonds Preset',function() ready(false); for k,v in pairs({H3OPT_APPROACH=spec[2],H3_LAST_APPROACH=spec[3],H3OPT_TARGET=3,H3OPT_BITSET1=spec[4],H3OPT_DISRUPTSHIP=3,H3OPT_KEYLEVELS=2,H3_BOARD_DIALOGUE2=-1,H3OPT_CREWWEAP=4,H3OPT_CREWDRIVER=5,H3OPT_CREWHACKER=5,H3OPT_VEHS=2,H3OPT_WEAPS=spec[5],H3OPT_BITSET0=spec[6],H3OPT_MASKS=2}) do A.setstat('MPX_'..k,v) end; redraw('gb_casino_heist_planning',219,false); return 'Planning preset applied' end)
    end
    local fees={'CH_LESTER_CUT','HEIST3_PREPBOARD_GUNMEN_KARL_CUT','HEIST3_PREPBOARD_GUNMEN_GUSTAVO_CUT','HEIST3_PREPBOARD_GUNMEN_CHARLIE_CUT','HEIST3_PREPBOARD_GUNMEN_CHESTER_CUT','HEIST3_PREPBOARD_GUNMEN_PATRICK_CUT','HEIST3_DRIVERS_KARIM_CUT','HEIST3_DRIVERS_TALIANA_CUT','HEIST3_DRIVERS_EDDIE_CUT','HEIST3_DRIVERS_ZACH_CUT','HEIST3_DRIVERS_CHESTER_CUT','HEIST3_HACKERS_CHRISTIAN_CUT','HEIST3_HACKERS_YOHAN_CUT','HEIST3_HACKERS_AVI_CUT','HEIST3_HACKERS_RICKIE_CUT','HEIST3_HACKERS_PAIGE_CUT','HEIST3_FINALE_CLEAN_VEHICLE','HEIST3_FINALE_DECOY_GUNMAN'}
    planning('Remove AI crew cuts',function() ready(false); for _,n in ipairs(fees) do backup.write('ti',A.hash(n),0) end; return 'Crew cut changes applied' end)

    action('Complete Active Minigame',function()
        ready(true); local hash=mission_hash(); local fields={{189,0},{186,0},{201,7},{1314+135,3},{12239+24,7},{10567+2,8},{64655,5},{1588,2},{55028,function(v) return v|1 end},{56098,function(v) return v|1 end},{10233,function(v) return v|(1<<9)|(1<<18)|(1<<26)|(1<<28) end}}
        write_mission(fields); A.float_local(controller,hash,10527+11,1.0); return 'Classic minigame requested'
    end)

    action('Force Ready',function() ready(true);  mission_hash(); for i=0,3 do A.global_write(1978125+1+i*68+8+i,1) end; return 'Ready flags requested' end)
    local gunmen={'Karl Abolaji','Gustavo Mota','Charlie Reed','Chester McCoy','Patrick McReary'}
    local approaches={'Silent & Sneaky','Big Con','Aggressive'}
    local gunsets={{{'Micro SMG','Machine Pistol'},{'Micro SMG','Shotgun'},{'Shotgun','Revolver'}},{{'Rifle','Shotgun'},{'Rifle','Shotgun'},{'Rifle','Shotgun'}},{{'SMG','Shotgun'},{'Machine Pistol','Shotgun'},{'SMG','Shotgun'}},{{'MK II Shotgun','MK II Rifle'},{'MK II SMG','MK II Rifle'},{'MK II Shotgun','MK II Rifle'}},{{'Combat PDW','Rifle'},{'Shotgun','Rifle'},{'Shotgun','Combat MG'}}}
    local wl,wv={},{}; for g,sets in ipairs(gunsets) do for a,items in ipairs(sets) do for j,label in ipairs(items) do wl[#wl+1]=gunmen[g]..' / '..approaches[a]..' / '..label; wv[#wv+1]={g,a,j-1} end end end
    local weapon=option('named_weapon','Named weapon loadout',wl,wv)
    planning('Apply named weapon loadout',function() ready(false); local v=weapon(); assert(A.getstat('MPX_H3OPT_CREWWEAP')==v[1] and A.getstat('MPX_H3OPT_APPROACH')==v[2],'Choose matching gunman and approach first'); A.setstat('MPX_H3OPT_WEAPS',v[3]); redraw('gb_casino_heist_planning',219,false); return 'Weapon loadout applied' end)
    local drivers={'Karim Deniz','Taliana Martinez','Eddie Toh','Zach Nelson','Chester McCoy'}
    local cars={{'Issi Classic','Asbo','Kanjo','Sentinel Classic'},{'Retinue MK II','Drift Yosemite','Sugoi','Jugular'},{'Sultan Classic','Gauntlet Classic','Ellie','Komoda'},{'Manchez','Stryder','Defiler','Lectro'},{'Zhaba','Vagrant','Outlaw','Everon'}}
    local vl,vv={},{}; for d,items in ipairs(cars) do for j,label in ipairs(items) do vl[#vl+1]=drivers[d]..' / '..label; vv[#vv+1]={d,j-1} end end
    local car=option('named_car','Named getaway vehicle',vl,vv)
    planning('Apply named getaway vehicle',function() ready(false); local v=car(); assert(A.getstat('MPX_H3OPT_CREWDRIVER')==v[1],'Choose matching driver first'); A.setstat('MPX_H3OPT_VEHS',v[2]); redraw('gb_casino_heist_planning',219,false); return 'Getaway vehicle applied' end)

    h.locations={}; for _,v in ipairs({{'Videogeddon Arcade',1721,-1653,13.0,false,false},{'Diamond Casino Entrance',925,46,81.1,false,false},{'Casino Parking',900,-103,75.0,true,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    for _,v in ipairs({{'Loading Bay',2554,-281.4,-64.7},{'Utility Room',2519.9,-255.3,-24.1},{'Elevator Shaft',2572.9,-253.4,-64.7},{'Cash Room',2520.800293,-286.952271,-58.723015},{'Basement',2514.624756,-278.059235,-70.722969},{'Mantrap',2434.303711,-240.453247,-70.806534},{'Vault',2488.3,-267.4,-70.6}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() ready(true); assert(A.active(controller),'Controller inactive'); A.teleport(v[2],v[3],v[4],false,false); return 'Teleport requested' end end
    return h
end
