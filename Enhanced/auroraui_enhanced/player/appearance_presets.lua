 
 
local A=require('auroraui_enhanced.native_compat')
local R=require('auroraui_enhanced.player.runtime')
local C=require('auroraui_enhanced.player.appearance_catalog')
local IO=require('auroraui_enhanced.profile_io')
local M={}
local function int(v,a,b) return type(v)=='number' and math.tointeger(v)~=nil and v>=a and v<=b end
local function check(v,a,b) assert(int(v,a,b),'Invalid appearance preset value'); return v end
function M.new(character,root,note)
 local self={face={},tattoos={}}
 local function context()
  assert(not character.pending,'Model loading'); assert(not character.preview,'Finish outfit preview first')
  assert(A.read('NETWORK','NETWORK_IS_IN_TRANSITION')==false,'Session transition or status unavailable')
  local session=A.read('NETWORK','IS_SESSION_STARTED'); assert(type(session)=='boolean','Session status unavailable')
  local p=R.ped(false); local m=A.call('ENTITY','GET_ENTITY_MODEL',p)&0xffffffff
  assert(C.sex(m),'Freemode character required')
  if self.ped~=p or self.model~=m or self.session~=session then self.ped,self.model,self.session=p,m,session; self.face={}; self.tattoos={} end
  return p,m
 end
 self.context=context
 local function path(kind,slot,m) return root..'/player/'..kind..'_'..m..'_'..check(slot,1,10)..'.txt' end
 local function command(key,vals)
  if key=='heritage' then
   assert(#vals==6,'Invalid heritage record'); for i=1,4 do check(vals[i],0,45) end; check(vals[5],0,100); check(vals[6],0,100)
   return function() character.face('heritage',vals[1],vals[2],0,vals[3],vals[4],0,vals[5]/100,vals[6]/100,0.0,false) end
  elseif key=='hair' then
   assert(#vals==2,'Invalid hair record'); local n=A.call('PED','GET_NUM_HAIR_COLORS'); for _,v in ipairs(vals) do check(v,0,n-1) end
   return function() character.face('hair',vals[1],vals[2]) end
  elseif key=='eyes' then
   assert(#vals==1,'Invalid eyes record'); check(vals[1],0,31); return function() character.face('eyes',vals[1]) end
  end
  local feature=tonumber(key:match('^feature(%d+)$'))
  if feature then check(feature,0,19); assert(#vals==1,'Invalid feature record'); check(vals[1],-100,100); return function() character.face('feature',feature,vals[1]/100) end end
  local overlay=tonumber(key:match('^overlay(%d+)$')); assert(overlay,'Unknown appearance record'); check(overlay,0,12); assert(#vals==4,'Invalid overlay record')
  local n=A.call('PED','GET_PED_HEAD_OVERLAY_NUM',overlay); assert(vals[1]==255 or int(vals[1],0,n-1),'Overlay unavailable'); check(vals[2],0,100)
  local tinted=overlay==1 or overlay==2 or overlay==4 or overlay==5 or overlay==8 or overlay==10
  if tinted and vals[1]~=255 then local count=A.call('PED',(overlay==4 or overlay==5 or overlay==8) and 'GET_NUM_MAKEUP_COLORS' or 'GET_NUM_HAIR_COLORS'); check(vals[3],0,count-1); check(vals[4],0,count-1) else assert(vals[3]==-1 and vals[4]==-1 or tinted,'Invalid overlay tint') end
  return function() character.face('overlay',overlay,vals[1],vals[2]/100,tinted and vals[3]>=0 and vals[3] or nil,tinted and vals[4]>=0 and vals[4] or nil) end
 end
 function self.apply_face(key,vals)
  assert(not self.pending,'Face preset loading'); context(); local fn=command(key,vals); fn(); self.face[key]=vals
 end
 function self.save_face(slot)
  assert(not self.pending,'Face preset loading'); local p,m=context(); local d={}; for key,vals in pairs(self.face) do for i,v in ipairs(vals) do d[key..'_'..i]=v end end
   
  local eye=A.read('PED','GET_PED_EYE_COLOR',p); if int(eye,0,31) then d.eyes_1=eye end
  assert(next(d),'No captured or applied face settings'); IO.write(path('face',slot,m),IO.encode('AURORA_FACE_1 '..m,d)); note('Face settings saved (partial)','success')
 end
 function self.load_face(slot)
  assert(not self.pending,'Face preset loading'); local p,m=context(); local d=IO.decode(IO.read(path('face',slot,m)),'AURORA_FACE_1 '..m); local groups={}; local todo={}; local keys={}
  for k,v in pairs(d) do local key,i=k:match('^(%w+)_(%d+)$'); assert(key,'Invalid face record'); i=check(tonumber(i),1,6); groups[key]=groups[key] or {}; assert(not groups[key][i],'Duplicate field'); groups[key][i]=v end
  for k,v in pairs(groups) do local count=0; for _ in pairs(v) do count=count+1 end; assert(count==#v,'Incomplete face record'); keys[#keys+1]=k; todo[k]=command(k,v) end
  assert(#keys>0,'Empty face preset'); table.sort(keys,function(a,b) if a=='heritage' then return b~='heritage' elseif b=='heritage' then return false else return a<b end end)
  local function same() local pp,mm=context(); assert(pp==p and mm==m,'Character changed') end
  if todo.heritage and #keys>1 then
   assert(type(A.read('PED','HAS_PED_HEAD_BLEND_FINISHED',p))=='boolean','Head blend completion native unavailable')
   same(); todo.heritage(); self.face.heritage=groups.heritage
   table.remove(keys,1); self.pending={ped=p,model=m,session=self.session,keys=keys,todo=todo,groups=groups}; note('Waiting for head blend to finish','info'); return
  end
  for _,k in ipairs(keys) do same(); todo[k](); self.face[k]=groups[k] end
  note('Face settings applied','success')
 end
 function self.cancel() if self.pending then self.pending=nil; note('Face preset cancelled; applied settings retained','warning') end end
 function self.tick(now)
  local q=self.pending; if not q then return end
  q.started=q.started or now
  local ok,result=pcall(function()
   local p,m=context(); assert(p==q.ped and m==q.model and self.session==q.session,'Character or session changed')
   assert(now-q.started<10000,'Head blend timed out')
   if A.call('PED','HAS_PED_HEAD_BLEND_FINISHED',p)~=true then return false end
   for _,k in ipairs(q.keys) do local pp,mm=context(); assert(pp==p and mm==m,'Character changed'); q.todo[k](); self.face[k]=q.groups[k] end
   return true
  end)
  if not ok or result then self.pending=nil; note(ok and 'Face settings applied' or ('Partial face preset: '..tostring(result)),ok and 'success' or 'error') end
 end
 function self.apply_tattoo(i)
  local p,m=context(); local name,col,overlay,zone=C.tattoo(i,m)
  local ch,oh=g_util.joaat(col),g_util.joaat(overlay)
  assert(A.call('PED','GET_PED_DECORATION_ZONE_FROM_HASHES',ch,oh)==zone,'Tattoo unavailable or zone differs in this build')
  local key=C.tattoo_key(i,m)
  if self.tattoos[key] then note('Tattoo already applied by Aurora','info'); return end
  A.call('PED','ADD_PED_DECORATION_FROM_HASHES',p,ch,oh); self.tattoos[key]=true; note('Tattoo applied: '..name,'info')
 end
 function self.save_tattoos(slot)
  local _,m=context(); local d={}; for key in pairs(self.tattoos) do d['tattoo_'..key]=1 end; assert(next(d),'No tattoos applied by Aurora'); IO.write(path('tattoos',slot,m),IO.encode('AURORA_TATTOOS_2 '..m,d)); note('Aurora tattoo selection saved','success')
 end
 function self.load_tattoos(slot)
  local p,m=context(); local d=IO.decode(IO.read(path('tattoos',slot,m)),'AURORA_TATTOOS_2 '..m); local ids={}
  for k,v in pairs(d) do local key=k:match('^tattoo_([%w_]+)$'); assert(key and v==1,'Invalid tattoo record'); local i=C.tattoo_id(key,m); local _,col,overlay,zone=C.tattoo(i,m); assert(A.call('PED','GET_PED_DECORATION_ZONE_FROM_HASHES',g_util.joaat(col),g_util.joaat(overlay))==zone,'Tattoo unavailable'); ids[#ids+1]=i end
  assert(#ids>0,'Empty tattoo preset'); table.sort(ids); for _,i in ipairs(ids) do local pp,mm=context(); assert(pp==p and mm==m,'Character changed'); self.apply_tattoo(i) end
 end
 return self
end
return M
