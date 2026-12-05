 
local A={}
local visual={}
local function read(fn,...) if type(fn)=='function' then local ok,v=pcall(fn,...); if ok then return v end end end
local function number(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local trace=require('auroraui_enhanced.mission_trace')
local function log(message) trace.detail('HEIST TRANSPORT',message) end
local function registry()
do
    local R, definitions, hashes, namespaces, functions = {}, {}, {}, {}, {}
    local scalar = {int='int',BOOL='bool',float='float',Hash='int',Blip='int',Cam='int',Entity='int',FireId='int',Interior='int',ItemSet='int',Object='int',Ped='int',Pickup='int',Player='int',ScrHandle='int',Vehicle='int', ['const char*']='string', Vector3='vec3'}
    local function hash64(h)
        if type(h)=='string' then
            assert(h:match('^0[xX]%x+$') and #h==18,'Expected a 64-bit hexadecimal native hash')
            h=tonumber(h)
        end
        assert(math.type(h)=='integer','Native hash must be a Lua integer or hexadecimal string')
        return h
    end
    local function transport(t,ret)
        if ret and t=='void' then return 'void' end
        return scalar[t]
    end
    local function convert(t,v)
        local k=scalar[t]
        if k=='int' then
            assert(type(v)=='number' and math.tointeger(v),'Expected integer for '..t)
            v=math.tointeger(v)
            if t=='Hash' and v>=0x80000000 and v<=0xffffffff then v=v-0x100000000 end
            assert(v>=-0x80000000 and v<=0x7fffffff,'32-bit integer out of range')
        elseif k=='bool' then assert(type(v)=='boolean','Expected Boolean')
        elseif k=='float' then assert(type(v)=='number' and v==v and math.abs(v)<=3.402823466e38,'Expected finite float'); v=v+0.0
        elseif k=='string' then assert(type(v)=='string' and not v:find('\0',1,true),'Expected string without NUL')
        elseif k=='vec3' then assert(type(v)=='userdata' or type(v)=='vector3','Expected X-Force vec3 object') end
        return v
    end
    local function make(d)
        return function(...)
            assert(not d.reason,d.key..': '..tostring(d.reason))
            assert(select('#',...)==#d.args,d.key..': expected '..#d.args..' arguments')
            assert(type(g_native)=='table' or type(g_native)=='userdata','g_native unavailable')
            local start=assert(g_native.start,'Missing g_native.start')
            local call=assert(g_native['call_'..d.result],'Missing g_native.call_'..d.result)
            local values,pushes={},{}
            for i,t in ipairs(d.args) do
                values[i]=convert(t,select(i,...))
                pushes[i]=assert(g_native['push_'..scalar[t]],'Missing g_native.push_'..scalar[t])
            end
            start()
            for i,push in ipairs(pushes) do push(values[i]) end
            return call(d.hash)
        end
    end
    function R.register(ns,name,hash,ret,args,unused)
        assert(type(ns)=='string' and type(name)=='string' and type(ret)=='string' and type(args)=='table','Invalid native definition')
        local key=ns..'.'..name
        hash=hash64(hash)
        local copy={}; for i,t in ipairs(args) do assert(type(t)=='string','Invalid argument type'); copy[i]=t end
        local d={key=key,namespace=ns,name=name,hash=hash,return_type=ret,args=copy,result=transport(ret,true)}
        if unused then d.reason='Marked unused in source database' end
        if not d.result then d.reason=d.reason or 'Unsupported return type: '..ret end
        for _,t in ipairs(copy) do if not transport(t,false) then d.reason=d.reason or 'Unsupported parameter: '..t end end
        definitions[key]=d; hashes[hash]=d; functions[key]=nil
        if not namespaces[ns] then
            namespaces[ns]=setmetatable({}, {__index=function(_,n)
                local k=ns..'.'..n
                local entry=definitions[k]
                if not entry then return nil end
                if not functions[k] then functions[k]=make(entry) end
                return functions[k]
            end})
        end
        return not d.reason,d.reason
    end
    function R.import(rows)
        for _,r in ipairs(rows) do R.register(table.unpack(r,1,6)) end
    end
    local function resolve(k) if type(k)=='string' and k:sub(1,2):lower()~='0x' then return definitions[k] end; return hashes[hash64(k)] end
    function R.describe(key)
        local d=resolve(key); if not d then return nil end
        local out={}; for k,v in pairs(d) do out[k]=v end; out.args={table.unpack(d.args)}; return out
    end
    function R.has(key) local d=resolve(key); return d~=nil and not d.reason end
    function R.call(key,...) local d=assert(resolve(key),'Unknown native: '..tostring(key)); return namespaces[d.namespace][d.name](...) end
    function R.search(query, supported_only)
        assert(type(query)=='string','Expected search string'); query=query:upper()
        local result={}; for key,d in pairs(definitions) do if key:upper():find(query,1,true) and (not supported_only or not d.reason) then result[#result+1]=key end end
        table.sort(result); return result
    end
    function R.counts()
        local total,supported=0,0; for _,d in pairs(definitions) do total=total+1; if not d.reason then supported=supported+1 end end
        return total,supported,total-supported
    end
    return setmetatable(R,{__index=function(_,k) return namespaces[k] end})
end
end
local Natives=registry()
Natives.import({
{"ENTITY","SET_ENTITY_COORDS_NO_OFFSET",0x239A3351AC1DA385,"void",{"Entity","float","float","float","BOOL","BOOL","BOOL"},false},
{"VEHICLE","GET_PED_IN_VEHICLE_SEAT",0xBB40DD2270B65366,"Ped",{"Vehicle","int","BOOL"},false},
{"HUD","GET_BLIP_COORDS",0x586AFE3FF72D996E,"Vector3",{"Blip"},false},
{"STREAMING","REQUEST_COLLISION_AT_COORD",0x07503F7948F491A7,"void",{"float","float","float"},false},
{"PED","SET_PED_COORDS_KEEP_VEHICLE",0x9AFEFF481A85AB2E,"void",{"Ped","float","float","float"},false},
{"PAD","SET_CONTROL_VALUE_NEXT_FRAME",0xE8A25867FBA3B05E,"BOOL",{"int","int","float"},false},
{"HUD","GET_FIRST_BLIP_INFO_ID",0x1BEDE233E6CD2A1F,"Blip",{"int"},false},
{"HUD","DOES_BLIP_EXIST",0xA6DB27D19ECBB7DA,"BOOL",{"Blip"},false},
{"PED","GET_VEHICLE_PED_IS_IN",0x9A9112A0FE9A4713,"Vehicle",{"Ped","BOOL"},false},
{"ENTITY","DOES_ENTITY_EXIST",0x7239B21A38F536BA,"BOOL",{"Entity"},false},
{"PLAYER","PLAYER_PED_ID",0xD80958FC74E988A6,"Ped",{},false},

{"NETWORK","NETWORK_IS_SESSION_STARTED",0x9DE624D2FC4B603F,"BOOL",{},false},
{"NETWORK","NETWORK_IS_IN_TRANSITION",0x68049AEFF83D8F0A,"BOOL",{},false},
{"NETWORK","NETWORK_IS_ACTIVITY_SESSION",0x05095437424397FA,"BOOL",{},false},
{"STREAMING","IS_PLAYER_SWITCH_IN_PROGRESS",0xD9D2CFFF49FAB35F,"BOOL",{},false},
{"NETWORK","NETWORK_GET_HOST_OF_SCRIPT",0x1D6A14F1F9A736FC,"Player",{"const char*","int","int"},false},
{"NETWORK","NETWORK_GET_HOST_OF_THIS_SCRIPT",0xC7B4D79B01FA7A5C,"Player",{},false},
{"SCRIPT","GET_THIS_SCRIPT_NAME",0x442E0A7EDE4A738A,"const char*",{},false},
{"SCRIPT","GET_NUMBER_OF_THREADS_RUNNING_THE_SCRIPT_WITH_THIS_HASH",0x2C83A9DA6BFFC4F9,"int",{"Hash"},false},
{"CUTSCENE","IS_CUTSCENE_PLAYING",0xD3C2E180A40F031E,"BOOL",{},false},
{"CUTSCENE","STOP_CUTSCENE_IMMEDIATELY",0xD220BDD222AC4A1E,"void",{},false},
})
function visual.heist_binding(ns,name,wrapper,prefer_wrapper)
    if prefer_wrapper and type(wrapper)=='function' then return wrapper end
    local key=ns..'.'..name
    if Natives.has(key) then return Natives[ns][name] end
    if type(wrapper)=='function' then return wrapper end
end

function visual.script_host(name,diagnostic)
    local function valid(v) return number(v) and v%1==0 and v>=0 and v<32 end
    local function report(message) if diagnostic then log('Host query | '..name..' | '..message) end end
    local function probe(fn,label,...)
        if type(fn)~='function' then report(label..'=unavailable'); return nil end
        local ok,v=pcall(fn,...)
        if not ok then report(label..'=error: '..tostring(v)); return nil end
        report(label..'='..tostring(v))
        return v
    end
    local wrapper=NETWORK and NETWORK.NETWORK_GET_HOST_OF_SCRIPT
    local native=visual.heist_binding('NETWORK','NETWORK_GET_HOST_OF_SCRIPT',nil)
    local candidates={}
    local function add(v) if valid(v) then candidates[v]=true end end
    local function resolve()
        local host,count=nil,0
        for id in pairs(candidates) do host=id; count=count+1 end
        return host,count
    end
    for i=-1,3 do
        local w=probe(wrapper,'network wrapper instance '..i,name,i,0)
        if not diagnostic and i==-1 and valid(w) then return w,'network wrapper' end
        local n=probe(native,'network registry instance '..i,name,i,0)
        add(w); add(n)
        if not diagnostic and i==-1 and valid(n) then return n,'network registry' end
    end
    local host,count=resolve()
    if count>1 then return nil,'Conflicting script host results' end
    if count==1 then return host,'network instance lookup' end
    local hash=read(g_util and g_util.joaat,name)
     
    local context=probe(visual.heist_binding('SCRIPT','GET_THIS_SCRIPT_NAME',SCRIPT and SCRIPT.GET_THIS_SCRIPT_NAME,true),'current script name')
    if type(context)=='string' and context:lower()==name:lower() and number(hash) and visual.script_thread_count(hash)==1 then
        local getter=PLAYER and PLAYER.GET_SCRIPT_HOST
        local checker=PLAYER and PLAYER.IS_PLAYER_SCRIPT_HOST
        local id=probe(getter,'player script host (current context)')
        local a=probe(SCRIPT and SCRIPT.GET_HOST_OF_THIS_SCRIPT,'current script host wrapper')
        local b=probe(visual.heist_binding('NETWORK','NETWORK_GET_HOST_OF_THIS_SCRIPT',nil),'current script host registry')
        if valid(id) then
            local confirmed=probe(checker,'player script host confirmation',id)
            if confirmed==true then add(id)
            elseif confirmed==false then return nil,'Current-context host wrappers disagree' end
        end
        add(a); add(b)
        host,count=resolve()
        if count>1 then return nil,'Conflicting current-script hosts' end
        if count==1 then return host,'verified current script context' end
    elseif diagnostic then
        report('Context-only PLAYER host wrappers cannot verify this named script')
    end
    log('Script host unavailable: '..name..'; no verified host returned')
    return nil,'No verified script host returned for '..name..' (named lookup unresolved; current context not verified)'
end
function visual.script_host_status(name,diagnostic)
    local function valid(v) return number(v) and v%1==0 and v>=0 and v<32 end
    local me=read(PLAYER and PLAYER.PLAYER_ID)
    local native_me
    if diagnostic or not valid(me) then native_me=read(visual.heist_binding('PLAYER','PLAYER_ID',nil)) end
    if diagnostic then log('Host query | '..name..' | local player wrapper='..tostring(me)..' registry='..tostring(native_me)) end
    if valid(me) and valid(native_me) and me~=native_me then return nil,nil,'Local player ID disagreement' end
    if not valid(me) then me=native_me end
    if not valid(me) then return nil,nil,'Local player ID unavailable' end
    local host,reason=visual.script_host(name,diagnostic)
    if host==nil then return nil,nil,reason end
    return host==me,host,reason
end
function visual.script_thread_count(hash)
    local wrapper=SCRIPT and SCRIPT.GET_NUMBER_OF_THREADS_RUNNING_THE_SCRIPT_WITH_THIS_HASH
    local native=visual.heist_binding('SCRIPT','GET_NUMBER_OF_THREADS_RUNNING_THE_SCRIPT_WITH_THIS_HASH',nil)
    local function query(f)
        local n=read(f,hash)
        if number(n) and n%1==0 and n>=0 then return n end
    end
    local w=query(wrapper)
    if w and w>0 then return w,'wrapper' end
    local n=query(native)
    if n and n>0 then
        if w==0 then trace.detail('SCRIPT QUERY DISAGREEMENT',string.format('hash=%s wrapper=0 registry=%d',tostring(hash),n)) end
        return n,'registry'
    end
     
    local h=math.tointeger(hash)
    if h then
        local alt=h>=0x80000000 and h<=0xffffffff and h-0x100000000 or h<0 and h>=-0x80000000 and h+0x100000000 or nil
        if alt then
            local v=read(wrapper,alt)
            if number(v) and v%1==0 and v>0 then
                trace.detail('SCRIPT HASH FALLBACK',string.format('hash=%s alternate=%s count=%d',tostring(hash),tostring(alt),v))
                return v,'alternate hash wrapper'
            end
        end
    end
    if w~=nil then return w,'wrapper='..w..' registry='..tostring(n) end
    if n~=nil then return n,'registry='..n end
    return nil,'thread query unavailable' 
end
function visual.script_running(hash)
    local n=visual.script_thread_count(hash)
    return n~=nil and n>0
end
do
    local selected_reader
    local function readers()
        return {{'SCRIPT.GET_GLOBAL_I',SCRIPT and SCRIPT.GET_GLOBAL_I},{'g_globals.get_int',g_globals and g_globals.get_int}}
    end
    function visual.global_read(index)
        index=assert(math.tointeger(index),'Invalid global index')
        local candidates=readers()
        if selected_reader==candidates[2][1] then candidates[1],candidates[2]=candidates[2],candidates[1] end
        local errors={}
        for _,candidate in ipairs(candidates) do
            local name,getter=candidate[1],candidate[2]
            if type(getter)=='function' then
                local ok,result=pcall(getter,index)
                local value=ok and type(result)=='number' and math.tointeger(result) or nil
                if value~=nil then
                    if selected_reader~=name then
                        log('Global integer reader: '..name..(#errors>0 and (' | fallback after '..table.concat(errors,'; ')) or ''))
                        selected_reader=name
                    end
                    return value
                end
                errors[#errors+1]=name..': '..(ok and ('invalid integer result ('..tostring(result)..')') or tostring(result))
            else
                errors[#errors+1]=name..': unavailable'
            end
        end
        error('Global integer read failed at '..index..' | '..table.concat(errors,'; '),2)
    end
end
function visual.global_write(index,value)
    assert(g_util.is_enhanced_version(),'Enhanced only')
    index=assert(math.tointeger(index),'Invalid global index')
    value=assert(math.tointeger(value),'Invalid global value')
    local setter=SCRIPT and type(SCRIPT.SET_GLOBAL_I)=='function' and SCRIPT.SET_GLOBAL_I or (g_globals and g_globals.set_int)
    assert(type(setter)=='function','Global write API unavailable')
    visual.global_read(index)
    local result=setter(index,value)
    local actual=visual.global_read(index)
    log('Global '..index..' requested: '..value..' readback: '..actual)
    assert(result~=false and actual==value, "Global write readback mismatch: "..index)
    return actual,result
end


A.hash=function(name) return g_util.joaat(name) end
A.active=function(name) return visual.script_running(A.hash(name)) end
A.threads=function(name) return visual.script_thread_count(A.hash(name)) end
A.host=visual.script_host_status
A.global_read=visual.global_read
A.global_write=visual.global_write
A.binding=visual.heist_binding
function A.ready(activity)
    assert(g_util.is_enhanced_version(),'Enhanced only')
    local started=A.binding('NETWORK','NETWORK_IS_SESSION_STARTED',NETWORK and (NETWORK.NETWORK_IS_SESSION_STARTED or NETWORK.IS_SESSION_STARTED),true)
    assert(started and started(),'Online session required')
    assert(not read(A.binding('NETWORK','NETWORK_IS_IN_TRANSITION',NETWORK and NETWORK.NETWORK_IS_IN_TRANSITION,true)),'Session transition in progress')
    assert(not read(A.binding('STREAMING','IS_PLAYER_SWITCH_IN_PROGRESS',STREAMING and STREAMING.IS_PLAYER_SWITCH_IN_PROGRESS,true)),'Character switch in progress')
    if activity~=nil then
        local current=read(A.binding('NETWORK','NETWORK_IS_ACTIVITY_SESSION',NETWORK and NETWORK.NETWORK_IS_ACTIVITY_SESSION,true))
        if type(current)=='boolean' then assert(current==activity,activity and 'Start the relevant mission first' or 'Freemode required') end
    end
end
local function resolve_stat(name)
    assert(type(name)=='string' and name~='', 'Invalid stat name')
    local resolved=name
    if name:sub(1,4)=='MPX_' then
        local slot=STATS.STAT_GET_INT(A.hash('MPPLY_LAST_MP_CHAR'))
        assert(slot==0 or slot==1,'Invalid character slot: '..tostring(slot))
        resolved='MP'..slot..'_'..name:sub(5)
    end
    return A.hash(resolved),resolved
end
function A.stat_hash(name)
    local hash=resolve_stat(name)
    return hash
end
function A.getstat(name) return STATS.STAT_GET_INT(A.stat_hash(name)) end
function A.setstat(name,value)
    local hash,resolved=resolve_stat(name)
    local context=string.format('%s -> %s | hash=%s | requested=%s',name,resolved,tostring(hash),tostring(value))
    trace.detail('STAT WRITE BEGIN',context)
    local result=STATS.STAT_SET_INT(hash,value,true)
    if result==false then
        trace.detail('STAT WRITE REJECTED',context..' | setter=false')
        error('Stat write rejected: '..name..' ('..resolved..')',2)
    end
    local actual=STATS.STAT_GET_INT(hash)
    if actual~=value then
        trace.detail('STAT READBACK MISMATCH',context..' | actual='..tostring(actual)..' | setter='..tostring(result))
        error('Stat readback mismatch: '..name..' (requested '..tostring(value)..', read '..tostring(actual)..')',2)
    end
    trace.detail('STAT WRITE VERIFIED',context..' | actual='..tostring(actual))
end
function A.local_read(hash,index) return assert(math.tointeger(SCRIPT.GET_LOCAL_I(hash,index)),'Mission local unavailable: '..index) end
function A.local_write(name,hash,index,value)
    assert(A.active(name),'Mission stopped: '..name)
    assert(SCRIPT.SET_LOCAL_I(hash,index,value)~=false,'Local write rejected: '..index)
end
function A.now() return assert(g_os and g_os.time_ms,'Clock unavailable')() end
function A.online() return read(A.binding('NETWORK','NETWORK_IS_SESSION_STARTED',NETWORK and (NETWORK.NETWORK_IS_SESSION_STARTED or NETWORK.IS_SESSION_STARTED),true))==true end
function A.transition() return A.active('maintransition') or read(A.binding('NETWORK','NETWORK_IS_IN_TRANSITION',NETWORK and NETWORK.NETWORK_IS_IN_TRANSITION,true))==true end
function A.island() return read(A.binding('STREAMING','IS_IPL_ACTIVE',STREAMING and STREAMING.IS_IPL_ACTIVE,true),'h4_islandx_sea_mines')==true end
function A.float_local(name,hash,index,value)
    assert(A.active(name),'Mission stopped'); local old=assert(SCRIPT.GET_LOCAL_F)(hash,index); assert(number(old),'Float local unavailable')
    assert(assert(SCRIPT.SET_LOCAL_F)(hash,index,value+0.0)~=false,'Float local write rejected')
    assert(math.abs(SCRIPT.GET_LOCAL_F(hash,index)-value)<0.01,'Float local readback mismatch')
end
function A.backups()
    local saved={}; local b={}
    function b.write(kind,index,value)
        local get,set
        if kind=='i' then get,set=A.global_read,A.global_write
        elseif kind=='f' then get,set=SCRIPT.GET_GLOBAL_F,SCRIPT.SET_GLOBAL_F
        elseif kind=='ti' then get,set=g_tunables.get_int,g_tunables.set_int
        elseif kind=='tf' then get,set=g_tunables.get_float,g_tunables.set_float end
        assert(type(get)=='function' and type(set)=='function','Read/write API unavailable')
        local key=kind..':'..index; local old=get(index); assert(number(old),'Original value unavailable')
        local entry=saved[key] or {old=old,get=get,set=set,index=index}; saved[key]=entry; entry.forced=value
        assert(set(index,value)~=false,'Write rejected'); assert(math.abs(get(index)-value)<0.0001,'Readback mismatch')
    end
    function b.has(kind,index) return saved[kind..':'..index]~=nil end
    function b.restore(kind,index)
        local key=kind..':'..index; local e=saved[key]; assert(e,'No saved original')
        local current=e.get(index); assert(number(current),'Current value unavailable')
        if math.abs(current-e.forced)<0.0001 then assert(e.set(index,e.old)~=false,'Restore rejected'); assert(math.abs(e.get(index)-e.old)<0.0001,'Restore readback mismatch') end
        saved[key]=nil
    end
    function b.restore_all()
        local errors={}; for k,e in pairs(saved) do local kind=k:match('^([^:]+):'); local ok,err=pcall(b.restore,kind,e.index); if not ok then errors[#errors+1]=tostring(err) end end
        assert(#errors==0,table.concat(errors,'; ')); return 'Temporary values restored'
    end
    return b
end
function visual.heist_coords(ped,x,y,z)
    local f=visual.heist_binding('ENTITY','SET_ENTITY_COORDS_NO_OFFSET',nil)
    if f then return f(ped,x,y,z,false,false,false) end
    return assert(ENTITY and ENTITY.SET_ENTITY_COORDS_NO_OFFSET,'Coordinate API unavailable')(ped,x,y,z)
end
function visual.heist_teleport(x,y,z,keep_vehicle,cayo)
    assert(number(x) and number(y) and number(z),'Destination coordinates unavailable')
    local function island_ready()
        if cayo then assert(read(visual.heist_binding('STREAMING','IS_IPL_ACTIVE',STREAMING and STREAMING.IS_IPL_ACTIVE,true),'h4_islandx_sea_mines')==true,'Cayo island is not loaded') end
    end
    local ped_id=assert(visual.heist_binding('PLAYER','PLAYER_PED_ID',PLAYER and PLAYER.PLAYER_PED_ID,true),'Player API unavailable')
    local exists=assert(visual.heist_binding('ENTITY','DOES_ENTITY_EXIST',ENTITY and ENTITY.DOES_ENTITY_EXIST,true),'Entity API unavailable')
    local vehicle=assert(visual.heist_binding('PED','GET_VEHICLE_PED_IS_IN',PED and PED.GET_VEHICLE_PED_IS_IN,true),'Vehicle API unavailable')
    local function current_ped()
        local p=ped_id(); assert(number(p) and p~=0 and exists(p)==true,'Player unavailable'); return p
    end
    island_ready()
    local ped=current_ped()
    local veh=vehicle(ped,false)
    assert(number(veh),'Vehicle state unavailable')
    local move_vehicle
    if veh~=0 then
        assert(keep_vehicle,'Exit your vehicle before teleporting to this destination')
        local seat=assert(visual.heist_binding('VEHICLE','GET_PED_IN_VEHICLE_SEAT',nil),'Vehicle seat API unavailable')
        assert(exists(veh)==true and seat(veh,-1,false)==ped,'You must be driving the vehicle')
        move_vehicle=assert(visual.heist_binding('PED','SET_PED_COORDS_KEEP_VEHICLE',PED and PED.SET_PED_COORDS_KEEP_VEHICLE),'Vehicle teleport API unavailable')
    end
    local request=assert(visual.heist_binding('STREAMING','REQUEST_COLLISION_AT_COORD',STREAMING and STREAMING.REQUEST_COLLISION_AT_COORD),'Collision API unavailable')
    request(x,y,z)
    g_util.yield(300)
    island_ready()
    assert(current_ped()==ped and vehicle(ped,false)==veh,'Player or vehicle changed during teleport')
    if move_vehicle then
        assert(Natives.VEHICLE.GET_PED_IN_VEHICLE_SEAT(veh,-1,false)==ped,'Driver changed during teleport')
        move_vehicle(ped,x,y,z)
    else visual.heist_coords(ped,x,y,z) end
end
function visual.heist_teleport_blip(sprite,keep_vehicle)
    local first=assert(visual.heist_binding('HUD','GET_FIRST_BLIP_INFO_ID',UI and UI.GET_FIRST_BLIP_INFO_ID),'Blip API unavailable')
    local exists=assert(visual.heist_binding('HUD','DOES_BLIP_EXIST',UI and UI.DOES_BLIP_EXIST),'Blip API unavailable')
    local coords=assert(visual.heist_binding('HUD','GET_BLIP_COORDS',nil),'Blip coordinates unavailable')
    local b=first(sprite)
    assert(number(b) and b~=0 and exists(b)==true,'Destination blip not found')
    local c=coords(b)
    assert(c and number(c.x) and number(c.y) and number(c.z) and c.z~=0,'Destination blip has no usable height')
    visual.heist_teleport(c.x,c.y,c.z,keep_vehicle,false)
end

A.teleport=visual.heist_teleport
A.teleport_blip=visual.heist_teleport_blip
return A
