 
local A=require('auroraui_enhanced.native_compat'); local R=require('auroraui_enhanced.player.runtime'); local weapons=require('auroraui_enhanced.player.weapons')
local call,read=A.call,A.read
local M={}
function M.new(note)
 local s={next=0,enabled={},original={},weapons=weapons}
 local function ctx() local p=call('PLAYER','PLAYER_ID'); assert(math.tointeger(p) and p>=0 and p<32,'Player unavailable'); return p,R.ped(false) end
 function s.wanted_level(level)
  assert(math.tointeger(level) and level>=0 and level<=5,'Invalid wanted level'); assert(not s.enabled.wanted,'Disable Never wanted first'); local p=ctx(); assert(level<=call('PLAYER','GET_MAX_WANTED_LEVEL'),'Wanted limit too low'); call('PLAYER','SET_PLAYER_WANTED_LEVEL',p,level,false); call('PLAYER','SET_PLAYER_WANTED_LEVEL_NOW',p,false)
 end
 function s.stamina() local p=ctx(); call('PLAYER','RESTORE_PLAYER_STAMINA',p,1.0) end
 function s.clean() local _,ped=ctx(); call('PED','CLEAR_PED_BLOOD_DAMAGE',ped); call('PED','RESET_PED_VISIBLE_DAMAGE',ped); call('PED','CLEAR_PED_WETNESS',ped) end
 function s.wet(on) local _,ped=ctx(); if on then call('PED','SET_PED_WETNESS_HEIGHT',ped,1.0) else call('PED','CLEAR_PED_WETNESS',ped) end end
 local function restore(k)
  local o=s.original[k]; if not o then return end
  if k=='god' then assert(call('PLAYER','PLAYER_ID')==o.player,'Player ID changed'); call('PLAYER','SET_PLAYER_INVINCIBLE',o.player,o.value); assert(call('PLAYER','GET_PLAYER_INVINCIBLE',o.player)==o.value,'Invincibility restoration not confirmed')
  elseif k=='wanted' then call('PLAYER','SET_MAX_WANTED_LEVEL',o.value); assert(call('PLAYER','GET_MAX_WANTED_LEVEL')==o.value,'Wanted restoration not confirmed')
  elseif k=='ragdoll' then if call('ENTITY','DOES_ENTITY_EXIST',o.ped)==true and call('PLAYER','PLAYER_PED_ID')==o.ped then call('PED','SET_PED_CAN_RAGDOLL',o.ped,o.value); assert(call('PED','CAN_PED_RAGDOLL',o.ped)==o.value,'Ragdoll restoration not confirmed') end
  elseif k=='ammo' and call('ENTITY','DOES_ENTITY_EXIST',o.ped)==true then call('WEAPON','SET_PED_INFINITE_AMMO_CLIP',o.ped,false) end
  s.original[k]=nil
 end
 local function apply(k,p,ped)
  local o=s.original[k]; assert(o and p==o.player and ped==o.ped,'Character changed; stop player toggle')
  if k=='god' then call('PLAYER','SET_PLAYER_INVINCIBLE',p,true); assert(call('PLAYER','GET_PLAYER_INVINCIBLE',p)==true,'Invincibility not confirmed')
  elseif k=='wanted' then call('PLAYER','SET_MAX_WANTED_LEVEL',0); if call('PLAYER','GET_PLAYER_WANTED_LEVEL',p)>0 then call('PLAYER','CLEAR_PLAYER_WANTED_LEVEL',p) end; assert(call('PLAYER','GET_MAX_WANTED_LEVEL')==0,'Wanted limit not confirmed')
  elseif k=='ragdoll' then call('PED','SET_PED_CAN_RAGDOLL',ped,false); assert(call('PED','CAN_PED_RAGDOLL',ped)==false,'Ragdoll state not confirmed')
  elseif k=='stamina' then call('PLAYER','RESTORE_PLAYER_STAMINA',p,1.0)
  else call('WEAPON','SET_PED_INFINITE_AMMO_CLIP',ped,true) end
 end
 function s.set(k,on)
  assert(k=='god' or k=='wanted' or k=='ammo' or k=='stamina' or k=='ragdoll','Invalid toggle')
  if not on then s.enabled[k]=false; restore(k); return end
  if s.enabled[k] then return end
  restore(k); local p,ped=ctx(); local value
  if k=='god' then value=call('PLAYER','GET_PLAYER_INVINCIBLE',p); assert(type(value)=='boolean','Invincibility baseline unavailable') elseif k=='wanted' then value=call('PLAYER','GET_MAX_WANTED_LEVEL'); assert(math.tointeger(value) and value>=0 and value<=5,'Wanted limit unavailable') elseif k=='ragdoll' then value=call('PED','CAN_PED_RAGDOLL',ped); assert(type(value)=='boolean','Ragdoll baseline unavailable') end
  s.original[k]={player=p,ped=ped,value=value,session=read('NETWORK','IS_SESSION_STARTED')}; local ok,e=pcall(apply,k,p,ped)
  if not ok then pcall(restore,k); error(e) end; s.enabled[k]=true; s.next=0
 end
 function s.stop() local errors={}; for _,k in ipairs({'god','wanted','ammo','stamina','ragdoll'}) do local ok,e=pcall(s.set,k,false); if not ok then errors[#errors+1]=tostring(e) end end; assert(#errors==0,table.concat(errors,'; ')) end
 function s.tick(now)
  if now<s.next then return end; s.next=now+150
  for _,k in ipairs({'god','wanted','ammo','stamina','ragdoll'}) do if s.enabled[k] then
   local ok,e=pcall(function() local o=s.original[k]; assert(read('NETWORK','NETWORK_IS_IN_TRANSITION')~=true and read('NETWORK','IS_SESSION_STARTED')==o.session,'Session changed'); local p,ped=ctx(); apply(k,p,ped) end)
   if not ok then s.enabled[k]=false; local restored=pcall(restore,k); note('Player '..k..' stopped: '..tostring(e)..(restored and '' or ' (restore pending)'),'error') end
  end end
 end
 function s.health() local _,p=ctx(); local h=call('ENTITY','GET_ENTITY_MAX_HEALTH',p); assert(math.tointeger(h) and h>0,'Max health unavailable'); call('ENTITY','SET_ENTITY_HEALTH',p,h,0,0) end
 function s.armour() local p,ped=ctx(); local a=call('PLAYER','GET_PLAYER_MAX_ARMOUR',p); assert(math.tointeger(a) and a>=0,'Max armour unavailable'); call('PED','SET_PED_ARMOUR',ped,a) end
 function s.clear_wanted() local p=ctx(); call('PLAYER','CLEAR_PLAYER_WANTED_LEVEL',p) end
 function s.inventory(give,one)
  local _,ped=ctx(); local okn,skip,bad=0,0,0
  for _,name in ipairs(one and {one} or weapons) do
   assert(R.ped(false)==ped,'Character changed'); local h=g_util.joaat(name)
   local ok,done=pcall(function() if call('WEAPON','IS_WEAPON_VALID',h)~=true then return false end; local owned=call('WEAPON','HAS_PED_GOT_WEAPON',ped,h,false); assert(type(owned)=='boolean','Weapon ownership unavailable'); if give then if not owned then call('WEAPON','GIVE_WEAPON_TO_PED',ped,h,250,false,false) end; assert(call('WEAPON','HAS_PED_GOT_WEAPON',ped,h,false)==true,'Weapon grant unconfirmed') elseif owned then call('WEAPON','ADD_AMMO_TO_PED',ped,h,9999) else return false end; return true end)
   if not ok then bad=bad+1 elseif done then okn=okn+1 else skip=skip+1 end
  end
  note(string.format('%d processed, %d skipped, %d failed',okn,skip,bad),bad>0 and 'warning' or 'success')
 end
 return s
end
return M
