 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'guzman','Oscar Guzman Flies Again','Preview Guzman stage','Reset Guzman stages',
        {'Guzman Skip Cutscene','Mission Diagnostics','Refresh Status'},'Stage',{'Up n Running','Mogul','Intel','Iron Mule','Ammunation','Titan Job'},false)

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
    h.prep='Apply selected stage'; h.reset='Reset Guzman stages'
    local masks={0,1,3,7,15,31}
    h.live_actions[h.prep]=function() ready(false); A.setstat('MPX_HACKER24_INST_BS',assert(masks[h.choice])); return 'Stage updated' end
    function h.reset_planning() ready(false); A.setstat('MPX_HACKER24_INST_BS',0); return 'Stage reset' end
    planning('Inspect stage',function() ready(false); local v=A.getstat('MPX_HACKER24_INST_BS'); for i,m in ipairs(masks) do if m==v then h.choice=i; return h.choices[i] end end; return 'Raw stage: '..v end)
    planning('Clear Guzman cooldown',function() ready(false); A.setstat('MPX_HACKER24_MFM_COOLDOWN',-1); return 'Cooldown updated' end)
    local opts={{'hard','Hard Mode',{51272}},{'mogul','Additional Mogul',{51265,51266}},{'mules','Additional Iron Mules',{51268,51269,51270,51271}},{'insurgent','Insurgent Pick-Up Custom',{51264}},{'crate','Weapon Crate',{51261}},{'armor','Heavy Armor',{51260}},{'upgrade','Mogul Upgrades',{51263}}}
    for _,v in ipairs(opts) do h.add_field(v[1],v[2],{'Off','On'}) end
    planning('Apply optional equipment',function() ready(false); local slot=STATS.STAT_GET_INT(A.hash('MPPLY_LAST_MP_CHAR')); assert(slot==0 or slot==1,'Invalid slot'); for _,v in ipairs(opts) do local on=h.field_values[v[1]]==2; for _,i in ipairs(v[3]) do STATS.SET_PACKED_STAT_BOOL(i,on,slot); assert(STATS.GET_PACKED_STAT_BOOL(i,slot)==on,'Packed bool mismatch') end end; return 'Equipment updated' end)

    action('Instant Finish',function() assert(A.getstat('MPX_HACKER24_INST_BS')==31,'Titan Job stage required'); write_mission({{56504+1589,5},{56504+1776+1,999999},{56504+1,function(v) return v | (1<<9) | (1<<16) end}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)

    planning('Enable all optional equipment',function() ready(false); for _,v in ipairs(opts) do if v[1]~='hard' then h.field_values[v[1]]=2 end end; return h.live_actions['Apply optional equipment']() end)
    planning('Disable all optional equipment',function() ready(false); for _,v in ipairs(opts) do h.field_values[v[1]]=1 end; return h.live_actions['Apply optional equipment']() end)

    h.locations={}; for _,v in ipairs({{'McKenzie Laptop',2147.685,4785.257,-46.374,false,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    h.locations[#h.locations+1]='Teleport: Hangar Entrance'; h.live_actions['Teleport: Hangar Entrance']=function() A.ready(nil); A.teleport_blip(903,true); return 'Hangar teleport requested' end
    return h
end
