 
local new_preview=require('auroraui_enhanced.heists.preview_state')
local A=require('auroraui_enhanced.heists.runtime_api')
return function(note)
    local h=new_preview(note,'pacific','Pacific Standard Job','Complete Apartment Setups','Reset Apartment Planning',
        {'Instant Finish','Skip Mission Objective','Fail Current Mission','Skip Cutscene','Complete Active Minigame','Mission Diagnostics'},nil,nil,true,4)
    local controller='fm_mission_controller'
    local launcher='fmmc_launcher'
    local key='THE_PACIFIC_STANDARD_JOB'
    local strand=4
    local cut_base=1938374+3008
    h.live=true; h.cut_max=500; h.cut_min=15
    h.mission_status={controller=controller,checked=false}
    h.lives_index=3
    h.lives_options={'1','2','3','5','10','25','50','100'}
    local lives_values={1,2,3,5,10,25,50,100}
    function h.run(fn,...)
        local ok,result=pcall(fn,...)
        h.last=ok and (type(result)=='string' and result or 'Action requested; verify in game') or ('Error: '..tostring(result):gsub('^.-:%d+: ',''))
        note(h.title..': '..h.last)
        return ok,result
    end
    local function mission_hash()
        A.ready(nil)
        assert(A.active(controller),'Mission controller inactive')
        local own,host,reason=A.host(controller)
        assert(own~=nil,'Mission script host unavailable: '..tostring(reason))
        assert(own,'Mission hosted by player '..tostring(host)..'; no writes performed')
        return A.hash(controller)
    end
    local function write_mission(fields)
        local hash=mission_hash(); local values={}
        for i,f in ipairs(fields) do
            local v=A.local_read(hash,f[1])
            values[i]=assert(math.tointeger(type(f[2])=='function' and f[2](v) or f[2]),'Invalid completion value')
        end
        for i,f in ipairs(fields) do A.local_write(controller,hash,f[1],values[i]) end
    end
    function h.unlock(select)
        A.ready(nil)
        local hash=g_tunables.get_int(A.hash('ROOT_ID_HASH_'..key))
        assert(type(hash)=='number' and hash~=0,'Invalid heist hash')
        local stat='MPX_HEIST_SAVED_STRAND_'..strand
        A.setstat(stat,hash); A.setstat(stat..'_L',5)
        if select then A.global_write(2635459,hash); A.setstat('MPX_CURRENT_HEIST_STRAND',strand)
        else A.setstat(stat..'_M',5) end
        return select and 'Heist selected' or 'Heist unlocked'
    end
    function h.complete_preps() A.ready(false); A.setstat('MPX_HEIST_PLANNING_STAGE',-1); return 'Setups updated' end
    function h.reset_planning() A.ready(false); A.setstat('MPX_HEIST_PLANNING_STAGE',0); return 'Planning reset' end
    function h.inspect_planning() A.ready(false); return 'Planning stage: '..tostring(A.getstat('MPX_HEIST_PLANNING_STAGE')) end
    function h.instant_finish()
        write_mission({{20412+1062,5},{20412+1232+1,999999},{20412+1,function(v) return v | (1<<9) | (1<<16) end}})
        return 'Finish requested; verify in game'
    end
    function h.skip_objective()
        write_mission({{20412+2,function(v) return v | (1<<17) end}})
        return 'Objective skip requested'
    end
    function h.fail_mission()
        write_mission({{20412+1,function(v) return v | (1<<16) | (1<<20) end}})
        return 'Mission failure requested'
    end
    function h.skip_cutscene()
        A.ready(true); assert(A.active(controller),'Mission controller unavailable')
        local playing=assert(A.binding('CUTSCENE','IS_CUTSCENE_PLAYING',CUTSCENE and CUTSCENE.IS_CUTSCENE_PLAYING),'Cutscene query unavailable')
        assert(playing(),'No cutscene playing')
        assert(A.binding('CUTSCENE','STOP_CUTSCENE_IMMEDIATELY',CUTSCENE and CUTSCENE.STOP_CUTSCENE_IMMEDIATELY),'Cutscene stop unavailable')()
        return 'Cutscene skip requested'
    end
    function h.apply_lives()
        A.ready(true); write_mission({{26838+1325+1,lives_values[h.lives_index]}})
        return 'Team lives requested: '..lives_values[h.lives_index]
    end
    function h.read_lives()
        A.ready(true); assert(A.active(controller),'Start the relevant finale first')
        return 'Team lives: '..A.local_read(A.hash(controller),26838+1325+1)
    end
    function h.complete_minigame()
         
        local hash=mission_hash()
        local fields={{189,0},{186,0},{201,7},{1314+135,3},{12239+24,7},{10567+2,8},{64655,5},{1588,2},
            {55028,function(v) return v|1 end},{56098,function(v) return v|1 end},{10233,function(v) return v|(1<<9)|(1<<18)|(1<<26)|(1<<28) end}}
        assert(type(SCRIPT.SET_LOCAL_F)=='function','Float local API unavailable')
        write_mission(fields); assert(A.active(controller),'Mission stopped')
        assert(SCRIPT.SET_LOCAL_F(hash,10527+11,1.0)~=false,'Float local write rejected')
        return 'Classic minigame completion requested'
    end
    local solo=require('auroraui_enhanced.heists.solo_runtime')({
        now=A.now,online=A.online,transition=A.transition,
        controller=function() local found; for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do local t=A.threads(n); if t==nil or t>1 or (t==1 and found) then return true end; if t==1 then found=n end end; return found end,
        host=A.host,active=A.active,read_global=A.global_read,write_global=A.global_write,
        read_local=function(n,i) return A.local_read(A.hash(n),i) end,
        write_local=function(n,i,v) return A.local_write(n,A.hash(n),i,v) end,
        expected_root=function() return A.global_read(262145+9212) end,
        log=function(msg) h.last=msg; require('auroraui_enhanced.mission_trace').event('SOLO LIFECYCLE',h.id..' | '..msg) end})
    h.solo_busy=solo.busy
    function h.solo_launch()
        if A.active(launcher) and A.transition() then assert(g_util.is_enhanced_version(),'Enhanced only'); assert(A.online(),'Online session required') else A.ready(nil) end
        if h.claim_solo then h.claim_solo() end
        solo.start('Apartment'); solo.tick(); return solo.status()
    end
    function h.tick() if solo.busy() then solo.tick() end end
    function h.shutdown() if solo.busy() then solo.stop('unload'); assert(not solo.busy(),'Solo restoration pending') end end
    function h.refresh_mission()
        local status={controller=controller,checked=true}
        local ok,err=pcall(function()
            status.threads=assert(A.threads(controller),'Thread query unavailable')
            if status.threads>0 then status.owned,status.host,status.reason=A.host(controller,true) end
        end)
        if not ok then status.error=tostring(err) end
        h.mission_status=status
        h.last=status.error and 'Controller status unavailable' or ('Controller threads: '..status.threads)
        note(h.title..': '..h.last)
        return not status.error,status
    end
    h.live_actions={['Instant Finish']=h.instant_finish,['Skip Mission Objective']=h.skip_objective,['Fail Current Mission']=h.fail_mission,
        ['Skip Cutscene']=h.skip_cutscene,['Complete Active Minigame']=h.complete_minigame,[h.prep]=h.complete_preps}
    for _,label in ipairs({'Stop Solo and Restore','Inspect Solo Launch'}) do h.actions[#h.actions+1]=label end
    h.live_actions['Stop Solo and Restore']=function() solo.stop('manual restore'); return solo.status() end
    h.live_actions['Inspect Solo Launch']=function() return solo.status() end
    h.locations={}; for _,v in ipairs({{'Pacific Standard Bank',235,217,106.3,false,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    require('auroraui_enhanced.heists.cut_hold').install(h,A,A.ready,function(tag,msg) require('auroraui_enhanced.mission_trace').event(tag,msg) end)
    return h
end
