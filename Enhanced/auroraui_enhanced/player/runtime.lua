 
local M={}
local A=require('auroraui_enhanced.native_compat')
local call,read=A.call,A.read
local function appearance_get(k,p,i) return call('PED',k,p,i) end
function M.ped(onfoot)
 local p=call('PLAYER','PLAYER_PED_ID')
 assert(type(p)=='number' and p~=0 and call('ENTITY','DOES_ENTITY_EXIST',p)==true and call('ENTITY','IS_ENTITY_DEAD',p,false)==false,'Player unavailable')
 if onfoot then assert(call('PED','GET_VEHICLE_PED_IS_IN',p,false)==0,'Exit vehicle first') end
 return p
end
function M.new(note)
 local self={status='Ready'}
 local function notify(t,tone) self.status=t; note(t,tone) end
 local function release(p)
  if not p or not p.requested then return end
  pcall(call,'STREAMING',p.kind=='A' and 'REMOVE_ANIM_DICT' or 'REMOVE_ANIM_SET',p.item[2])
 end
 local function cancel() release(self.pending); self.pending=nil end
 local function release_active() local a=self.active; self.active=nil; release(a) end
 local function playing(a)
  if not a then return nil end
  if a.kind=='A' then return read('ENTITY','IS_ENTITY_PLAYING_ANIM',a.ped,a.item[2],a.item[3],3) end
  local v=read('PED','IS_PED_USING_ANY_SCENARIO',a.ped); if type(v)=='boolean' then return v end
  return read('TASK','IS_PED_ACTIVE_IN_SCENARIO',a.ped)
 end
 local function clear_tasks(p,a)
  local function attempt(ns,k,...) local ok,v=pcall(call,ns,k,...); return ok and v~=false end
  if a and a.kind=='A' then attempt('TASK','STOP_ANIM_TASK',p,a.item[2],a.item[3],4.0) end
  attempt('TASK','CLEAR_PED_SECONDARY_TASK',p)
  local normal=attempt('TASK','CLEAR_PED_TASKS',p)
  local immediate=attempt('TASK','CLEAR_PED_TASKS_IMMEDIATELY',p)
  assert(normal or immediate,'No clear-tasks call succeeded')
 end
 local function stop_active()
  local a=self.active; if not a then return end
  if read('PLAYER','PLAYER_PED_ID')==a.ped and read('ENTITY','DOES_ENTITY_EXIST',a.ped)==true and read('PED','GET_VEHICLE_PED_IS_IN',a.ped,false)==0 then clear_tasks(a.ped,a) end
  release_active()
 end
 local function begin(kind,item,p,now)
  self.pending={kind=kind,item=item,ped=p,deadline=now+8000,next=now}; notify('Loading '..item[1])
 end
 local function stop_request(p,next_action)
  local a=self.active; if a and a.ped~=p then release_active(); a=nil end
  clear_tasks(p,a); local now=call('g_os','time_ms')
  self.stopping={ped=p,active=a,action=next_action,next=now+150,deadline=now+1500,retries=0,samples=0}
  notify(next_action and 'Stopping previous animation...' or 'Stopping animation...')
 end
 local function stop_tick(now)
  local q=self.stopping; if not q or now<q.next then return end
  local ok,p=pcall(M.ped,true)
  if not ok or p~=q.ped then self.stopping=nil; release_active(); notify('Stop cancelled: player changed or entered vehicle','warning'); return end
  local v=playing(q.active)
  if v==false then q.samples=q.samples+1; if q.samples<2 then q.next=now+150; return end
   self.stopping=nil; release_active(); if q.action then begin(q.action.kind,q.action.item,p,now) else notify('Stopped','success') end; return
  end
  q.samples=0
  if now>=q.deadline or q.retries>=3 then self.stopping=nil
   if not q.active then release_active(); if q.action then begin(q.action.kind,q.action.item,p,now) else notify('Stop requested; no tracked activity to verify','info') end
   else notify(v==true and 'Animation still playing; retry Stop' or 'Stop requested; unable to verify','warning') end
   return
  end
  q.retries=q.retries+1; q.next=now+250; pcall(clear_tasks,p,q.active)
 end
 local function reset_walk()
  local a=self.walk; if a and read('PLAYER','PLAYER_PED_ID')==a.ped and read('ENTITY','DOES_ENTITY_EXIST',a.ped)==true then call('PED','RESET_PED_MOVEMENT_CLIPSET',a.ped,0.25) end
  self.walk=nil; release(a)
 end
 function self.run(fn) local ok,e=pcall(fn); if not ok then notify(tostring(e):gsub('^.-:%d+: ','',1),'error') end; return ok end
 function self.start(kind,item)
  return self.run(function()
   assert(item and (kind=='A' or kind=='S' or kind=='W'),'Invalid selection')
   if self.can_start and kind~='W' then assert(self.can_start()) end
   local p=M.ped(true); cancel()
   if kind~='W' then
    if self.stopping then self.stopping.action={kind=kind,item=item}; return end
    if self.active then stop_request(p,{kind=kind,item=item}); return end
   else assert(not self.stopping,'Wait for animation stop'); reset_walk() end
   begin(kind,item,p,call('g_os','time_ms'))
  end)
 end
 function self.stop() self.run(function() if self.pending and self.pending.kind~='W' then cancel() end; stop_request(M.ped(true),nil) end) end
 function self.reset_walk() self.run(function() if self.pending and self.pending.kind=='W' then cancel() end; reset_walk(); notify('Walking style reset') end) end
 function self.shutdown()
  cancel(); self.stopping=nil; local ok,e=pcall(stop_active); local ok2,e2=pcall(reset_walk)
  if not ok or not ok2 then error(tostring(e or e2)) end
 end
 function self.tick(now)
  stop_tick(now); local p=self.pending; if not p then return end
  local ok,done=pcall(function()
   assert(M.ped(true)==p.ped,'Player changed; cancelled'); assert(now<p.deadline,'Loading timed out')
   local a=p.item
   if p.kind=='S' then call('TASK','TASK_START_SCENARIO_IN_PLACE',p.ped,a[2],-1,true); self.active=p
   else
    local anim=p.kind=='A'; local query=anim and 'HAS_ANIM_DICT_LOADED' or 'HAS_ANIM_SET_LOADED'
    if anim then assert(read('STREAMING','DOES_ANIM_DICT_EXIST',a[2])~=false,'Animation unavailable') end
    if call('STREAMING',query,a[2])~=true then
     if now>=p.next then p.requested=true; call('STREAMING',anim and 'REQUEST_ANIM_DICT' or 'REQUEST_ANIM_SET',a[2]); p.next=now+250 end
     return false
    end
    if anim then call('TASK','TASK_PLAY_ANIM',p.ped,a[2],a[3],a[5],a[6],a[7],a[8] & (~10),0.0,false,false,false); self.active=p
    else call('PED','SET_PED_MOVEMENT_CLIPSET',p.ped,a[2],0.25); self.walk=p end
   end
   return true
  end)
  if not ok then cancel(); notify(tostring(done),'error') elseif done then self.pending=nil; notify('Applied: '..p.item[1],'success') end
 end
 return self
end
function M.texture_count(p,component,prop,d)
 if prop and d<0 then return 1 end
 assert(M.ped(false)==p,'Character changed; refresh appearance')
 return call('PED',prop and 'GET_NUMBER_OF_PED_PROP_TEXTURE_VARIATIONS' or 'GET_NUMBER_OF_PED_TEXTURE_VARIATIONS',p,component,d)
end
function M.inspect(component,prop)
 local p=M.ped(false); local d,t,n,nt,pal
 if prop then
  pal=0; d=call('PED','GET_PED_PROP_INDEX',p,component); t=call('PED','GET_PED_PROP_TEXTURE_INDEX',p,component)
  n=call('PED','GET_NUMBER_OF_PED_PROP_DRAWABLE_VARIATIONS',p,component)
  nt=d>=0 and call('PED','GET_NUMBER_OF_PED_PROP_TEXTURE_VARIATIONS',p,component,d) or 0
 else
  d=appearance_get('GET_PED_DRAWABLE_VARIATION',p,component); t=appearance_get('GET_PED_TEXTURE_VARIATION',p,component)
  pal=call('PED','GET_PED_PALETTE_VARIATION',p,component); n=call('PED','GET_NUMBER_OF_PED_DRAWABLE_VARIATIONS',p,component)
  nt=call('PED','GET_NUMBER_OF_PED_TEXTURE_VARIATIONS',p,component,d)
 end
 assert(math.tointeger(d) and math.tointeger(t) and math.tointeger(n) and math.tointeger(nt) and n>=0 and n<=2048 and nt>=0 and nt<=2048,'Invalid appearance report')
 assert(math.tointeger(pal) and pal>=0 and pal<=3,'Invalid palette'); return {ped=p,model=call('ENTITY','GET_ENTITY_MODEL',p),d=d,t=math.max(0,t),n=n,nt=nt,pal=pal}
end
function M.apply(component,prop,d,t,context,palette)
 local p=M.ped(false); assert(context and p==context.ped and call('ENTITY','GET_ENTITY_MODEL',p)==context.model,'Character changed; refresh appearance')
 local live=M.inspect(component,prop)
 assert(math.tointeger(d) and d>=(prop and -1 or 0) and d<live.n,'Drawable out of range')
 if prop and d==-1 then call('PED','CLEAR_PED_PROP',p,component); return end
 local n=call('PED',prop and 'GET_NUMBER_OF_PED_PROP_TEXTURE_VARIATIONS' or 'GET_NUMBER_OF_PED_TEXTURE_VARIATIONS',p,component,d)
 assert(math.tointeger(t) and t>=0 and t<n,'Texture out of range')
 if prop then call('PED','SET_PED_PROP_INDEX',p,component,d,t,true)
 else assert(math.tointeger(palette or 0) and (palette or 0)>=0 and (palette or 0)<=3,'Palette out of range'); call('PED','SET_PED_COMPONENT_VARIATION',p,component,d,t,palette or 0) end
end
function M.report()
 local p=M.ped(false)
 local N=require('auroraui_enhanced.expansion.native')
 local v=N.read('ENTITY.GET_ENTITY_COORDS',p,false);local pos
 if v then local ok,t=pcall(function()return string.format('%.1f, %.1f, %.1f',v.x,v.y,v.z)end);if ok then pos=t end end
 local heading=N.read('ENTITY.GET_ENTITY_HEADING',p);if type(heading)~='number' then heading=nil end
 return {position=pos,heading=heading,ped=p,model=read('ENTITY','GET_ENTITY_MODEL',p),health=read('ENTITY','GET_ENTITY_HEALTH',p),armour=read('PED','GET_PED_ARMOUR',p),vehicle=read('PED','GET_VEHICLE_PED_IS_IN',p,false)}
end
return M
