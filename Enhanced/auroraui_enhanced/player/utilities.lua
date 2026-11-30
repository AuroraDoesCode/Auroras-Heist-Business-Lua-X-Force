 
 
local A=require('auroraui_enhanced.native_compat')
local R=require('auroraui_enhanced.player.runtime')
local Reg=A.registry
local M={}
local function native(key,...)
 assert(Reg.has(key),'Unsupported native: '..key)
 return Reg.call(key,...)
end
function M.new(runtime,character,note)
 local s={enabled={},original={},next=0}
 local flags={seat=184,ragdoll=227}
 local order={'seat','ragdoll','radar'}
 local function context()
  assert(not character.pending,'Model loading')
  assert(A.read('NETWORK','NETWORK_IS_IN_TRANSITION')==false,'Session transition or unavailable')
  local session=A.read('NETWORK','IS_SESSION_STARTED'); assert(type(session)=='boolean','Session unavailable')
  return R.ped(false),session
 end
 local function get(k,p)
  if k=='radar' then return native('HUD.IS_RADAR_HIDDEN') end
  return native('PED.GET_PED_CONFIG_FLAG',p,flags[k],true)
 end
 local function set(k,p,v)
  if k=='radar' then native('HUD.DISPLAY_RADAR',not v) else native('PED.SET_PED_CONFIG_FLAG',p,flags[k],v) end
 end
 local function restore(k)
  local o=s.original[k]; if not o then return end
   
  if k=='radar' or (A.read('ENTITY','DOES_ENTITY_EXIST',o.ped)==true and A.read('ENTITY','GET_ENTITY_MODEL',o.ped)==o.model) then set(k,o.ped,o.value) end
  s.original[k]=nil
 end
 function s.set(k,on)
  assert(k=='radar' or flags[k],'Unknown utility')
  if not on then s.enabled[k]=false; restore(k); return end
  if s.enabled[k] then return end
  restore(k); local p,session=context(); local v=get(k,p); assert(type(v)=='boolean','Original setting unavailable')
  s.original[k]={ped=p,model=A.call('ENTITY','GET_ENTITY_MODEL',p),session=session,value=v}
  local ok,e=pcall(set,k,p,true); if not ok then pcall(restore,k); error(e) end
  s.enabled[k]=true; s.next=0
 end
 function s.stop()
  local errs={}; for _,k in ipairs(order) do local ok,e=pcall(s.set,k,false); if not ok then errs[#errs+1]=tostring(e) end end
  assert(#errs==0,table.concat(errs,'; '))
 end
 function s.tick(now)
  if now<s.next then return end; s.next=now+250
  for _,k in ipairs(order) do if s.enabled[k] then
   local ok,e=pcall(function() local o=s.original[k]; local p,session=context(); assert(p==o.ped and session==o.session and A.call('ENTITY','GET_ENTITY_MODEL',p)==o.model,'Character or session changed'); set(k,p,true) end)
   if not ok then s.enabled[k]=false; local restored=pcall(restore,k); note('Utility '..k..' stopped: '..tostring(e)..(restored and '' or ' (restore pending)'),'warning') end
  end end
 end
 function s.clear_tasks()
  assert(not character.pending,'Model loading'); R.ped(true); runtime.stop()
 end
 return s
end
return M
