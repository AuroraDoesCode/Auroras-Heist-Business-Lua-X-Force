 
local N=require('auroraui_enhanced.expansion.native')
local M={}
local flags={interior=427,bike=424,lockpick=426}
 
 
local reset_flags={headprops=337,action_mode=200}
function M.new(r,note)
 local s={flags={},original={},reset={},heal=false,heal_rate=5,next=0}
 local function context() assert(not r.character.pending,'Character changing');return N.ped() end
 local function restore(k)
  local a=s.original[k]; if not a then return end
  if N.read('ENTITY.DOES_ENTITY_EXIST',a.p)==true and N.read('ENTITY.GET_ENTITY_MODEL',a.p)==a.model and N.read('PED.GET_PED_CONFIG_FLAG',a.p,flags[k],true)==true then N.call('PED.SET_PED_CONFIG_FLAG',a.p,flags[k],a.value) end
  s.original[k]=nil
 end
 function s.set(k,on)
  assert(flags[k],'Unknown flag');if not on then s.flags[k]=false;restore(k);return end
  local p=context();if s.flags[k] then return end
  local v=N.call('PED.GET_PED_CONFIG_FLAG',p,flags[k],true);assert(type(v)=='boolean','Flag unavailable');s.original[k]={p=p,model=N.call('ENTITY.GET_ENTITY_MODEL',p),value=v};N.call('PED.SET_PED_CONFIG_FLAG',p,flags[k],true);s.flags[k]=true
 end
 function s.set_reset(k,on)
  assert(reset_flags[k],'Unknown reset preference')
  if not on then s.reset[k]=nil;return end
  local p=context();local model=N.call('ENTITY.GET_ENTITY_MODEL',p)
  N.call('PED.SET_PED_RESET_FLAG',p,reset_flags[k],true)
  s.reset[k]={p=p,model=model}
 end
 function s.set_heal(on) if on then context() end;s.heal=on end
 function s.stop() s.heal=false;s.reset={}; local errors={};for k in pairs(flags) do s.flags[k]=false;local ok,e=pcall(restore,k);if not ok then errors[#errors+1]=tostring(e) end end;s.heal_identity=nil;assert(#errors==0,table.concat(errors,'; ')) end
 function s.tick(now)
  if next(s.reset) then
   local ok,p=pcall(context)
   local model=ok and N.read('ENTITY.GET_ENTITY_MODEL',p) or nil
   for k,a in pairs(s.reset) do
    if not ok or a.p~=p or model~=a.model then s.reset[k]=nil
    else N.call('PED.SET_PED_RESET_FLAG',p,reset_flags[k],true) end
   end
  end
  if now<s.next then return end;s.next=now+1000
  if not (s.heal or s.flags.interior or s.flags.bike or s.flags.lockpick) then s.heal_identity=nil;return end
  local ok,p=pcall(context);if not ok then s.stop();return end
  local model=N.call('ENTITY.GET_ENTITY_MODEL',p)
  for k,on in pairs(s.flags) do if on then local a=s.original[k];if a.p~=p or a.model~=model then s.set(k,false) else N.call('PED.SET_PED_CONFIG_FLAG',p,flags[k],true) end end end
  if s.heal then
   local a=s.heal_identity;if a and (a.p~=p or a.model~=model) then s.heal=false;s.heal_identity=nil;return end;s.heal_identity={p=p,model=model}
   local h,max=N.call('ENTITY.GET_ENTITY_HEALTH',p),N.call('ENTITY.GET_ENTITY_MAX_HEALTH',p);if math.tointeger(h) and math.tointeger(max) and h>0 and max>=h and max<=10000 and h<max then N.call('ENTITY.SET_ENTITY_HEALTH',p,math.min(max,h+s.heal_rate),0,0) end
  end
 end
 function s.hands() context();r.start('A',{'Hands up','mp_missheist_countrybank@lift_hands','lift_hands_in_air_outro','Utility',4.0,-4.0,-1,49}) end
 function s.crouch() context();r.start('W',{'Crouching','move_ped_crouched'}) end
 return s
end
return M
