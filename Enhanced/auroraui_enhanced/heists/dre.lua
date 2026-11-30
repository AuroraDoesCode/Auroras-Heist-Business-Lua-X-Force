 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'dre','Dr. Dre Contract','Complete Dr. Dre Preps','Reset Dr. Dre Progress',
        {'Dr. Dre Skip Cutscene','Mission Diagnostics','Refresh Status'},nil,nil,false)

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
        assert(A.getstat('MPX_FIXER_HQ_OWNED')>0,'Required heist property not owned')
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

    h.live_actions[h.prep]=function() ready(false); batch({{'MPX_FIXER_STORY_BS',4095},{'MPX_FIXER_STORY_STRAND',0}}); return 'Preparation updated' end
    function h.reset_planning() ready(false); batch({{'MPX_FIXER_STORY_BS',3},{'MPX_FIXER_STORY_STRAND',0}}); return 'Planning reset' end

    action('Instant Finish',function()  write_mission({{56504+1,51338752},{56504+1776+1,50}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)
    planning('Unlock Dr. Dre Contract',function() ready(false); batch({{'MPX_FIXER_COMPLETED_BS',-1},{'MPX_FIXER_GENERAL_BS',-1},{'MPX_FIXER_FIRST_TIME',1},{'MPX_FIXER_STORY_BS',3},{'MPX_FIXER_STORY_STRAND',0}}); return 'Contract unlocked' end)
    planning('Clear Dr. Dre cooldown',function() ready(false); A.setstat('MPX_FIXER_STORY_COOLDOWN',0); return 'Cooldown stat updated' end)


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
    action('Skip Mission Objective',function() ready(true);  write_mission({{56504+2,function(v) return v|(1<<17) end}}); return 'Objective skip requested' end)
    action('Fail Current Mission',function() ready(true);  write_mission({{56504+1,function(v) return v|(1<<16)|(1<<20) end}}); return 'Mission failure requested' end)

    local payout=option('payout','Finale payout',{'$1m','$1.25m','$1.5m','$2m','$2.5m'},{1000000,1250000,1500000,2000000,2500000})
    planning('Apply finale payout',function() ready(nil); backup.write('ti',A.hash('FIXER_FINALE_LEADER_CASH_REWARD'),payout()); return 'Payout applied' end)
    planning('Inspect finale payout',function() ready(nil); return 'Payout: '..g_tunables.get_int(A.hash('FIXER_FINALE_LEADER_CASH_REWARD')) end)
    planning('Restore finale payout',function() ready(nil); backup.restore('ti',A.hash('FIXER_FINALE_LEADER_CASH_REWARD')); return 'Payout restored' end)

    action('Complete Active Minigame',function()
        ready(true);  local hash=mission_hash(); local copy=A.local_read(hash,1767)
        write_mission({{10490+24,7},{1023+135,3},{31511,6},{1268,2},{1766,copy},{1768,3},{27642,function(v) return v|1 end},{30727,function(v) return v|(1<<9)|(1<<18)|(1<<26)|(1<<28) end}})
        A.float_local(controller,hash,32751+3,100.0)
        if A.local_read(hash,32725)==3 then
            local press=assert(A.binding('PAD','SET_CONTROL_VALUE_NEXT_FRAME',PAD and PAD.SET_CONTROL_VALUE_NEXT_FRAME,true),'Control API unavailable'); local f={{32726,2}}; for n=2,6,2 do f[#f+1]={32726+n,A.local_read(hash,32727+n)} end; write_mission(f); press(2,237,1.0)
        end
        return 'Modern minigame requested'
    end)

    local stage=option('story_stage','Story progress',{'Stage 1','Stage 2','Stage 3','Stage 4','Stage 5','Stage 6','Stage 7','Stage 8','Stage 9','Stage 10','Stage 11','Stage 12'},{0,1,2,3,4,5,6,7,8,9,10,11})
    planning('Apply story progress',function() ready(false); local i=stage(); A.setstat('MPX_FIXER_STORY_BS',(1<<(i+1))-1); A.setstat('MPX_FIXER_STORY_STRAND',i>=4 and i<=6 and 1 or i>=7 and i<=9 and 2 or 0); return 'Story progress applied' end)

    h.locations={}; for _,v in ipairs({{'Dre 1',507.766602,-605.932678,23.451139,false,false},{'Dre 2',-927.370483,-2923.859131,12.644426,false,false},{'Dre 3',-933.519897,-3010.231201,18.540413,false,false},{'Dre 4',-3036.250488,111.499924,10.599296,false,false},{'ULP Place',101.928909,-662.696899,43.792946,false,false},{'Intelligence A',102.285995,-743.904236,44.454739,false,false},{'Intelligence B',853.439697,-2339.465088,29.033638,true,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    return h
end
