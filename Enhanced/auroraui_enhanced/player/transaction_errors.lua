 
local M={}
local A=require('auroraui_enhanced.heists.runtime_api')
local flags={4516981,4516982,4516983}
local function stable()
 if not (g_util and g_util.is_enhanced_version and g_util.is_enhanced_version()==true) then return false end
 if not A.online() then return false end
 local transition=A.binding('NETWORK','NETWORK_IS_IN_TRANSITION',NETWORK and NETWORK.NETWORK_IS_IN_TRANSITION,true)
 local switching=A.binding('STREAMING','IS_PLAYER_SWITCH_IN_PROGRESS',STREAMING and STREAMING.IS_PLAYER_SWITCH_IN_PROGRESS,true)
 if not transition or transition()~=false or not switching or switching()~=false then return false end
 return A.threads('maintransition')==0 and (A.threads('freemode') or 0)>0
end
function M.new(note)
 local s={enabled=false,status='Off',next=0}
 function s.stop() s.enabled=false; s.status='Off'; s.next=0 end
 function s.set(v)
  if not v then s.stop(); return end
  assert(g_util and g_util.is_enhanced_version and g_util.is_enhanced_version()==true,'Enhanced only')
  s.enabled=true; s.status='Waiting for stable session'; s.next=0
 end
 function s.tick(now)
  if not s.enabled or type(now)~='number' or now<s.next then return end
  s.next=now+500
  local ok,err=pcall(function()
   if not stable() then s.status='Paused: session unavailable'; s.next=now+1000; return end
   for _,flag in ipairs(flags) do A.global_write(flag,0) end
   s.status='Active: local errors only'
  end)
  if not ok then s.stop(); s.status='Stopped: error'; pcall(note,'Transaction error toggle stopped: '..tostring(err),'warning') end
 end
 return s
end
return M
