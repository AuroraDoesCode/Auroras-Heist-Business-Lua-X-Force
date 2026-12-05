 
local M={}
local A=require('auroraui_enhanced.native_compat')
local call,read=A.call,A.read
local function num(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
function M.current()
 local p=call('PLAYER','PLAYER_PED_ID'); assert(num(p) and p~=0 and call('ENTITY','DOES_ENTITY_EXIST',p)==true and call('ENTITY','IS_ENTITY_DEAD',p,false)==false,'Player unavailable')
 local v=call('PED','GET_VEHICLE_PED_IS_IN',p,false)
 assert(num(v) and v~=0 and call('ENTITY','DOES_ENTITY_EXIST',v)==true,'Enter a vehicle')
 assert(read('VEHICLE','GET_PED_IN_VEHICLE_SEAT',v,-1,false)==p,'Enter driver seat')
 return v
end
local function writable(v)
 assert(M.current()==v,'Vehicle changed')
 assert(read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true,'Session changing')
 local net=read('NETWORK','NETWORK_GET_ENTITY_IS_NETWORKED',v)
 if net~=false and (net==true or read('NETWORK','IS_SESSION_STARTED')==true or read('NETWORK','NETWORK_IS_SESSION_STARTED')==true) then
  assert(read('NETWORK','HAS_CONTROL_OF_ENTITY',v)==true,'Vehicle control unavailable')
 end
end
function M.apply(v,name,...)
 local allowed={SET_VEHICLE_DIRT_LEVEL=true,SET_VEHICLE_LIGHTS=true,SET_VEHICLE_DOOR_OPEN=true,SET_VEHICLE_DOOR_SHUT=true,ROLL_DOWN_WINDOW=true,ROLL_UP_WINDOW=true,FIX_VEHICLE_WINDOW=true,SET_VEHICLE_ENGINE_HEALTH=true,SET_VEHICLE_BODY_HEALTH=true,SET_VEHICLE_PETROL_TANK_HEALTH=true,SET_VEHICLE_DEFORMATION_FIXED=true,SET_VEHICLE_ON_GROUND_PROPERLY=true,SET_VEHICLE_TYRES_CAN_BURST=true,SET_VEHICLE_FIXED=true,SET_VEHICLE_ENGINE_ON=true,SET_VEHICLE_LIVERY=true,SET_VEHICLE_EXTRA=true,SET_VEHICLE_TYRE_SMOKE_COLOR=true,SET_VEHICLE_COLOURS=true,SET_VEHICLE_MOD_COLOR_1=true,SET_VEHICLE_MOD_COLOR_2=true,SET_VEHICLE_CUSTOM_PRIMARY_COLOUR=true,SET_VEHICLE_CUSTOM_SECONDARY_COLOUR=true,SET_VEHICLE_WINDOW_TINT=true,SET_VEHICLE_WHEEL_TYPE=true,SET_VEHICLE_EXTRA_COLOURS=true,SET_VEHICLE_NEON_LIGHTS_COLOR=true,SET_VEHICLE_NEON_LIGHT_ENABLED=true,SET_VEHICLE_XENON_LIGHT_COLOR_INDEX=true,CLEAR_VEHICLE_CUSTOM_PRIMARY_COLOUR=true,CLEAR_VEHICLE_CUSTOM_SECONDARY_COLOUR=true}
 assert(allowed[name],'Unsupported vehicle option'); writable(v); if name=='SET_VEHICLE_WHEEL_TYPE' then call('VEHICLE','SET_VEHICLE_MOD_KIT',v,0) end; assert(call('VEHICLE',name,v,...)~=false,'Vehicle action rejected')
end
function M.read_plate()
 local v=M.current();local text=call('VEHICLE','GET_VEHICLE_NUMBER_PLATE_TEXT',v);local style=call('VEHICLE','GET_VEHICLE_NUMBER_PLATE_TEXT_INDEX',v)
 assert(type(text)=='string' and #text<=8 and math.tointeger(style) and style>=0 and style<=255,'Plate unavailable');return {v=v,model=call('ENTITY','GET_ENTITY_MODEL',v),text=text,style=style}
end
function M.write_plate(snapshot,text,style)
 assert(snapshot and type(text)=='string' and #text>=1 and #text<=8 and text:match('^[A-Z0-9 ]+$'),'Use 1-8 letters, digits or spaces');assert(math.tointeger(style) and style>=0 and style<=5,'Select a standard plate style')
 writable(snapshot.v);assert(call('ENTITY','GET_ENTITY_MODEL',snapshot.v)==snapshot.model,'Vehicle changed');local before=M.read_plate();assert(before.v==snapshot.v and before.model==snapshot.model,'Vehicle changed')
 local ok,e=pcall(function()call('VEHICLE','SET_VEHICLE_NUMBER_PLATE_TEXT',snapshot.v,text);call('VEHICLE','SET_VEHICLE_NUMBER_PLATE_TEXT_INDEX',snapshot.v,style)end)
 if not ok then pcall(call,'VEHICLE','SET_VEHICLE_NUMBER_PLATE_TEXT',snapshot.v,before.text);pcall(call,'VEHICLE','SET_VEHICLE_NUMBER_PLATE_TEXT_INDEX',snapshot.v,before.style);error(e)end
end
function M.init_mod_kit(v) writable(v); assert(call('VEHICLE','SET_VEHICLE_MOD_KIT',v,0)~=false,'Mod kit rejected') end
function M.mod_count(v,slot) writable(v); call('VEHICLE','SET_VEHICLE_MOD_KIT',v,0); local n=call('VEHICLE','GET_NUM_VEHICLE_MODS',v,slot); assert(math.tointeger(n) and n>=0 and n<=512,'Invalid mod count'); return n end
function M.mod(v,slot,index)
 writable(v); call('VEHICLE','SET_VEHICLE_MOD_KIT',v,0); local n=M.mod_count(v,slot)
 assert(math.tointeger(index) and index>=-1 and index<n,'Mod unavailable'); local variation=false; if slot==23 or slot==24 then local a=read('VEHICLE','GET_VEHICLE_MOD_VARIATION',v,slot); variation=a==true or a==1 end; call('VEHICLE','SET_VEHICLE_MOD',v,slot,index,variation)
end
function M.toggle(v,slot,on) writable(v); assert(slot==18 or slot==20 or slot==22,'Unsupported toggle'); call('VEHICLE','SET_VEHICLE_MOD_KIT',v,0); call('VEHICLE','TOGGLE_VEHICLE_MOD',v,slot,on) end
function M.get(v,name,...) return read('VEHICLE',name,v,...) end
function M.new(note)
 local s={status='Ready',enter=true,distance=10,recent={}}
 local function status(msg,tone) s.status=msg; note(msg,tone) end
 function s.run(fn) local ok,e=pcall(fn); if not ok then status(tostring(e),'error') end; return ok end
 function s.cancel(silent) local p=s.pending; s.pending=nil; if p then pcall(call,'STREAMING','SET_MODEL_AS_NO_LONGER_NEEDED',p.hash) end; if not silent then status('Spawn cancelled') end end
 function s.request(item)
  s.run(function()
   assert(not s.pending,'Another model is loading'); if s.can_spawn then assert(s.can_spawn()) end; if s.enter and s.can_enter then assert(s.can_enter()) end; assert(item and item[4]~=21,'Trains require a separate spawner')
   local h=item[5]; assert(call('STREAMING','IS_MODEL_IN_CDIMAGE',h)==true and call('STREAMING','IS_MODEL_VALID',h)==true and call('STREAMING','IS_MODEL_A_VEHICLE',h)==true,'Vehicle model unavailable')
   assert(read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true,'Session changing')
   local p=call('PLAYER','PLAYER_PED_ID'); assert(num(p) and p~=0 and call('ENTITY','DOES_ENTITY_EXIST',p)==true and call('ENTITY','IS_ENTITY_DEAD',p,false)==false,'Player unavailable')
   local now=call('g_os','time_ms'); s.pending={item=item,hash=h,ped=p,enter=s.enter,distance=s.distance,deadline=now+10000,next=now,session=read('NETWORK','IS_SESSION_STARTED')}; status('Loading '..item[2])
  end)
 end
 function s.tick(now)
  local p=s.pending; if not p then return end
  local ok,result=pcall(function()
   assert(call('PLAYER','PLAYER_PED_ID')==p.ped and call('ENTITY','DOES_ENTITY_EXIST',p.ped)==true and call('ENTITY','IS_ENTITY_DEAD',p.ped,false)==false,'Player changed')
   assert(read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true and read('NETWORK','IS_SESSION_STARTED')==p.session,'Session changed')
   assert(now<p.deadline,'Model loading timed out')
   if call('STREAMING','HAS_MODEL_LOADED',p.hash)~=true then if now>=p.next then p.requested=true; call('STREAMING','REQUEST_MODEL',p.hash); p.next=now+250 end; return false end
   if p.enter and s.can_enter then assert(s.can_enter()) end
   local class=p.item[4]; local distance=p.distance; if class==14 or class==15 or class==16 or class==20 then distance=math.max(distance,20) end
   local c=call('ENTITY','GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS',p.ped,0.0,distance,0.0); assert(c and num(c.x) and num(c.y) and num(c.z),'Spawn position unavailable')
   local heading=call('ENTITY','GET_ENTITY_HEADING',p.ped); assert(num(heading),'Heading unavailable')
   local v=call('VEHICLE','CREATE_VEHICLE',p.hash,c.x,c.y,c.z+0.5,heading,false,false,false)
   assert(num(v) and v~=0 and call('ENTITY','DOES_ENTITY_EXIST',v)==true,'Vehicle creation failed')
   if class~=14 and class~=15 and class~=16 then pcall(call,'VEHICLE','SET_VEHICLE_ON_GROUND_PROPERLY',v,5.0) end
   local entered=false; if p.enter then local ok,e=pcall(call,'PED','SET_PED_INTO_VEHICLE',p.ped,v,-1); entered=ok and e~=false and read('PED','GET_VEHICLE_PED_IS_IN',p.ped,false)==v end
   s.last=v; for i=#s.recent,1,-1 do if s.recent[i][1]==p.item[1] then table.remove(s.recent,i) end end; table.insert(s.recent,1,p.item); if #s.recent>12 then table.remove(s.recent) end; status('Spawned '..p.item[2]..(p.enter and not entered and ' (entry unconfirmed)' or ''),p.enter and not entered and 'warning' or 'success'); return true
  end)
  if not ok or result==true then s.cancel(true); if not ok then status(tostring(result),'error') end end
 end
 function s.shutdown() s.cancel(true) end
 return s
end
return M
