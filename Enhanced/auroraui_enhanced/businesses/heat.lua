local A=require('auroraui_enhanced.heists.runtime_api')
local Registry=require('auroraui_enhanced.native_registry')
local Trace=require('auroraui_enhanced.mission_trace')
local M={}
local defs={['Hands On Car Wash']={24924,'SB_CAR_WASH_OWNED',1},['Smoke on the Water']={24925,'SB_WEED_SHOP_OWNED',3},['Higgins Helitours']={24926,'SB_HELI_TOURS_OWNED',2}}
function M.supported(name) return defs[name]~=nil end
function M.clear(name)
 local d=assert(defs[name],'Property has no supported heat value')
 A.ready(false)
 local slot=A.getstat('MPPLY_LAST_MP_CHAR'); assert(slot==0 or slot==1,'Character slot unavailable')
 assert(A.getstat('MPX_'..d[2])>0,'Property not owned')
 local get=STATS.GET_PACKED_STAT_INT or STATS.GET_PACKED_STAT_INT_CODE or Registry.STATS.GET_PACKED_STAT_INT_CODE
 local set=STATS.SET_PACKED_STAT_INT or STATS.SET_PACKED_STAT_INT_CODE or Registry.STATS.SET_PACKED_STAT_INT_CODE
 local before=get(d[1],slot); assert(type(before)=='number' and before>=0 and before<=100,'Heat unavailable')
 assert(A.getstat('MPPLY_LAST_MP_CHAR')==slot,'Character changed')
 if before~=0 then assert(set(d[1],0,slot)~=false,'Heat write rejected') end
 assert(get(d[1],slot)==0,'Heat readback mismatch')
 local live=false
 local ok=pcall(function()
  local pid=PLAYER.PLAYER_ID(); assert(math.tointeger(pid) and pid>=0 and pid<32)
  local base=1882797+1+pid*321+158+27+11
  assert(A.global_read(base)==4,'Live heat array unavailable')
  local index=base+1+d[3]; local old=A.global_read(index); assert(old>=0 and old<=100)
  if old~=0 then A.global_write(index,0) end
  live=A.global_read(index)==0
 end)
 Trace.event('PROPERTY HEAT CLEAR',name..' | packed='..d[1]..' previous='..before..' saved=0 live='..tostring(ok and live))
 return name..': heat cleared (saved)'..(ok and live and '; live updated' or '; reopen property if display is stale')
end
return M
