 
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
    local function board()
        A.ready(false); assert(A.active(launcher),'Open the relevant heist planning board first')
        local mission=A.local_read(A.hash(launcher),20196+34)
        local current=A.global_read(2686124+PLAYER.PLAYER_ID()*77+24+2)
        local two=(mission==1328892776 or current==1328892776)
        assert(two==(h.player_slots==2),'Selected helper does not match board player count')
    end
    function h.apply_cuts()
        board(); local values={}
        for i=1,4 do
            local v=i<=h.player_slots and h.cuts[i] or 0
            assert(math.tointeger(v) and (i>h.player_slots or v>=h.cut_min) and v<=500 and v%5==0,'Invalid cut: '..i)
            values[i]=v
        end
        for i,v in ipairs(values) do A.global_write(cut_base+i,v) end
        return 'Cuts applied: '..table.concat(values,' / ')
    end
    function h.reset_cuts()
        board(); for i=1,h.player_slots do h.cuts[i]=100//h.player_slots end; h.preset=1
        return h.apply_cuts()
    end
    function h.read_cuts()
        board(); local values={}
        for i=1,h.player_slots do values[i]=A.global_read(cut_base+i) end
        for i,v in ipairs(values) do if v>=0 and v<=500 and v%5==0 then h.cuts[i]=v end end
        h.preset=3; return 'Board cuts: '..table.concat(values,' / ')
    end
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
    function h.solo_launch()
        A.ready(nil); assert(A.active(launcher),'Open mission lobby first')
        local hash=A.hash(launcher); local variation=A.local_read(hash,20196+34)
        assert(variation>0,'No mission variation selected')
        local current=A.global_read(2686124+PLAYER.PLAYER_ID()*77+24+2)
        assert((variation==1328892776 or current==1328892776)==(h.player_slots==2),'Selected helper does not match lobby player count')
        local variation_index=794989+4+1+variation*95+75
        assert(variation_index<=0x7fffffff,'Launcher variation cannot be used as a global index')
        A.global_read(variation_index)
        for _,w in ipairs({{3769,1},{3772,1},{3773,1},{3776,1},{196664,0}}) do A.global_write(4718592+w[1],w[2]) end
        A.local_write(launcher,hash,20196+15,1)
        A.global_write(variation_index,1)
        return 'Solo launch requested'
    end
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
    h.locations={}; for _,v in ipairs({{'Pacific Standard Bank',235,217,106.3,false,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    return h
end
