 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'salvage','Salvage Yard','Preview robbery planning','Redraw Salvage planning board',
        {'Mission Diagnostics','Refresh Status'},'Slot',{'Slot 1','Slot 2','Slot 3'},false)

    local A=require('auroraui_enhanced.heists.runtime_api')
    local controller='fm_content_vehrob_cargo_ship'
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
        assert(A.getstat('MPX_SALVAGE_YARD_OWNED')>0,'Required heist property not owned')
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
     
     
    local diagnostic_controllers={
        {'Cargo Ship','fm_content_vehrob_cargo_ship'},
        {'Gangbanger','fm_content_vehrob_police'},
        {'Duggan','fm_content_vehrob_arena'},
        {'Podium','fm_content_vehrob_casino_prize'},
        {'McTony','fm_content_vehrob_submarine'},
    }
    function h.refresh_mission()
        local status={controller='Salvage Yard',checked=true,threads=0,controllers={}}
        local active,unknown={},0
        for _,entry in ipairs(diagnostic_controllers) do
            local ok,n=pcall(A.threads,entry[2])
            if not ok or type(n)~='number' or not math.tointeger(n) or n<0 then n=nil;unknown=unknown+1 end
            status.controllers[#status.controllers+1]={label=entry[1],script=entry[2],threads=n}
            if n then
                status.threads=status.threads+n
                if n>0 then active[#active+1]=entry end
            end
        end
        if unknown>0 then
            status.error='Thread query unavailable for '..unknown..' controller(s)'
        elseif status.threads==1 and #active==1 then
            status.controller=active[1][2];status.controller_label=active[1][1]
            local ok,own,host,reason=pcall(A.host,status.controller,true)
            if ok then status.owned,status.host,status.reason=own,host,reason
            else status.reason='Host query unavailable' end
        elseif status.threads>1 then
            status.reason='Multiple threads; active robbery not uniquely identified'
        end
        h.mission_status=status
        h.last=status.error or (status.controller_label and (status.controller_label..' controller active; verify mission') or ('Robbery controller threads: '..status.threads))
        note(h.title..': '..h.last); return not status.error,status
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
    h.prep='Complete Salvage preps'; h.reset='Reset Salvage preps'
    local function preps(v) ready(false); for _,name in ipairs({'GEN_BS','SCOPE_BS','FM_PROG','INST_PROG'}) do A.setstat('MPX_SALV23_'..name,v) end; redraw('vehrob_planning',547,false); return 'Planning updated' end
    h.live_actions[h.prep]=function() return preps(-1) end
    function h.reset_planning() return preps(0) end
    planning('Make selected slot available',function() ready(false); A.setstat('MPX_SALV23_VEHROB_STATUS'..(h.choice-1),0); redraw('vehrob_planning',547,false); return 'Slot updated' end)
    planning('Make all slots available',function() ready(false); for i=0,2 do A.setstat('MPX_SALV23_VEHROB_STATUS'..i,0) end; redraw('vehrob_planning',547,false); return 'Slots updated' end)
    planning('Redraw planning board',function() ready(false); redraw('vehrob_planning',547,true); return 'Board refreshed' end)
    local cat=require('auroraui_enhanced.heists.salvage_catalog')
    local function choices(a) local out={'Unchanged'};for _,v in ipairs(a)do out[#out+1]=v end;return out end
    local models=choices(cat.names);local versions=choices({'Version 1','Version 2','Version 3','Version 4','Version 5'});local robberies=choices(cat.robberies)
    local values={100000,200000,300000,400000,500000,600000,750000,1000000};local prices={'Unchanged'};for _,v in ipairs(values) do prices[#prices+1]='$'..v end
    for slot,keys in ipairs(cat.slots) do
        local prefix='slot'..slot..'_';h.add_field(prefix..'model','Slot '..slot..' vehicle',models,1,true);h.add_field(prefix..'variant','Slot '..slot..' variant',versions,1,true);h.add_field(prefix..'robbery','Slot '..slot..' robbery',robberies,1,true);h.add_field(prefix..'keep','Slot '..slot..' claimability',{'Unchanged','Unclaimable','Claimable'},1,true);h.add_field(prefix..'value','Slot '..slot..' value',prices,1,true)
        planning('Inspect Slot '..slot,function()
            ready(false);local get=assert(g_tunables and g_tunables.get_int,'Tunable reader unavailable');local raw=math.tointeger(get(keys.vehicle));local name=raw and raw>=1 and raw<=500 and cat.names[(raw-1)%100+1] or 'Unavailable';local variant=raw and raw>=1 and raw<=500 and (math.floor((raw-1)/100)+1) or '?'
            local result=string.format('Slot %d: %s | Variant %s | Robbery %s | Value %s | Claimability %s',slot,name or 'Unknown',tostring(variant),tostring(cat.robberies[(math.tointeger(get(keys.robbery)) or -2)+1] or 'Unknown'),tostring(get(keys.value)),tostring(get(keys.keep)))
            require('auroraui_enhanced.mission_trace').event('SALVAGE SLOT INSPECT',result);return result
        end)
        planning('Discard Slot '..slot..' draft',function()for _,key in ipairs({'model','variant','robbery','keep','value'})do h.field_values[prefix..key]=1 end;return 'Local draft cleared' end)
    end
    local missions={{'Cargo Ship' ,'fm_content_vehrob_cargo_ship',7187+1,7332+1249},{'Gangbanger','fm_content_vehrob_police',9013+1,9146+1305},{'Duggan','fm_content_vehrob_arena',7914+1,8034+1314},{'Podium','fm_content_vehrob_casino_prize',9193+1,9330+1258},{'McTony','fm_content_vehrob_submarine',6220+1,6358+1159}}
    for _,m in ipairs(missions) do action(m[1]..' Instant Finish',function() write_mission({{m[3],function(v) return v|(1<<11) end},{m[4],2}},m[2]); return 'Finish requested' end) end
    action('Inspect all robbery controllers',function() local out={}; for _,m in ipairs(missions) do out[#out+1]=m[1]..': '..tostring(A.threads(m[2])) end; return table.concat(out,' / ') end)
    action('Skip active cutscene',function() A.ready(true); assert(assert(A.binding('CUTSCENE','IS_CUTSCENE_PLAYING',CUTSCENE and CUTSCENE.IS_CUTSCENE_PLAYING))(),'No cutscene playing'); assert(A.binding('CUTSCENE','STOP_CUTSCENE_IMMEDIATELY',CUTSCENE and CUTSCENE.STOP_CUTSCENE_IMMEDIATELY))(); return 'Cutscene skip requested' end)

    h.locations={}; for _,v in ipairs({{'Salvage Delivery',1169,-2976,6.0,true,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    return h
end
