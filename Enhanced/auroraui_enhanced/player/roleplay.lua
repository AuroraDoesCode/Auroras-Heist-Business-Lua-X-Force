 
 
local N=require('auroraui_enhanced.expansion.native')
local Reg=require('auroraui_enhanced.native_registry')
local M={}
local dict='anim@scripted@freemode@ig19_mobile_phone@male@'
local function call(k,...) assert(Reg.has(k),'Native unavailable: '..k); return Reg.call(k,...) end
function M.new(r,note)
 local s={status='Ready',roof=nil,phone=nil}
 local function identity()
  assert(N.offline(),'Story mode required for this activity')
  assert(not r.character.pending and not r.character.preview,'Finish character changes first')
  local p=N.ped();return p,N.call('ENTITY.GET_ENTITY_MODEL',p)
 end
 local function same(a)
  return N.read('ENTITY.DOES_ENTITY_EXIST',a.p)==true and N.read('ENTITY.GET_ENTITY_MODEL',a.p)==a.model
 end
 function s.set_roof(on)
  if not on then s.roof=nil;return end
  local p,m=identity();s.roof={p=p,model=m}
 end
 function s.stop_phone()
  local a=s.phone;s.phone=nil;if not a then return end
  local ok,e=pcall(function()
   if a.playing and same(a) and call('TASK.IS_PLAYING_PHONE_GESTURE_ANIM',a.p) then call('TASK.TASK_STOP_PHONE_GESTURE_ANIMATION',a.p,0.25) end
  end)
  local released,err=pcall(call,'STREAMING.REMOVE_ANIM_DICT',dict)
  assert(ok and released,tostring(e or err))
  s.status='Phone activity stopped'
 end
 function s.start_phone()
  assert(not s.phone,'Phone activity already active')
  local p,m=identity();assert(N.call('PED.GET_VEHICLE_PED_IS_IN',p,false)==0,'Exit vehicle first')
  assert(not r.active and not r.pending and not r.stopping,'Stop existing activities first')
  assert(call('STREAMING.DOES_ANIM_DICT_EXIST',dict),'Phone animation unavailable')
  assert(not call('TASK.IS_PLAYING_PHONE_GESTURE_ANIM',p),'Another phone activity is active')
  s.phone={p=p,model=m,deadline=g_os.time_ms()+8000,next=0};s.status='Loading phone gesture'
 end
 function s.ragdoll()
  local p=identity();assert(N.call('PED.GET_VEHICLE_PED_IS_IN',p,false)==0,'Exit vehicle first')
  assert(not s.phone and not r.active and not r.pending and not r.stopping,'Stop existing activities first')
  assert(call('PED.CAN_PED_RAGDOLL',p)==true,'Ragdoll unavailable')
  assert(call('PED.SET_PED_TO_RAGDOLL',p,1500,1500,0,false,false,false)==true,'Ragdoll rejected')
  s.status='Ragdoll requested'
 end
 function s.stop() s.roof=nil;s.stop_phone() end
 function s.tick(now)
  if not s.roof and not s.phone then return end
  local ok,p,m=pcall(identity)
  if not ok then s.stop();return end
  if s.roof then local a=s.roof;if a.p~=p or a.model~=m then s.roof=nil else N.call('PED.SET_PED_RESET_FLAG',p,274,true) end end
  local a=s.phone;if not a then return end
  if a.p~=p or a.model~=m or r.active or r.pending or r.stopping or N.call('PED.GET_VEHICLE_PED_IS_IN',p,false)~=0 then s.stop_phone();return end
  if a.playing then if now>=a.finish then s.stop_phone() end;return end
  assert(now<a.deadline,'Phone animation load timeout')
  if call('STREAMING.HAS_ANIM_DICT_LOADED',dict)==true then
   call('TASK.TASK_PLAY_PHONE_GESTURE_ANIMATION',p,dict,'base','BONEMASK_HEAD_NECK_AND_R_ARM',0.25,0.25,true,false)
   a.playing=true;a.finish=now+5000;s.status='Phone gesture (5 seconds)'
  elseif now>=a.next then call('STREAMING.REQUEST_ANIM_DICT',dict);a.next=now+250 end
 end
 return s
end
return M
