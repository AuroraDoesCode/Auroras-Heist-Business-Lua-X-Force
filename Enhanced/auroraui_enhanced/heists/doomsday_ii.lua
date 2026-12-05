 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'doomsday_ii','Act II - The Bogdan Problem','Complete Preps & Setups','Inspect Doomsday Prep Progress',
        {'Doomsday Skip Cutscene','Mission Diagnostics','Refresh Status'},nil,nil,true)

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
        assert(A.getstat('MPX_DBASE_OWNED')>0,'Required heist property not owned')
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
    local function plan_guard() ready(false); for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do assert(A.threads(n)==0,'Mission active or thread query unavailable') end end
    h.live_actions[h.prep]=function() plan_guard(); batch({{'MPX_GANGOPS_FLOW_MISSION_PROG',240},{'MPX_GANGOPS_HEIST_STATUS',229378},{'MPX_GANGOPS_FLOW_NOTIFICATIONS',1557},{'MPX_GANGOPS_FM_MISSION_PROG',-1}}); return 'Act preparations updated' end
    function h.reset_planning() ready(false); return 'Act status: '..A.getstat('MPX_GANGOPS_HEIST_STATUS')..' / progress: '..A.getstat('MPX_GANGOPS_FLOW_MISSION_PROG') end
    planning('Clear Doomsday cooldown',function() ready(false); A.setstat('MPX_GANGOPS_LAUNCH_TIME',os.time()-2629743); return 'Cooldown updated' end)

    h.cut_min=5; h.cut_max=500

    action('Instant Finish',function()  write_mission({{20412,12},{32785+97,80},{29326+1,99999},{32785+1+68,99999}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)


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
    local extraction,solo
    action('Skip Mission Objective',function() ready(true);  write_mission({{20412+2,function(v) return v|(1<<17) end}}); if extraction then extraction.manual(solo) end; return 'Objective skip requested' end)
    action('Fail Current Mission',function() ready(true);  write_mission({{20412+1,function(v) return v|(1<<16)|(1<<20) end}}); return 'Mission failure requested' end)
    local choose_lives=option('team_lives','Team lives',{'1','2','3','5','10','25','50','100'},{1,2,3,5,10,25,50,100},3)
    action('Apply Team Lives',function() ready(true);  write_mission({{26838+1325+1,choose_lives()}}); return 'Team lives requested' end)
    action('Read Team Lives',function() ready(true);  return 'Team lives: '..A.local_read(mission_hash(),26838+1325+1) end)
    local function bogdan_player()
        local ok,pid,players=pcall(function()
            local compat=require('auroraui_enhanced.native_compat')
            local count=compat.read('NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS')
            if count==nil then count=require('auroraui_enhanced.native_registry').call('NETWORK.NETWORK_GET_NUM_CONNECTED_PLAYERS') end
            if count~=1 then return nil,count end
            local get=A.binding('PLAYER','PLAYER_ID',PLAYER and PLAYER.PLAYER_ID,true)
            local p=get and math.tointeger(get())
            if p and p>=0 and p<32 then return p,count end
        end)
        if ok then return pid,players end
    end
    solo=require('auroraui_enhanced.heists.solo_runtime')({
        bogdan_player=bogdan_player,
        now=A.now,online=A.online,transition=A.transition,controller=function() local found; for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do local t=A.threads(n); if t==nil or t>1 or (t==1 and found) then return true end; if t==1 then found=n end end; return found end,host=A.host,
        accept_root=function(id) if id==0 or id==0xffffffff then return false end; for _,i in ipairs({8}) do if (A.global_read(262145+4708+1+i)&0xffffffff)==id then return true end end; return false end,
        active=A.active,read_global=A.global_read,write_global=A.global_write,read_local=function(n,i) return A.local_read(A.hash(n),i) end,write_local=function(n,i,v) return A.local_write(n,A.hash(n),i,v) end,log=function(msg) h.last=msg; require('auroraui_enhanced.mission_trace').event('SOLO LIFECYCLE',h.id..' | '..msg) end})
    local avenger=require("auroraui_enhanced.heists.bogdan_avenger")(A,bogdan_player,function(tag,msg) require("auroraui_enhanced.mission_trace").event(tag,msg) end)
    local sub_exit=require("auroraui_enhanced.heists.bogdan_sub_exit")(A,bogdan_player,function(tag,msg) require("auroraui_enhanced.mission_trace").event(tag,msg) end)
    extraction=require("auroraui_enhanced.heists.bogdan_extraction")(A,bogdan_player,sub_exit,function(tag,msg) require("auroraui_enhanced.mission_trace").event(tag,msg) end)
    h.solo_busy=solo.busy
    action('Arm Solo Launch',function() assert(g_util.is_enhanced_version(),'Enhanced only'); assert(A.online(),'Online session required'); assert(A.getstat('MPX_DBASE_OWNED')>0,'Required heist property not owned'); if h.claim_solo then h.claim_solo() end; solo.start('Doomsday'); avenger.reset(); sub_exit.reset(); extraction.reset(); solo.tick(); return solo.status() end)
    action('Stop Solo and Restore',function() solo.stop('manual restore'); return solo.status() end)
    action('Inspect Solo Launch',function() return solo.status() end)
    ticks[#ticks+1]=function(now) if solo.busy() then solo.tick() end; sub_exit.tick(solo,now or A.now()); extraction.tick(solo,now or A.now()); avenger.tick(solo,now or A.now()) end
    stops[#stops+1]=function() if solo.busy() then solo.stop('unload'); assert(not solo.busy(),'Solo restoration pending') end end

    planning('Acquire equipment only',function() plan_guard(); A.setstat('MPX_GANGOPS_FM_MISSION_PROG',-1); return 'Equipment updated' end)
    planning('Reset Doomsday Preps',function() plan_guard(); batch({{'MPX_GANGOPS_FLOW_MISSION_PROG',240},{'MPX_GANGOPS_HEIST_STATUS',0},{'MPX_GANGOPS_FLOW_NOTIFICATIONS',1557},{'MPX_GANGOPS_FM_MISSION_PROG',0}}); return 'Preps reset' end)

    action('Complete Active Minigame',function()
        ready(true); local hash=mission_hash(); local fields={{189,0},{186,0},{201,7},{1314+135,3},{12239+24,7},{10567+2,8},{64655,5},{1588,2},{55028,function(v) return v|1 end},{56098,function(v) return v|1 end},{10233,function(v) return v|(1<<9)|(1<<18)|(1<<26)|(1<<28) end}}
        write_mission(fields); A.float_local(controller,hash,10527+11,1.0); return 'Classic minigame requested'
    end)

    action('Force Ready',function() ready(true);  mission_hash(); for i=0,3 do A.global_write(1882797+1+i*321+55+i,1) end; return 'Ready flags requested' end)
    require('auroraui_enhanced.heists.cut_hold').install(h,A,ready,function(tag,msg) require('auroraui_enhanced.mission_trace').event(tag,msg) end)
    return h
end
