 
local N=require('auroraui_enhanced.expansion.native')
local M={}
local function valid(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
function M.new(note)
 local s={enabled={},lease={},radio='OFF',next=0,score=0,best=0,launch=nil,launch_result=nil,status='Ready',telemetry={},live=false,telemetry_at=0,telemetry_status='No snapshot'}
 local function notify(msg,tone) s.status=msg; note(msg,tone) end
 function s.run(f) local ok,e=pcall(f); if not ok then notify(tostring(e),'warning') end; return ok end
 local function identity(o) return N.read('ENTITY.DOES_ENTITY_EXIST',o.v)==true and N.read('ENTITY.GET_ENTITY_MODEL',o.v)==o.model end
 local function restore(k)
  local o=s.lease[k]; if not o then return end
  if not identity(o) then s.lease[k]=nil; return end
  if k=='lock' then
   if N.call('VEHICLE.GET_VEHICLE_DOOR_LOCK_STATUS',o.v)==o.last then N.call('VEHICLE.SET_VEHICLE_DOORS_LOCKED',o.v,o.original) end
  elseif k=='radio' then
   local v=N.read('PED.GET_VEHICLE_PED_IS_IN',N.ped(),false)
   if v==o.v and N.read('AUDIO.GET_PLAYER_RADIO_STATION_NAME')==o.last then N.call('AUDIO.SET_VEH_RADIO_STATION',o.v,o.original) end
  end
  s.lease[k]=nil
 end
 function s.set(k,v)
  assert(k=='lock' or k=='radio','Unknown driving preference'); if v then s.enabled[k]=true else s.enabled[k]=false; restore(k) end
 end
 function s.stop()
  local errs={}; for _,k in ipairs({'lock','radio'}) do s.enabled[k]=false; local ok,e=pcall(restore,k); if not ok then errs[#errs+1]=tostring(e) end end
  s.launch=nil;s.drift=false; assert(#errs==0,table.concat(errs,'; '))
 end
 function s.sample()
  local v=N.driver(); local t={vehicle=v,model=N.read('ENTITY.GET_ENTITY_MODEL',v),class=N.read('VEHICLE.GET_VEHICLE_CLASS',v),speed=N.read('ENTITY.GET_ENTITY_SPEED',v),engine=N.read('VEHICLE.GET_VEHICLE_ENGINE_HEALTH',v),body=N.read('VEHICLE.GET_VEHICLE_BODY_HEALTH',v),tank=N.read('VEHICLE.GET_VEHICLE_PETROL_TANK_HEALTH',v),dirt=N.read('VEHICLE.GET_VEHICLE_DIRT_LEVEL',v),rotation=N.read('ENTITY.GET_ENTITY_ROTATION',v,2)}
  local vel=N.read('ENTITY.GET_ENTITY_VELOCITY',v)
  t.heading=N.read('ENTITY.GET_ENTITY_HEADING',v)
  t.altitude=N.read('ENTITY.GET_ENTITY_HEIGHT_ABOVE_GROUND',v)
  t.vertical=vel and vel.z or nil
  t.airborne=N.read('ENTITY.IS_ENTITY_IN_AIR',v)
  t.running=N.read('VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING',v)
  t.passengers=N.read('VEHICLE.GET_VEHICLE_NUMBER_OF_PASSENGERS',v,false,false)
  t.seats=N.read('VEHICLE.GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS',v)
  t.plate=N.read('VEHICLE.GET_VEHICLE_NUMBER_PLATE_TEXT',v)
  s.telemetry=t;s.telemetry_status='Current vehicle';return t
 end
 function s.refresh(now,visible)
  if not s.live or not visible or now<s.telemetry_at then return end
  s.telemetry_at=now+500
  local ok=pcall(s.sample)
  if not ok then s.telemetry={};s.telemetry_status='Driver seat required' end
 end
 function s.arm_launch(now) local v=N.driver(); local speed=N.call('ENTITY.GET_ENTITY_SPEED',v); assert(speed<1,'Stop the vehicle first'); s.launch={v=v,model=N.call('ENTITY.GET_ENTITY_MODEL',v),armed=now};s.launch_result=nil;notify('0-100 km/h timer armed') end
 function s.tick(now,menu)
  if now<s.next then return end; local dt=math.min(.25,math.max(0,(now-(s.last_tick or now))/1000));s.last_tick=now;s.next=now+100
  if not (s.enabled.lock or s.enabled.radio or s.drift or s.launch) then return end
  local ok,v=pcall(N.driver)
  if not ok then for _,k in ipairs({'lock','radio'}) do if s.lease[k] then pcall(restore,k) end end;s.launch=nil;return end
  local model=N.call('ENTITY.GET_ENTITY_MODEL',v)
  for _,k in ipairs({'lock','radio'}) do if s.enabled[k] then
   local o=s.lease[k]; if o and (o.v~=v or o.model~=model) then restore(k);o=nil end
   if not o then
    local original=k=='lock' and N.call('VEHICLE.GET_VEHICLE_DOOR_LOCK_STATUS',v) or N.call('AUDIO.GET_PLAYER_RADIO_STATION_NAME')
    assert((k=='lock' and math.tointeger(original)) or (k=='radio' and type(original)=='string' and #original>0),'Original preference unavailable')
    local desired=k=='lock' and 2 or s.radio
    o={v=v,model=model,original=original,last=desired};s.lease[k]=o
    if k=='lock' then N.call('VEHICLE.SET_VEHICLE_DOORS_LOCKED',v,desired) else N.call('AUDIO.SET_VEH_RADIO_STATION',v,desired) end
   elseif k=='radio' and o.last~=s.radio then
    N.call('AUDIO.SET_VEH_RADIO_STATION',v,s.radio);o.last=s.radio
   end
  end end
  if s.drift or s.launch then
   local speed=N.call('ENTITY.GET_ENTITY_SPEED',v); assert(valid(speed) and speed>=0,'Speed unavailable')
   if s.drift and not menu then
    local velocity=N.call('ENTITY.GET_ENTITY_SPEED_VECTOR',v,true);local x,y=velocity.x,velocity.y
    if valid(x) and valid(y) then local angle=math.deg(math.atan(math.abs(x),math.abs(y)));s.angle=angle;s.drift_speed=speed*3.6
     if speed>=5 and angle>=12 and angle<=75 and N.read('VEHICLE.IS_VEHICLE_ON_ALL_WHEELS',v)==true then s.score=s.score+dt*speed*angle/10;s.best=math.max(s.best,s.score) end
    end
   end
   local a=s.launch
   if a then
    if a.v~=v or a.model~=model or now-a.armed>60000 then s.launch=nil;s.launch_result='Cancelled'
    else if not a.started and speed>=1 then a.started=now end; if a.started and speed>=100/3.6 then s.launch_result=string.format('%.2f s', (now-a.started)/1000);s.launch=nil;notify('0-100 km/h: '..s.launch_result,'success') end end
   end
  end
 end
 return s
end
return M
