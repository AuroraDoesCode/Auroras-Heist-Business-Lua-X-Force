 
local A=require('auroraui_enhanced.heists.runtime_api')
local M={}
local names={[0]="Document Forgery",[1]="Weed Farm",[2]="Counterfeit Cash",[3]="Meth Lab",[4]="Cocaine Lockup",[5]="Bunker",[6]="Acid Lab"}
local types={3,1,4,2,0,3,1,4,2,0,3,1,4,2,0,3,1,4,2,0}
local function stat(name) return assert(math.tointeger(A.getstat('MPX_'..name)), 'Stat unavailable: '..name) end
local function flag(fn)
 if type(fn)~='function' then return nil end
 local ok,v=pcall(fn); if ok then if v==true or v==1 then return true elseif v==false or v==0 then return false end end
end
function M.ready()
 assert(g_util.is_enhanced_version(),'Enhanced only')
 local started=flag(NETWORK and NETWORK.IS_SESSION_STARTED)
 if started==nil then started=flag(NETWORK and NETWORK.NETWORK_IS_SESSION_STARTED) end
 assert(started==true,'Online session required')
 assert(flag(NETWORK and NETWORK.NETWORK_IS_IN_TRANSITION)~=true,'Session transition in progress')
 assert(flag(STREAMING and STREAMING.IS_PLAYER_SWITCH_IN_PROGRESS)~=true,'Character switch in progress')
 assert(flag(NETWORK and NETWORK.NETWORK_IS_ACTIVITY_SESSION)~=true,'Freemode required')
 assert(not A.active('maintransition'),'Session transition in progress')
 local c=STATS.STAT_GET_INT(A.hash('MPPLY_LAST_MP_CHAR')); assert(c==0 or c==1,'Character unavailable'); return c
end
function M.stat(name) return stat(name) end
function M.new(kind,capacity)
 local F={}
 local function resolve()
  if kind==5 then assert(stat('PROP_FAC_SLOT5')>0,'Bunker not owned'); return 5
  elseif kind==6 then assert(stat('XM22_LAB_OWNED')~=0,'Acid Lab not owned'); return 6 end
  for slot=0,4 do if types[stat('FACTORYSLOT'..slot)]==kind then return slot end end
  error('MC business not owned')
 end
 local function owned_slot()
  local char=M.ready()
  local slot=resolve(); assert(stat('FACTORYSETUP'..slot)==1,'Factory not set up (slot '..slot..')')
  return slot,char
 end
 local function snapshot()
  local slot,char=owned_slot()
  if kind==6 then assert(A.threads('fm_content_acid_lab_source')==0 and A.threads('fm_content_acid_lab_sell')==0,'Wait until the Acid Lab mission ends') end
  local stock,supplies=stat('PRODTOTALFORFACTORY'..slot),stat('MATTOTALFORFACTORY'..slot)
  assert(stock>=0 and supplies>=0 and supplies<=100,
   string.format('%s (slot %d): stock=%d, supplies=%d; invalid factory values',names[kind] or 'Factory',slot,stock,supplies))
  assert(M.ready()==char and resolve()==slot,'Character or factory changed')
  return slot,stock,supplies,char
 end
 function F.supply()
  local slot,_,supplies=snapshot(); assert(supplies<100,'Supplies full')
  local idx=1673820+slot+1
  if A.global_read(idx)==1 then return 'Supply request already pending' end
  assert(A.global_read(idx)==0,'Unexpected supply request state')
  A.global_write(idx,1); return 'Supply request sent; check in-game delivery'
 end
 function F.produce()
  local slot,stock,supplies=snapshot(); assert(stock<capacity,'Stock full'); assert(supplies>0,'No supplies')
  local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable'); assert(pid>=0 and pid<32,'Player unavailable')
  local idx=1845347+1+pid*884+260+205+1+slot*13+9
  assert(A.global_read(idx)>=1000,'Production timer inactive')
  A.global_write(idx,100); return 'Production timer updated; check stock after refresh'
 end
  
 function F.identity()
  local slot,char=owned_slot()
  local property=kind==5 and stat('PROP_FAC_SLOT5') or kind==6 and stat('XM22_LAB_OWNED') or stat('FACTORYSLOT'..slot)
  local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable');assert(pid>=0 and pid<32,'Player unavailable')
  return {char=char,slot=slot,property=property,pid=pid}
 end
 local function verified_snapshot(identity)
  local slot,stock,supplies,char=snapshot()
  local property=kind==5 and stat('PROP_FAC_SLOT5') or kind==6 and stat('XM22_LAB_OWNED') or stat('FACTORYSLOT'..slot)
  local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable')
  assert(identity and char==identity.char and slot==identity.slot and property==identity.property and pid==identity.pid,'Character or factory changed')
  return slot,stock,supplies,pid
 end
 function F.bar_snapshot(identity)
  local slot,stock,supplies,pid=verified_snapshot(identity)
  return stock,supplies,capacity
 end
 function F.auto_step(action,threshold,identity)
  local slot,stock,supplies,pid=verified_snapshot(identity)
  if stock>=capacity then return 'Stock full' end
  if action=='supply' then
   if supplies>threshold then return 'Above resupply threshold' end
   return F.supply()
  elseif action=='production' then
   if supplies==0 then return 'Waiting for supplies' end
   local idx=1845347+1+pid*884+260+205+1+slot*13+9
   if A.global_read(idx)<1000 then return 'Waiting for production timer' end
   return F.produce()
  end
  error('Unknown job')
 end
 return F
end
return M
