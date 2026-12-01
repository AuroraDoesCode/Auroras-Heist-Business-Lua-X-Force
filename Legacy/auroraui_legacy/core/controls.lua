-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
-- Native menu sliders are deliberately not used. All sliders belong to the custom UI.
function slider(label,value,min,max,step,set,format)
    return {label=label,value=format and format(value) or tostring(value),slider={min=min,max=max,value=value,step=step,set=set,format=format}}
end
-- Independent Player / Vehicle feature navigation and actions.
feature={stack={},scroll=1,unit=1,gauge=false,distance=10,enter=true,recent={},spawn_status='Ready',gauge_position=1,gauge_opacity=180,gauge_scale=60,outfits={},slot=1}
function info(label,value) return {label=label,value=value==nil and '--' or tostring(value),kind='info'} end
function safe_action(label,fn)
    return {label=label,action=function() local ok,e=pcall(fn); if not ok then state.ui.trace.event('CALLBACK ERROR',label..': '..tostring(e));log(label..': '..tostring(e)); notice(label..' failed; see log','error') end end}
end
function child(label,builder)
    return {label=label,kind='submenu',action=function() feature.stack[#feature.stack+1]={label=label,build=builder,previous=state.selection,scroll=feature.scroll}; state.selection=1; feature.scroll=1 end}
end
function feature_back()
    local last=table.remove(feature.stack); if not last then return false end
    state.selection=last.previous; feature.scroll=last.scroll; return true
end
function control(label,value,lo,hi,set,format)
    local function guarded(v) local ok,e=pcall(set,v); if not ok then log(label..': '..tostring(e)); notice(label..' failed; see log','error') end end
    return slider(label,clamp(value,lo,hi),lo,hi,1,guarded,format)
end
function toggle(label,value,set) return safe_action(label,function() set(not value) end),value end
function toggle_row(label,value,set) local r=safe_action(label,function() set(not value) end); r.kind='toggle'; r.value=value and 'On' or 'Off'; r.change=function() r.action() end; return r end
function ped()
    local p=PLAYER.PLAYER_PED_ID()
    assert(type(p)=='number' and p~=0 and yes(ENTITY.DOES_ENTITY_EXIST(p)), 'Player unavailable')
    -- Legacy's IS_ENTITY_DEAD binding has an unverified signature.
    -- Use the same health reader as the existing Player information page.
    local health=PED.GET_PED_HEALTH(p)
    assert(type(health)=='number' and health>0, 'Player dead or health unavailable')
    return p
end
function native(hash,result,...)
    assert(type(g_native.start)=='function' and type(g_native[result])=='function','Native invoker unavailable')
    local values={}
    for i=1,select('#',...) do
        local v=select(i,...)
        if type(v)~='boolean' then
            v=assert(math.tointeger(v),'Unsupported native argument')
            if v>=0x80000000 and v<=0xffffffff then v=v-0x100000000 end
            assert(v>=-0x80000000 and v<=0x7fffffff,'Native integer out of range')
        end
        values[i]=v
    end
    g_native.start(); for _,v in ipairs(values) do if type(v)=='boolean' then g_native.push_bool(v) else g_native.push_int(v) end end; return g_native[result](hash)
end
function current_vehicle(write)
    local v=PED.GET_VEHICLE_PED_IS_IN(ped(),false); assert(type(v)=='number' and v~=0 and yes(ENTITY.DOES_ENTITY_EXIST(v)),'Enter a vehicle first')
    if write then assert(VEHICLE.GET_PED_IN_VEHICLE_SEAT(v,-1,false)==ped(),'Enter driver seat'); if yes(read(NETWORK.IS_SESSION_STARTED)) then assert(yes(read(NETWORK.HAS_CONTROL_OF_ENTITY,v)),'No network control of current vehicle') end end
    return v
end
function vehicle_read(fn) local ok,v=pcall(current_vehicle,false); if ok then return read(fn,v) end end
-- Named options use the existing custom slider state and write callbacks,
-- but draw as wide Enhanced-style selectors rather than numeric tracks.
function feature.named(label,value,lo,hi,set,format)
    local row=control(label,value,lo,hi,set,format); row.named=true; return row
end
end
