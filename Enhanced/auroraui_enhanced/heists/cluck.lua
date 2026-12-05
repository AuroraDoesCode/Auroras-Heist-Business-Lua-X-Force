 
local new_heist_preview = require('auroraui_enhanced.heists.preview_state')
local A = require('auroraui_enhanced.heists.runtime_api')
local controller='fm_mission_controller_2020'
local progress='MPX_SALV23_INST_PROG'
local cooldown='MPX_SALV23_CFR_COOLDOWN'
 
local stages={'Slush Fund','Breaking and Entering','Concealed Weapons / Hit and Run','Hit and Run (weapons done)','Concealed Weapons (vehicle done)','Disorganized Crime','Scene of the Crime'}
local masks={0,1,3,7,11,15,31}
local stage_index={}; for i,v in ipairs(masks) do stage_index[v]=i end
local names={'Slush Fund','Breaking and Entering','Concealed Weapons','Hit and Run','Disorganized Crime','Scene of the Crime','Scene of the Crime (first run)'}
local root_global=4718592+139431
local roots=262145+33606+1  
local function int(v,message) return assert(math.tointeger(v),message) end
local function root(v) return int(v,'Mission identity unavailable') & 0xffffffff end
local function job()
    local id=root(A.global_read(root_global))
    if id==0 or id==0xffffffff then return nil,id end
    local match
    for i=0,6 do
        local candidate=root(A.global_read(roots+i))
        if candidate~=0 and candidate~=0xffffffff and candidate==id then
            assert(match==nil,'Ambiguous Cluckin Bell mission identity')
            match=i
        end
    end
    return match,id
end
local function mission_context(require_host)
    A.ready(true)
    assert(A.threads(controller)==1,'Exactly one mission controller required')
    assert(A.active(controller),'Mission controller inactive')
    local stage,id=job(); assert(stage~=nil,'Active mission is not verified as Cluckin Bell')
    if require_host then
        local owned,host,why=A.host(controller,true)
        assert(owned==true,'Mission host required: '..tostring(why or host))
    end
    return A.hash(controller),stage,id
end
local function planning_context()
    A.ready(false)
    assert(not A.active(controller) and not A.active('fm_mission_controller') and not A.active('fmmc_launcher'),'Leave the mission/launcher before editing raid progress')
end
return function(note)
    local h=new_heist_preview(note,'cluck','Cluckin Bell Farm Raid','Apply selected stage','Reset preps',{},'Next stage',stages,false)
    h.connected=true; h.last='Ready; no actions performed'; h.live_actions={}; h.planning_actions={}; h.locations={}
    h.mission_status={controller=controller,checked=false}
    function h.run(fn,...)
        local ok,result=pcall(fn,...)
        h.last=ok and (type(result)=='string' and result or 'Action requested; verify in game') or ('Error: '..tostring(result):gsub('^.-:%d+: ',''))
        note(h.title..': '..h.last); return ok,result
    end
    local function action(label,fn) h.actions[#h.actions+1]=label; h.live_actions[label]=fn end
    local function planning(label,fn) h.planning_actions[#h.planning_actions+1]=label; h.live_actions[label]=fn end
    local function apply_stage(index)
        planning_context(); local value=assert(masks[index],'Invalid stage selection')
        A.setstat(progress,value); h.choice=index
        return 'Prep mask '..value..'; reopen Vincent menu: '..stages[index]
    end
    h.live_actions[h.prep]=function() return apply_stage(h.choice) end
    function h.reset_planning() return apply_stage(1) end
    planning('Read raid progress',function()
        planning_context(); local value=int(A.getstat(progress),'Raid progress unavailable')
        local index=stage_index[value]; if index then h.choice=index; return stages[index]..' | mask '..value end
        return 'Unmapped prep mask '..value..'; no changes made'
    end)
    planning('Complete all preps',function() return apply_stage(#masks) end)
     
    planning('Clear raid setup cooldown',function()
        planning_context(); A.setstat(cooldown,-1); return 'Setup cooldown cleared; transaction limits unchanged'
    end)
    planning('Read raid setup cooldown',function()
        planning_context(); return 'Saved setup cooldown: '..int(A.getstat(cooldown),'Cooldown unavailable')
    end)
    function h.refresh_mission()
        local status={controller=controller,checked=true}
        local ok,err=pcall(function()
            A.ready(nil)
            status.threads=assert(A.threads(controller),'Thread query unavailable')
            if status.threads>0 then
                status.owned,status.host,status.reason=A.host(controller,true)
                status.stage,status.root=job()
                if status.stage~=nil then status.phase=A.local_read(A.hash(controller),56504) end
            end
        end)
        if not ok then status.error=tostring(err) end
        h.mission_status=status
        h.last=not ok and ('Controller status unavailable: '..tostring(err)) or (status.stage~=nil and (names[status.stage+1]..' | phase '..tostring(status.phase)) or ('Controller threads: '..status.threads..' | Raid not identified'))
        note(h.title..': '..h.last); return ok,status
    end
     
     
    action('Instant Finish (solo)',function()
        local hash,stage,id=mission_context(true)
        local connected=assert(A.binding('NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS',NETWORK and NETWORK.NETWORK_GET_NUM_CONNECTED_PLAYERS,true),'Player count unavailable')
        assert(connected()==1,'Solo raid required')
        assert(A.local_read(hash,56504)==6,'Wait for active mission gameplay')
        local fields={{56504+1589,5},{56504+1776+1,999999},{56504+1,nil}}
        local original={}; for i,f in ipairs(fields) do original[i]=A.local_read(hash,f[1]) end
        fields[3][2]=original[3] | (1<<9) | (1<<16)
        local current,stage_now,id_now=mission_context(true)
        assert(current==hash and stage_now==stage and id_now==id and connected()==1 and A.local_read(hash,56504)==6,'Mission changed')
        for i,f in ipairs(fields) do assert(A.local_read(hash,f[1])==original[i],'Mission state changed') end
        for _,f in ipairs(fields) do A.local_write(controller,hash,f[1],f[2]) end
        return 'Finish requested: '..names[stage+1]..'; verify completion and payout in game'
    end)
    action('Skip Cutscene',function()
        mission_context(false)
        local playing=assert(A.binding('CUTSCENE','IS_CUTSCENE_PLAYING',CUTSCENE and CUTSCENE.IS_CUTSCENE_PLAYING),'Cutscene API unavailable')
        assert(playing(),'No cutscene playing')
        assert(A.binding('CUTSCENE','STOP_CUTSCENE_IMMEDIATELY',CUTSCENE and CUTSCENE.STOP_CUTSCENE_IMMEDIATELY),'Cutscene API unavailable')()
        return 'Cutscene skip requested'
    end)
    action('Mission Diagnostics',h.refresh_mission)
    local function location(label,xyz,keep_vehicle,activity)
        h.locations[#h.locations+1]=label
        h.live_actions[label]=function()
            A.ready(activity); A.teleport(xyz[1],xyz[2],xyz[3],keep_vehicle,false)
            return 'Teleport requested: '..label
        end
    end
     
    location('Teleport: Vincent / Police Station',{-1093.296,-807.027,19.284},true,false)
    location('Teleport: Cluckin Bell Factory',{-139,6261,31.5},true,nil)
    return h
end
