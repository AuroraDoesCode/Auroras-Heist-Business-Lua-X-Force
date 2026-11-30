local A=require('auroraui_enhanced.native_compat')
local R=require('auroraui_enhanced.player.runtime')
local IO=require('auroraui_enhanced.profile_io')
local call,read=A.call,A.read
local M={}
local function model(p) return call('ENTITY','GET_ENTITY_MODEL',p)&0xffffffff end
local function integer(v,lo,hi) return math.tointeger(v) and v>=lo and v<=hi end
function M.new(runtime,basic,root,note)
 local s={}
 local function path(slot,m) return root..'/player/outfit_'..m..'_'..slot..'.txt' end
 local function context(freemode)
  local p=R.ped(false); local m=model(p)
  if freemode then assert(m==(g_util.joaat('mp_m_freemode_01')&0xffffffff) or m==(g_util.joaat('mp_f_freemode_01')&0xffffffff),'Freemode character required') end
  return p,m
 end
 local function gender_context()
  assert(read('NETWORK','IS_SESSION_STARTED')==true and read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true,'Stable online session required')
  local activity=NETWORK and NETWORK.NETWORK_IS_ACTIVITY_SESSION; if type(activity)=='function' then assert(activity()~=true,'Freemode required') end
  local switching=STREAMING and STREAMING.IS_PLAYER_SWITCH_IN_PROGRESS; if type(switching)=='function' then assert(switching()~=true,'Character switching') end
  assert(STATS and type(STATS.STAT_GET_INT)=='function','Stat reader unavailable')
  local slot=STATS.STAT_GET_INT(g_util.joaat('MPPLY_LAST_MP_CHAR')); assert(slot==0 or slot==1,'Character slot unavailable'); local hash=g_util.joaat('MP'..slot..'_ALLOW_GENDER_CHANGE'); local value=STATS.STAT_GET_INT(hash); assert(value==0 or value==52,'Unexpected character flag'); return slot,hash,value
 end
 function s.gender_read() local _,_,value=gender_context(); return value end
 function s.gender_set(on)
  assert(not s.pending,'Model loading'); local slot,h,old=gender_context(); local value=on and 52 or 0
  if old~=value then assert(type(STATS.STAT_SET_INT)=='function','Stat setter unavailable'); assert(STATS.STAT_SET_INT(h,value,true)~=false,'Stat write rejected') end
  local newslot,_,actual=gender_context(); assert(newslot==slot and actual==value,'Character flag readback mismatch'); note('Character appearance permission updated','success')
 end
 function s.cancel() local q=s.pending; s.pending=nil; if q then pcall(call,'STREAMING','SET_MODEL_AS_NO_LONGER_NEEDED',q.hash) end end
 function s.request(h)
  assert(not runtime.pending and not runtime.active and not runtime.walk and not runtime.stopping,'Stop player activities first')
  assert(not next(basic.original),'Disable player toggles first')
  assert(not runtime.utilities or not next(runtime.utilities.original),'Disable player utilities first')
  assert(not s.preview,'Finish outfit preview first')
  if runtime.can_model then assert(runtime.can_model()) end
  local p=R.ped(true); assert(read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true,'Session changing')
  if type(h)=='string' then h=g_util.joaat(h) end
  assert(integer(h,-2147483648,4294967295) and h~=0 and call('STREAMING','IS_MODEL_IN_CDIMAGE',h)==true and call('STREAMING','IS_MODEL_VALID',h)==true and call('STREAMING','IS_MODEL_A_PED',h)==true,'Model unavailable')
  s.cancel(); local now=call('g_os','time_ms'); s.pending={hash=h,ped=p,session=read('NETWORK','IS_SESSION_STARTED'),next=now,deadline=now+10000}; note('Loading character model')
 end
 function s.tick(now)
  local q=s.pending; if not q then return end
  local ok,done=pcall(function()
   assert(now<q.deadline and R.ped(true)==q.ped and read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true and read('NETWORK','IS_SESSION_STARTED')==q.session,'Model request expired or character changed')
   if call('STREAMING','HAS_MODEL_LOADED',q.hash)~=true then if now>=q.next then call('STREAMING','REQUEST_MODEL',q.hash); q.next=now+250 end; return false end
   assert(call('PLAYER','SET_PLAYER_MODEL',call('PLAYER','PLAYER_ID'),q.hash)~=false,'Model change rejected'); return true
  end)
  if not ok or done then s.cancel(); note(ok and 'Model change requested' or tostring(done),ok and 'info' or 'error') end
 end
 function s.save_model() local _,m=context(); IO.write(root..'/player/model.txt',IO.encode('AURORA_MODEL_2',{model=m})); note('Model saved','success') end
 function s.load_model() local d=IO.decode(IO.read(root..'/player/model.txt'),'AURORA_MODEL_2'); s.request(d.model) end
 local slots={}; for i=0,11 do slots[#slots+1]={false,i,'c'..i} end; for _,i in ipairs({0,1,2,6,7}) do slots[#slots+1]={true,i,'p'..i} end
 local function capture()
  local p,m=context(); local d={}
  for _,a in ipairs(slots) do local v=R.inspect(a[2],a[1]); assert(v.ped==p,'Character changed'); if v.n>0 then d[a[3]..'d']=v.d; d[a[3]..'t']=math.max(0,v.t); if not a[1] then d[a[3]..'pal']=v.pal end end end
  return {ped=p,model=m,data=d}
 end
 local function apply_data(d,p,m)
  local current,cm=context(); assert(current==p and cm==m,'Character changed'); local todo={}
  for _,a in ipairs(slots) do local k=a[3]; if d[k..'d']~=nil then local v=R.inspect(a[2],a[1]); local draw,t,pal=d[k..'d'],d[k..'t'],d[k..'pal'] or 0
   assert(v.ped==p and integer(draw,a[1] and -1 or 0,v.n-1) and integer(pal,0,3),'Invalid outfit drawable'); assert(integer(t,0,R.texture_count(p,a[2],a[1],draw)-1),'Invalid outfit texture'); todo[#todo+1]={a,v,draw,t,pal}
  end end
  assert(#todo>0,'Empty outfit'); for _,b in ipairs(todo) do R.apply(b[1][2],b[1][1],b[3],b[4],b[2],b[5]) end
 end
 local function begin_preview(fn)
  assert(not s.pending,'Model loading'); assert(not s.preview,'Keep or revert current preview first')
  local before=capture(); s.preview=before
  local ok,e=pcall(fn,before)
  if not ok then local restored=pcall(apply_data,before.data,before.ped,before.model); if restored then s.preview=nil end; error(e) end
  note('Outfit preview active: keep or revert','info')
 end
 function s.keep_preview() assert(s.preview,'No active preview'); s.preview=nil; note('Appearance kept','success') end
 function s.revert_preview()
  local q=s.preview; if not q then return end
  local p,m=context(); if p~=q.ped or m~=q.model then s.preview=nil; note('Preview discarded: character changed','warning'); return end
  apply_data(q.data,p,m); s.preview=nil; note('Appearance restored','success')
 end
 function s.save_outfit(slot)
  local q=capture(); IO.write(path(slot,q.model),IO.encode('AURORA_OUTFIT_2 '..q.model,q.data)); note('Outfit saved','success')
 end
 function s.load_outfit(slot,preview)
  assert(not s.preview,'Keep or revert current preview first'); local p,m=context(); local d=IO.decode(IO.read(path(slot,m)),'AURORA_OUTFIT_2 '..m)
  if preview then begin_preview(function(q) apply_data(d,q.ped,q.model) end) else apply_data(d,p,m); note('Outfit loaded','success') end
 end
 function s.random_outfit(props_only)
  begin_preview(function(q)
   local d={}; for _,a in ipairs(slots) do
    local component=a[2]; local key=a[3]
     
    if (props_only and a[1]) or (not props_only and not a[1] and (component==3 or component==4 or component==5 or component==6 or component==7 or component==8 or component==11)) then
     local v=R.inspect(component,a[1]); if v.n>0 then
      for attempt=1,20 do
       local draw=math.random(a[1] and -1 or 0,v.n-1); local n=R.texture_count(q.ped,component,a[1],draw)
       if integer(n,1,2048) then
        local t=math.random(0,n-1); local valid=a[1] or A.registry.call('PED.IS_PED_COMPONENT_VARIATION_VALID',q.ped,component,draw,t)
        if valid==true then d[key..'d']=draw; d[key..'t']=t; d[key..'pal']=v.pal; break end
       end
      end
     end
    end
   end
   apply_data(d,q.ped,q.model)
  end)
 end
 function s.face(kind,...)
  local p=context(true); if kind=='heritage' then call('PED','SET_PED_HEAD_BLEND_DATA',p,...)
  elseif kind=='feature' then call('PED','SET_PED_FACE_FEATURE',p,...)
  elseif kind=='hair' then call('PED','SET_PED_HAIR_COLOR',p,...)
  elseif kind=='eyes' then call('PED','SET_PED_EYE_COLOR',p,...)
  elseif kind=='overlay' then local index,style,opacity,colour,secondary=...; local n=call('PED','GET_PED_HEAD_OVERLAY_NUM',index); assert(style==255 or integer(style,0,n-1),'Overlay unavailable'); call('PED','SET_PED_HEAD_OVERLAY',p,index,style,opacity); if style~=255 and colour and (index==1 or index==2 or index==4 or index==5 or index==8 or index==10) then local count=call('PED',(index==4 or index==5 or index==8) and 'GET_NUM_MAKEUP_COLORS' or 'GET_NUM_HAIR_COLORS'); assert(integer(colour,0,count-1) and integer(secondary or colour,0,count-1),'Overlay colour unavailable'); call('PED','SET_PED_HEAD_OVERLAY_COLOR',p,index,(index==4 or index==5 or index==8) and 2 or 1,colour,secondary or colour) end end
 end
 return s
end
return M
