 
 
local R=require('auroraui_enhanced.native_registry')
local M={}
local function call(k,...)
 if k=='ENTITY.DELETE_ENTITY' then return assert(ENTITY.DELETE_ENTITY,'Host deletion unavailable')(...) end
 if k=='ENTITY.SET_ENTITY_AS_MISSION_ENTITY' then return assert(ENTITY.SET_ENTITY_AS_MISSION_ENTITY,'Host mission wrapper unavailable')(...) end
 return R.call(k,...)
end
local function truth(k,...) return call(k,...)==true end
local function hash(v) return math.tointeger(v)&0xffffffff end
local function safe(f,...) return pcall(f,...) end
function M.new(note)
 local s={pool={},job=nil,status='Ready | local objects',limit=32,created=0,next_group=0,next_ref=0,snap=false}
 local function valid(e)
  return truth('ENTITY.DOES_ENTITY_EXIST',e.h) and truth('ENTITY.IS_ENTITY_AN_OBJECT',e.h) and call('NETWORK.NETWORK_GET_ENTITY_IS_NETWORKED',e.h)==false and hash(call('ENTITY.GET_ENTITY_MODEL',e.h))==hash(e.model)
 end
 local function remove(e)
  assert(type(e.h)=='number' and math.tointeger(e.h) and e.h>0,'Invalid tracked object handle; refusing deletion')
  if call('ENTITY.DOES_ENTITY_EXIST',e.h)==false then return true end
  assert(valid(e),'Object identity changed; refusing deletion')
  call('ENTITY.SET_ENTITY_AS_MISSION_ENTITY',e.h,true,true)
  call('ENTITY.DELETE_ENTITY',e.h)
  return call('ENTITY.DOES_ENTITY_EXIST',e.h)==false
 end
 local function release(j)
  if j and j.requested then safe(call,'STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED',j.model);j.requested=false end
 end
 function s.clear(step)
  release(s.job);s.job=nil
  if step then step("streaming request released") end
  local failures=0
  for i=#s.pool,1,-1 do
   local ok,gone=safe(remove,s.pool[i])
   if ok and gone then table.remove(s.pool,i) else failures=failures+1 end
   if step then step("object "..i.." / "..(ok and gone and "removed" or "unverified")) end
  end
  s.created=#s.pool
  s.status=failures==0 and 'Objects deleted / queue cancelled' or ('Deletion unverified: '..failures..' retained')
  return failures==0
 end
 function s.cancel()
  release(s.job);s.job=nil
  local failures=0
  for i=#s.pool,1,-1 do
   if s.pool[i].preview then
    local ok,gone=safe(remove,s.pool[i])
    if ok and gone then table.remove(s.pool,i) else failures=failures+1 end
   end
  end
  s.created=#s.pool;s.status=failures==0 and 'Preview cancelled' or 'Preview deletion unverified'
  return failures==0
 end
 function s.confirm()
  assert(not s.job,'Wait for preview loading')
  local n=0
  for _,e in ipairs(s.pool) do
   if e.preview then
    assert(valid(e),'Object identity changed')
    call('ENTITY.SET_ENTITY_ALPHA',e.h,255,false)
    call('ENTITY.SET_ENTITY_COLLISION',e.h,true,true)
    e.solid=true;e.preview=false;n=n+1
   end
  end
  s.status=n..' preview objects placed';return n
 end
 function s.delete_group(i)
  assert(not s.job,'Wait for queue');local group=assert(s.lookup(i),'No selected object').group
  local failed=0
  for j=#s.pool,1,-1 do if s.pool[j].group==group then
   local ok,gone=safe(remove,s.pool[j]);if ok and gone then table.remove(s.pool,j) else failed=failed+1 end
  end end
  s.created=#s.pool;s.status=failed==0 and 'Construction deleted' or 'Some group deletions unverified'
 end
 function s.count() return #s.pool end
  
 local function find(ref)
  for i,e in ipairs(s.pool) do if e.ref==ref then return e,i end end
  error('Object reference unavailable: '..tostring(ref))
 end
 function s.lookup(ref) return find(ref) end
 function s.prune()
  for i=#s.pool,1,-1 do
   local ok,exists=safe(call,'ENTITY.DOES_ENTITY_EXIST',s.pool[i].h)
   if ok and exists==false then table.remove(s.pool,i) end
  end
  s.created=#s.pool
 end
 function s.entries(query)
  local out,refs={},{};query=(query or ''):lower()
  for _,e in ipairs(s.pool) do
   local label=e.ref..' '..(e.name or tostring(e.model))..' [BP-'..('%04d'):format(e.group)..(e.preview and ' preview]' or (e.solid and ' solid]' or ' ghost]'))
   if label:lower():find(query,1,true) then out[#out+1]=label;refs[#refs+1]=e.ref end
  end
  return out,refs
 end
 function s.inspect(ref)
  local e=find(ref);assert(valid(e),'Object identity changed')
  local q=call('ENTITY.GET_ENTITY_COORDS',e.h,true);local r=call('ENTITY.GET_ENTITY_ROTATION',e.h,2)
  return {ref=e.ref,model=e.name,group=e.group,h=e.h,position=q,rotation=r,preview=e.preview,solid=e.solid==true}
 end
 function s.delete(i)
  assert(not s.job,'Wait for queue or cancel it');local e,index=find(i)
  assert(remove(e),'Deletion not yet verified; retry');table.remove(s.pool,index);s.created=#s.pool;s.status='Object deleted'
 end
 function s.edit(i,op,value)
  assert(not s.job,'Wait for queue');local e=find(i);assert(valid(e),'Object identity changed')
  if op=='freeze' then call('ENTITY.FREEZE_ENTITY_POSITION',e.h,value)
  elseif op=='collision' then
   assert(not e.preview,'Confirm preview before enabling collision')
   assert(type(value)=='boolean','Invalid collision state')
   call('ENTITY.SET_ENTITY_COLLISION',e.h,value,true);e.solid=value
  elseif op=='alpha' then call('ENTITY.SET_ENTITY_ALPHA',e.h,value,false)
  elseif op=='snap' then assert(truth('OBJECT.PLACE_OBJECT_ON_GROUND_PROPERLY',e.h),'Ground not found')
  elseif op=='pitch' or op=='roll' then local r=call('ENTITY.GET_ENTITY_ROTATION',e.h,2);call('ENTITY.SET_ENTITY_ROTATION',e.h,op=='pitch' and value+0.0 or r.x,op=='roll' and value+0.0 or r.y,r.z,2,true)
  elseif op=='yaw' then call('ENTITY.SET_ENTITY_HEADING',e.h,value+0.0)
  elseif op=='x' or op=='y' or op=='z' then local q=call('ENTITY.GET_ENTITY_COORDS',e.h,true);local x,y,z=q.x,q.y,q.z;if op=='x' then x=x+value elseif op=='y' then y=y+value else z=z+value end;call('ENTITY.SET_ENTITY_COORDS_NO_OFFSET',e.h,x,y,z,false,false,false)
  else error('Unknown object edit') end
  s.status='Object updated'
 end
 local required={'OBJECT.CREATE_OBJECT','STREAMING.REQUEST_MODEL','STREAMING.HAS_MODEL_LOADED','STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED','STREAMING.IS_MODEL_VALID','STREAMING.IS_MODEL_IN_CDIMAGE','STREAMING.IS_MODEL_A_PED','STREAMING.IS_MODEL_A_VEHICLE','ENTITY.IS_ENTITY_AN_OBJECT','ENTITY.DOES_ENTITY_EXIST','NETWORK.NETWORK_GET_ENTITY_IS_NETWORKED','NETWORK.NETWORK_IS_IN_TRANSITION','NETWORK.NETWORK_IS_SESSION_STARTED','ENTITY.GET_ENTITY_MODEL','ENTITY.SET_ENTITY_COLLISION','ENTITY.SET_ENTITY_VISIBLE','ENTITY.SET_ENTITY_ALPHA','ENTITY.FREEZE_ENTITY_POSITION','ENTITY.SET_ENTITY_COORDS_NO_OFFSET','ENTITY.SET_ENTITY_HEADING','PLAYER.PLAYER_PED_ID','ENTITY.GET_ENTITY_COORDS','ENTITY.GET_ENTITY_HEADING','MISC.GET_HASH_KEY'}
 local function session() local t=call('NETWORK.NETWORK_IS_IN_TRANSITION');assert(t==false,'Session transition or unavailable');local n=call('NETWORK.NETWORK_IS_SESSION_STARTED');assert(type(n)=='boolean','Session state unavailable');return n end
 local function rotate(x,y,h) local r=math.rad(h);return x*math.cos(r)-y*math.sin(r),x*math.sin(r)+y*math.cos(r) end
 function s.start(items,preview)
  assert(ENTITY and type(ENTITY.DELETE_ENTITY)=='function' and type(ENTITY.SET_ENTITY_AS_MISSION_ENTITY)=='function','Host deletion wrappers unavailable')
  assert(not s.job,'Preview already loading');assert(#items>0 and #items<=s.limit,'Choose 1-32 placements')
  for _,k in ipairs(required) do assert(R.has(k),'Unavailable native: '..k) end
  local online=session();local p=call('PLAYER.PLAYER_PED_ID');assert(p>0 and truth('ENTITY.DOES_ENTITY_EXIST',p),'Character unavailable')
  local pos=call('ENTITY.GET_ENTITY_COORDS',p,true);local h=call('ENTITY.GET_ENTITY_HEADING',p);local dx,dy=rotate(0,3,h)
  local anchor={x=pos.x+dx,y=pos.y+dy,z=pos.z,heading=h};local plan={}
  for i,a in ipairs(items) do
   assert(type(a.name)=='string','No object selected');local m=call('MISC.GET_HASH_KEY',a.name)
   assert(truth('STREAMING.IS_MODEL_VALID',m) and truth('STREAMING.IS_MODEL_IN_CDIMAGE',m) and not truth('STREAMING.IS_MODEL_A_PED',m) and not truth('STREAMING.IS_MODEL_A_VEHICLE',m),'Invalid object: '..a.name)
   local base=a.parent==0 and anchor or assert(plan[a.parent],'Invalid parent')
   local x,y=rotate(a.x/10,a.y/10,base.heading)
   local q={name=a.name,model=m,x=base.x+x,y=base.y+y,z=base.z+a.z/10,heading=(base.heading+a.heading)%360}
   assert((q.x-anchor.x)^2+(q.y-anchor.y)^2+(q.z-anchor.z)^2<=10000,'Preview exceeds 100m radius')
   plan[i]=q
  end
  assert(s.cancel(),'Previous preview could not be deleted');assert(#s.pool+#plan<=s.limit,'32-object total limit; delete a construction first');s.next_group=s.next_group+1
  s.context={ped=p,online=online};s.job={plan=plan,index=1,preview=preview~=false,group=s.next_group,snap=s.snap};s.status='Loading 0 / '..#plan
 end
 local function tick(now)
  if s.context and (s.job or s.count()>0) then
   assert(session()==s.context.online and call('PLAYER.PLAYER_PED_ID')==s.context.ped,'Character/session changed')
  end
  local j=s.job;if not j then return end
  local q=j.plan[j.index];if not q then s.job=nil;if not j.preview then s.confirm() end;s.status='Objects ready | '..s.count()..' visible';return end
  assert(#s.pool<s.limit,'Object limit reached')
  if not j.requested then j.model=q.model;j.deadline=now+5000;j.requested=true;call('STREAMING.REQUEST_MODEL',q.model);return end
  assert(now<=j.deadline,'Model streaming timeout')
  if not truth('STREAMING.HAS_MODEL_LOADED',q.model) then return end
  local handle=call('OBJECT.CREATE_OBJECT',q.model,q.x,q.y,q.z,false,false,false)
  assert(type(handle)=='number' and handle>0,'Object creation failed')
  s.next_ref=s.next_ref+1
  local e={ref=('OBJ-%04d'):format(s.next_ref),h=handle,model=q.model,name=q.name,active=false,preview=true,solid=false,group=j.group};s.pool[#s.pool+1]=e;s.created=#s.pool
  assert(valid(e),'Created handle not a matching local object')
  call('ENTITY.SET_ENTITY_COLLISION',e.h,false,false)
  call('ENTITY.FREEZE_ENTITY_POSITION',e.h,true)
  call('ENTITY.SET_ENTITY_COORDS_NO_OFFSET',e.h,q.x,q.y,q.z,false,false,false)
  call('ENTITY.SET_ENTITY_HEADING',e.h,q.heading+0.0)
  if j.snap then call('OBJECT.PLACE_OBJECT_ON_GROUND_PROPERLY',e.h) end
  call('ENTITY.SET_ENTITY_VISIBLE',e.h,true,false);call('ENTITY.SET_ENTITY_ALPHA',e.h,j.preview and 160 or 255,false);e.active=true
  release(j);j.index=j.index+1;s.status=('Loading %d / %d'):format(j.index-1,#j.plan)
 end
 function s.tick(now)
  if not s.last_prune or now-s.last_prune>=500 then s.last_prune=now;s.prune() end
  local ok,err=pcall(tick,now);if not ok then s.cancel();s.status='Stopped: '..tostring(err);note(s.status,'warning') end
 end
 function s.shutdown(step) return s.clear(step) end
 return s
end
return M
