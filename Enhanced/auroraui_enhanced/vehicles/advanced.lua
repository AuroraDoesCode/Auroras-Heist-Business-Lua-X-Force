local A=require('auroraui_enhanced.native_compat'); local R=require('auroraui_enhanced.vehicles.runtime'); local IO=require('auroraui_enhanced.profile_io'); local call,read=A.call,A.read
local M={}
local function valid(n,lo,hi) return math.tointeger(n) and n>=lo and n<=hi end
function M.report(v)
 assert(R.current()==v,'Vehicle changed'); return {model=call('ENTITY','GET_ENTITY_MODEL',v),speed=read('ENTITY','GET_ENTITY_SPEED',v),engine=R.get(v,'GET_VEHICLE_ENGINE_HEALTH'),body=R.get(v,'GET_VEHICLE_BODY_HEALTH'),max=R.get(v,'GET_VEHICLE_ESTIMATED_MAX_SPEED')}
end
function M.personal()
 assert(read('NETWORK','IS_SESSION_STARTED')==true and read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true,'Stable online session required')
 assert(g_util and type(g_util.is_enhanced_version)=='function' and g_util.is_enhanced_version(),'Enhanced only')
 local getter=SCRIPT and SCRIPT.GET_GLOBAL_I or g_globals and g_globals.get_int; assert(type(getter)=='function','Global reader unavailable')
 local v=getter(1572199); assert(math.tointeger(v) and v>0 and call('ENTITY','DOES_ENTITY_EXIST',v)==true and call('ENTITY','IS_ENTITY_A_VEHICLE',v)==true,'No active personal vehicle')
 assert(read('NETWORK','HAS_CONTROL_OF_ENTITY',v)==true,'Vehicle control unavailable')
 local p=call('PLAYER','PLAYER_PED_ID'); assert(call('PED','GET_VEHICLE_PED_IS_IN',p,false)==0,'Exit vehicle first')
 assert(call('VEHICLE','IS_VEHICLE_SEAT_FREE',v,-1,false)==true,'Driver seat occupied')
 local c=call('ENTITY','GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS',p,0.0,5.0,0.0); assert(c and type(c.x)=='number' and type(c.y)=='number' and type(c.z)=='number','Position unavailable')
 call('ENTITY','SET_ENTITY_COORDS_NO_OFFSET',v,c.x,c.y,c.z,false,false,false); call('VEHICLE','SET_VEHICLE_ON_GROUND_PROPERLY',v,5.0)
end
local gauge_vehicle,gauge_max
function M.speed()
 local ok,v=pcall(R.current); if not ok then gauge_vehicle=nil; gauge_max=nil; return end
 local n=read('ENTITY','GET_ENTITY_SPEED',v); if type(n)~='number' or n~=n or n<0 or n>=1000 then return end
 if gauge_vehicle~=v or not gauge_max then local m=R.get(v,'GET_VEHICLE_ESTIMATED_MAX_SPEED'); gauge_max=type(m)=='number' and m>0 and m<1000 and m or 60; gauge_vehicle=v end
 return n,gauge_max,R.get(v,'GET_IS_VEHICLE_ENGINE_RUNNING')
end
function M.upgrade(v) for _,i in ipairs({11,12,13,15,16}) do local n=R.mod_count(v,i); if n>0 then R.mod(v,i,n-1) end end; R.toggle(v,18,true) end
function M.new(root)
 local s={}
 local function model(v) assert(R.current()==v,'Vehicle changed'); return call('ENTITY','GET_ENTITY_MODEL',v)&0xffffffff end
 local function path(slot,m) return root..'/vehicle_live/tuning_'..m..'_'..slot..'.txt' end
 function s.save(v,slot)
  local m=model(v); local d={}; local function add(k,x,lo,hi) if valid(x,lo,hi) then d[k]=x end end
  add('wheel',R.get(v,'GET_VEHICLE_WHEEL_TYPE'),0,12); add('tint',R.get(v,'GET_VEHICLE_WINDOW_TINT'),0,6); add('xenon',R.get(v,'GET_VEHICLE_XENON_LIGHT_COLOR_INDEX'),-1,12)
  for i=0,49 do if i<17 or i>22 then local n=R.mod_count(v,i); if n>0 and ((i~=23 and i~=24) or d.wheel) then add('mod'..i,R.get(v,'GET_VEHICLE_MOD',i),-1,n-1) end end end
  for _,i in ipairs({18,20,22}) do local t=R.get(v,'IS_TOGGLE_MOD_ON',i); if type(t)=='boolean' then d['toggle'..i]=t and 1 or 0 end end
  for i=0,3 do local t=R.get(v,'IS_VEHICLE_NEON_LIGHT_ENABLED',i); if type(t)=='boolean' then d['neon'..i]=t and 1 or 0 end end
  local n=R.get(v,'GET_VEHICLE_LIVERY_COUNT'); if valid(n,1,512) then add('livery',R.get(v,'GET_VEHICLE_LIVERY'),-1,n-1) end
  assert(next(d),'No readable tuning values'); IO.write(path(slot,m),IO.encode('AURORA_TUNING_2 '..m,d))
 end
 function s.load(v,slot)
  local m=model(v); local d=IO.decode(IO.read(path(slot,m)),'AURORA_TUNING_2 '..m); assert(next(d),'Empty tuning preset')
  for k,x in pairs(d) do local i=tonumber(k:match('^mod(%d+)$')); if i then assert(valid(i,0,49) and (i<17 or i>22) and valid(x,-1,511),'Invalid mod record')
   elseif k=='wheel' then assert(valid(x,0,12),'Invalid wheel') elseif k=='tint' then assert(valid(x,0,6),'Invalid tint') elseif k=='xenon' then assert(valid(x,-1,12),'Invalid xenon') elseif k=='livery' then assert(valid(x,-1,511),'Invalid livery') elseif k=='toggle18' or k=='toggle20' or k=='toggle22' or k:match('^neon[0-3]$') then assert(valid(x,0,1),'Invalid toggle') else error('Unknown tuning record') end end
  if d.wheel then R.apply(v,'SET_VEHICLE_WHEEL_TYPE',d.wheel) end
  local skipped=0; for i=0,49 do local x=d['mod'..i]; if x then local n=R.mod_count(v,i); if n>0 and x<n then R.mod(v,i,x) else skipped=skipped+1 end end end
  if d.tint then R.apply(v,'SET_VEHICLE_WINDOW_TINT',d.tint) end
  if d.livery then local n=R.get(v,'GET_VEHICLE_LIVERY_COUNT'); if valid(n,1,512) and d.livery<n then R.apply(v,'SET_VEHICLE_LIVERY',d.livery) else skipped=skipped+1 end end
  for _,i in ipairs({18,20,22}) do local x=d['toggle'..i]; if x then R.toggle(v,i,x==1) end end
  if d.xenon then R.apply(v,'SET_VEHICLE_XENON_LIGHT_COLOR_INDEX',d.xenon) end
  for i=0,3 do if d['neon'..i] then R.apply(v,'SET_VEHICLE_NEON_LIGHT_ENABLED',i,d['neon'..i]==1) end end
  return skipped
 end
 return s
end
return M
