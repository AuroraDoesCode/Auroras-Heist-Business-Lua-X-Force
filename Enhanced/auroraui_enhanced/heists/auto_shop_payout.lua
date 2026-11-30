 
local A=require('auroraui_enhanced.heists.runtime_api')
local trace=require('auroraui_enhanced.mission_trace')
local M={amounts={100000,200000,300000,500000,750000,1000000,1500000,2000000}}
function M.new(ready,contract_name,redraw,note)
 local self={hold=nil,hold_mode=true}; local saved={}
 local function read(hash)
  local n=assert(math.tointeger(assert(g_tunables and g_tunables.get_int,'Tunable getter unavailable')(hash)), 'Payout unavailable')
  return n
 end
 local function write(hash,v)
  assert(assert(g_tunables and g_tunables.set_int,'Tunable setter unavailable')(hash,v)~=false,'Payout write rejected')
  assert(read(hash)==v,'Payout readback mismatch')
 end
 local function current()
  local id=assert(math.tointeger(A.getstat('MPX_TUNER_CURRENT')),'Contract unavailable')
  assert(id>=0 and id<=7,'No valid current Auto Shop contract')
  local name='TUNER_ROBBERY_LEADER_CASH_REWARD'..id
  local hash=A.hash(name); local v=read(hash); assert(v>=0,'Invalid payout')
  return {id=id,hash=hash,name=name,contract=contract_name(id),value=v}
 end
 local function restore(hash)
  local e=saved[hash]; if not e then return false end
  local v=read(hash)
  if v==e.forced and v~=e.original then write(hash,e.original)
  elseif v~=e.original then trace.event('AUTO SHOP PAYOUT RESTORE SKIP','External change: '..tostring(hash)) end
  saved[hash]=nil; return true
 end
 function self.stop(reason)
  local h=self.hold;self.hold=nil
  if h then restore(h.hash);trace.event('AUTO SHOP PAYOUT HOLD STOP',reason or 'Stopped') end
  return h and ('Payout hold stopped: '..(reason or 'Stopped')) or 'Payout hold idle'
 end
 function self.restore_all()
  local errors={};self.hold=nil;local count=0
  for hash in pairs(saved) do local ok,e=pcall(restore,hash);if ok then count=count+1 else errors[#errors+1]=tostring(e) end end
  assert(#errors==0,table.concat(errors,'; '));return 'Restored or released '..count..' tracked payout(s)'
 end
 function self.inspect()
  ready(nil);local f=current()
  local fee; if g_tunables and type(g_tunables.get_float)=='function' then local ok,v=pcall(g_tunables.get_float,A.hash('TUNER_ROBBERY_CONTACT_FEE'));if ok then fee=v end end
  trace.event('AUTO SHOP PAYOUT READ',f.contract..' | '..f.name..' | '..f.value..' | contact fee: '..tostring(fee))
  return f.contract..': $'..f.value..' | contact fee: '..tostring(fee or 'Unavailable')
 end
 function self.status()
  local h=self.hold;if not h then return 'Payout hold idle' end
  return h.contract..' | '..(h.seen and 'Active' or 'Waiting for finale')..' | $'..read(h.hash)..' | Reapplied: '..h.reapplied
 end
 function self.apply(amount,hold_mode)
  ready(nil); assert(math.tointeger(amount) and amount>0,'Choose a payout amount')
  self.stop('new payout requested');local f=current();local slot=A.getstat('MPPLY_LAST_MP_CHAR');assert(slot==0 or slot==1,'Invalid character slot')
  local prev=saved[f.hash];local e=prev or {original=f.value};local prior_forced=e.forced
  e.forced=amount;saved[f.hash]=e
  local ok,err=pcall(write,f.hash,amount)
  if not ok then
   local restored=pcall(write,f.hash,f.value)
   if restored then if not prev then saved[f.hash]=nil else e.forced=prior_forced end end
   error(err,0)
  end
  local good,board=pcall(redraw,false)
  trace.event('AUTO SHOP PAYOUT APPLIED',f.contract..' | readback verified | board='..tostring(good and board or 'unavailable'))
  if hold_mode then local now=A.now();self.hold={id=f.id,hash=f.hash,contract=f.contract,amount=amount,slot=slot,armed=now,last_ready=now,next=now,seen=false,unknown=0,missing=0,reapplied=0} end
  return f.contract..' payout readback: $'..amount..(hold_mode and ' | Hold armed' or ' | Hold off')..'; actual reward unverified'
 end
 function self.tick(now)
  local h=self.hold;if not h or now<h.next then return end;h.next=now+1000
  if not A.online() then if now-h.last_ready>15000 then self.stop('session unavailable') end;return end
  if A.transition() or (STREAMING and type(STREAMING.IS_PLAYER_SWITCH_IN_PROGRESS)=='function' and STREAMING.IS_PLAYER_SWITCH_IN_PROGRESS()) then if now-h.last_ready>60000 then self.stop('transition timeout') end;return end
  h.last_ready=now
  if A.getstat('MPPLY_LAST_MP_CHAR')~=h.slot then self.stop('character changed');return end
  local id=A.getstat('MPX_TUNER_CURRENT');if math.tointeger(id) and id>=0 and id<=7 and id~=h.id then self.stop('contract changed');return end
  local n=A.threads('fm_mission_controller_2020')
  if type(n)~='number' or n<0 then h.unknown=h.unknown+1;if h.unknown>=3 then self.stop('controller query unavailable') end;return end
  h.unknown=0
  local f=A.binding('NETWORK','NETWORK_IS_ACTIVITY_SESSION',NETWORK and NETWORK.NETWORK_IS_ACTIVITY_SESSION,true)
  local activity=f and f()
  if n==0 or activity==false then
   if h.seen then h.missing=h.missing+1;if h.missing>=2 then self.stop('mission unloaded') end
   elseif now-h.armed>=300000 then self.stop('launch timeout') end;return
  end
  h.missing=0
  if not h.seen then h.seen=true;trace.event('AUTO SHOP PAYOUT HOLD ACTIVE',h.contract) end
  if read(h.hash)~=h.amount then write(h.hash,h.amount);h.reapplied=h.reapplied+1;trace.detail('AUTO SHOP PAYOUT HOLD REAPPLIED',h.contract..' | '..h.reapplied) end
 end
 return self
end
return M
