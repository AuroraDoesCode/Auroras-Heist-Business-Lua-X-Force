 
local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local M={}
local defs={
 ['MC Clubhouse']={'PROP_CLUBHOUSE','BIKER_BAR_RESUPPLY_CASH',false,'BIKER_PASSIVE_INCOME_BAG_LIMIT',394},
 ['Arcade']={'ARCADE_OWNED','ARCADE_SAFE_CASH_VALUE','ARCADE_PAY_TIME_LEFT','MAXARCADESAFESTORAGE',444},
 ['Agency']={'FIXER_HQ_OWNED','FIXER_SAFE_CASH_VALUE','FIXER_PASSIVE_PAY_TIME_LEFT','MAXFIXERHQSAFESTORAGE',521},
 ['Bail Office']={'BAIL_OFFICE_OWNED','BAIL_SAFE_CASH_VALUE',false,-1736487760,534},
 ['Garment Factory']={'HACKER_DEN_OWNED','HDEN24_SAFE_CASH_VALUE','HDEN24_PAY_TIME_LEFT',-792265290,546},
 ['Salvage Yard']={'SALVAGE_YARD_OWNED','SALVAGE_SAFE_CASH_VALUE','SALVAGE_PAY_TIME_LEFT',1839510301,510},
 ['Nightclub']={'NIGHTCLUB_OWNED','CLUB_SAFE_CASH_VALUE','CLUB_PAY_TIME_LEFT','NIGHTCLUBMAXSAFEVALUE',364+5},
 ['Hands On Car Wash']={'SB_CAR_WASH_OWNED','CWASH_SAFE_CASH_VALUE','CWASH_PAY_TIME_LEFT','TYCOON_CAR_WASH_SAFE_MAX_STORAGE_AMOUNT',false}}
local jobs,observations={},{}; local last_clock
local arcade_pending,arcade_status,arcade_fill=nil,"Off",nil
local trace=require('auroraui_enhanced.mission_trace')
local delays={250,1000,3000}
local arcade_interval=5000
local bail_pending,bail_fill,bail_status=nil,nil,"Off"
local bail_interval=5000
local BAIL="Bail Office"
function M.supported(name) return defs[name]~=nil end
local function snapshot(name)
 local d=assert(defs[name],'Unsupported safe'); local char=F.ready(); local property=F.stat(d[1]);assert(property>0,'Property not owned')
 local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable');assert(pid>=0 and pid<32,'Invalid player')
 local key=d[4];if name=='Salvage Yard' and F.stat('SALVAGE_YARD_WALL_SAFE')==1 then key=594814186 end
 local cap=assert(math.tointeger(g_tunables.get_int(type(key)=='string' and A.hash(key) or key)),'Capacity unavailable');assert(cap>0 and cap<=10000000,'Invalid safe capacity')
 if name=='MC Clubhouse' then assert(A.global_read(262145+32127)==cap,'Clubhouse capacity tunable mismatch') end
 if name=='Arcade' then assert(A.global_read(262145+28878)==cap,'Arcade capacity tunable mismatch') end
 if name==BAIL then assert(A.global_read(262145+36200)==cap,'Bail Office capacity tunable mismatch') end
 local cash=F.stat(d[2]);assert(cash>=0 and cash<=cap,'Invalid safe balance')
 return {char=char,property=property,pid=pid,cap=cap,cash=cash}
end
local function same(a,b) return a.char==b.char and a.pid==b.pid and a.property==b.property end
 
local function arcade_live(s)
 return A.global_read(1845347+1+s.pid*884+260+439+5)
end
local function arcade_idle(s)
 assert(A.threads('freemode')==1,'Arcade freemode controller unavailable')
 local setup=A.global_read(1845347+1+s.pid*884+260+439+1)
 assert((setup & 4)~=0,'Arcade setup not complete')
 return A.global_read(2708947)==0 and A.global_read(2708952)==0 and A.global_read(2708953)==0
end
local function arcade_event(message) trace.event('ARCADE SAFE',message) end
local function arcade_cycle(s)
 if arcade_pending then return 'Income cycle already pending' end
 assert(arcade_live(s)==s.cash,'Arcade saved and live balances differ; wait for sync')
 if s.cash==s.cap then arcade_status='Safe full';return arcade_status end
 assert(arcade_idle(s),'Arcade income or collection already pending')
 local timer=F.stat('ARCADE_PAY_TIME_LEFT')
 assert(timer>0 and timer<=2880000,'Arcade income timer not initialized')
 local t=A.now();assert(type(t)=='number' and t==t and math.abs(t)<math.huge,'Clock unavailable')
 local check=snapshot('Arcade')
 assert(same(s,check) and check.cash==s.cash and check.cap==s.cap and arcade_live(check)==s.cash and arcade_idle(check),'Arcade state changed')
 arcade_event('REQUEST | balance='..s.cash..' | capacity='..s.cap..' | timer='..timer)
  
 if timer>100 then A.setstat('MPX_ARCADE_PAY_TIME_LEFT',100) end
 arcade_pending={id=s,started=t,next=t+1000}
 arcade_status='Waiting for normal arcade income';return arcade_status
end
local function arcade_stop(reason)
 arcade_pending=nil;arcade_fill=nil;arcade_status=reason
 local j=jobs.Arcade;if j then j.enabled=false;j.last=reason end
 arcade_event(reason)
end
local function arcade_tick(now)
 if arcade_pending and now>=arcade_pending.next then
  local p=arcade_pending;p.next=now+1000
  local ok,done=pcall(function()
   local s=snapshot('Arcade');assert(same(s,p.id) and s.cap==p.id.cap,'Arcade identity or capacity changed')
   assert(A.threads('freemode')==1,'Arcade controller stopped')
   local live=arcade_live(s)
   assert(s.cash>=p.id.cash and live>=p.id.cash,'Arcade safe collected during request')
   if s.cash>p.id.cash and live==s.cash and arcade_idle(s) then
    arcade_status='Income confirmed: '..s.cash..' / '..s.cap
    arcade_event('CONFIRMED | before='..p.id.cash..' | after='..s.cash..' | elapsed_ms='..math.floor(now-p.started))
    return true
   end
   if now-p.started>=45000 then error('No confirmed income within 45s; check setup or transaction state (saved='..s.cash..', live='..live..', timer='..F.stat('ARCADE_PAY_TIME_LEFT')..')') end
   return false
  end)
  if not ok then arcade_stop('Stopped: '..tostring(done));return end
  if done then
   arcade_pending=nil
    
   if jobs.Arcade and jobs.Arcade.enabled then jobs.Arcade.next=now+arcade_interval end
   if arcade_fill then
    arcade_fill.next=now+arcade_interval
    local ok,s=pcall(snapshot,'Arcade')
    if not ok then arcade_stop('Stopped: '..tostring(s));return end
    arcade_fill.last_cash=s.cash
    if s.cash==s.cap then arcade_fill=nil;arcade_status='Safe full; confirmed';arcade_event(arcade_status);return end
   end
  end
 end
 if arcade_fill then
  local f=arcade_fill
  if arcade_pending or now<f.next then return end
  local ok,v=pcall(function()
   local s=snapshot('Arcade');assert(same(s,f.id) and s.cap==f.id.cap,'Arcade identity or capacity changed')
   if s.cash==s.cap then arcade_fill=nil;return 'Safe full; confirmed' end
   assert(s.cash>=f.last_cash,'Arcade safe collected during fill')
   assert(f.cycles<100,'Arcade fill cycle limit reached')
   if not arcade_idle(s) then f.wait=f.wait or now;assert(now-f.wait<45000,'Arcade transaction busy for 45s');f.next=now+1000;return 'Waiting for arcade transaction' end
   f.wait=nil
   local result=arcade_cycle(s);f.cycles=f.cycles+1;f.last_cash=s.cash;f.next=now+arcade_interval;return result
  end)
  if not ok then arcade_stop('Stopped: '..tostring(v)) else arcade_status=v end
  return
 end
 local j=jobs.Arcade
 if not j or not j.enabled or arcade_pending or now<j.next then return end
 j.next=now+arcade_interval
 local ok,v=pcall(function()
  local s=snapshot('Arcade');assert(same(s,j.id) and s.cap==j.id.cap,'Arcade identity or capacity changed')
  if s.cash==s.cap then return 'Safe full; waiting for collection' end
  if not arcade_idle(s) then return 'Waiting for arcade transaction' end
  return arcade_cycle(s)
 end)
 if not ok then arcade_stop('Stopped: '..tostring(v));return end
 j.last=v;arcade_status=v
end
 
 
local function bail_live(s) return A.global_read(1845347+1+s.pid*884+260+532+2) end
local function bail_event(m) trace.event('BAIL SAFE',m) end
local function bail_state(s)
 assert(A.threads('freemode')==1,'Bail Office freemode controller unavailable')
 local base=1845347+1+s.pid*884+260+532
 assert(A.global_read(base)==s.property,'Bail Office live property not synchronized')
 local flags=A.global_read(base+1)
 assert((flags & 32)~=0,'Bail Office setup not complete')
 assert((flags & 3)~=0,'Purchase a Bail Enforcement Agent first')
 local f1,f2=A.global_read(1951218+12),A.global_read(1951218+13)
 if A.global_read(1951218+773)~=0 or A.global_read(2708974)~=0 or A.global_read(2708979)~=0 or A.global_read(2708980)~=0 or (f1 & (1<<30))~=0 or (f2 & (1<<14))~=0 then return nil,'Waiting for Bail Office income/collection' end
  
 if (flags & 1)~=0 and (flags & (1<<7))==0 then return {index=1951218+12,old=f1,mask=1<<30,agent=1} end
 if (flags & 2)~=0 and (flags & (1<<8))==0 then return {index=1951218+13,old=f2,mask=1<<14,agent=2} end
 return nil,'Waiting for assigned agents to return'
end
local function bail_cycle(s)
 if bail_pending then return 'Bail Office income already pending' end
 if s.cash==s.cap then return 'Safe full' end
 assert(bail_live(s)==s.cash,'Bail Office saved and live balances differ')
 local a,reason=bail_state(s);if not a then return reason end
 local check=snapshot(BAIL);assert(same(s,check) and check.cash==s.cash and check.cap==s.cap and bail_live(check)==s.cash,'Bail Office state changed')
 local b,why=bail_state(check);if not b then return why end
 assert(a.index==b.index and a.old==b.old and a.mask==b.mask,'Bail Office request state changed')
 local t=A.now();assert(type(t)=='number' and t==t and math.abs(t)<math.huge,'Clock unavailable')
 local value=(b.old | b.mask) & 0xffffffff;if value>=0x80000000 then value=value-0x100000000 end
 bail_event('REQUEST | agent='..b.agent..' | balance='..s.cash..' | capacity='..s.cap)
  
 A.global_write(b.index,value)
 bail_pending={id=s,started=t,next=t+1000,index=b.index,mask=b.mask}
 return 'Waiting for normal Bail Office income'
end
local function bail_stop(reason)
 bail_pending=nil;bail_fill=nil;bail_status=reason
 local j=jobs[BAIL];if j then j.enabled=false;j.last=reason end
 bail_event(reason)
end
local function bail_tick(now)
 if bail_pending and now>=bail_pending.next then
  local p=bail_pending;p.next=now+1000
  local ok,done=pcall(function()
   local s=snapshot(BAIL);assert(same(s,p.id) and s.cap==p.id.cap,'Bail Office identity or capacity changed')
   assert(A.threads('freemode')==1,'Bail Office controller stopped')
   local live=bail_live(s)
   assert(s.cash>=p.id.cash and live>=p.id.cash,'Bail Office safe collected during request')
   if s.cash>p.id.cash and live==s.cash and (A.global_read(p.index)&p.mask)==0 and A.global_read(2708974)==0 and A.global_read(2708979)==0 and A.global_read(2708980)==0 then
    bail_status='Income confirmed: '..s.cash..' / '..s.cap
    bail_event('CONFIRMED | before='..p.id.cash..' | after='..s.cash..' | elapsed_ms='..math.floor(now-p.started))
    return true
   end
   if now-p.started>=45000 then error('No confirmed Bail Office income within 45s (saved='..s.cash..', live='..live..', busy='..A.global_read(2708974)..')') end
   return false
  end)
  if not ok then bail_stop('Stopped: '..tostring(done));return end
  if done then
   bail_pending=nil
   if jobs[BAIL] and jobs[BAIL].enabled then jobs[BAIL].next=now+bail_interval end
   if bail_fill then bail_fill.next=now+bail_interval end
  end
 end
 if bail_pending then return end
 local f=bail_fill or jobs[BAIL]
 if not f or (not bail_fill and not f.enabled) or now<f.next then return end
 f.next=now+bail_interval
 local ok,v=pcall(function()
  local s=snapshot(BAIL);assert(same(s,f.id) and s.cap==f.id.cap,'Bail Office identity or capacity changed')
  if s.cash==s.cap then bail_fill=nil;return 'Safe full; waiting for collection' end
  if bail_fill then assert(f.cycles<100,'Bail Office fill cycle limit reached') end
  local result=bail_cycle(s)
  if bail_pending and bail_fill then f.cycles=f.cycles+1 end
  if bail_fill and not bail_pending then f.wait=f.wait or now;assert(now-f.wait<45000,'Bail Office income unavailable for 45s') else f.wait=nil end
  return result
 end)
 if not ok then bail_stop('Stopped: '..tostring(v)) else bail_status=v;f.last=v end
end
function M.fill_bail()
 local s=snapshot(BAIL);if s.cash==s.cap then return 'Safe full' end
 if bail_fill then return 'Full safe request already active' end
 assert(not bail_pending,'Income cycle already pending; wait for confirmation')
 local result=bail_cycle(s)
 bail_fill={id=s,cycles=bail_pending and 1 or 0,next=A.now()+bail_interval}
 bail_status=result;return result..'; continuing until full'
end
function M.bail_filling() return bail_fill~=nil end
function M.cancel_bail_fill() bail_fill=nil;bail_status='Fill cancelled; issued cycle may still complete';return bail_status end
 
 
 
local NC='Nightclub'
local nc_pending,nc_status,nc_backup=nil,'Idle',nil
local nc_afk=nil
local NC_AFK_DELAY,NC_AFK_MAX=5000,250000
local NC_REQUEST,NC_COLLECT,NC_INCOME,NC_DONE=2708943,2708944,2708939,2708945
local function nc_event(message) trace.event('NIGHTCLUB SAFE',message) end
local function nc_state()
 local s=snapshot(NC)
 assert(A.threads('freemode')==1,'Nightclub freemode controller unavailable')
 local base=1845347+1+s.pid*884+260+364
 assert(A.global_read(base)==s.property,'Nightclub live property not synchronized')
 s.live=A.global_read(base+5)
 assert(s.live>=0 and s.live<=s.cap,'Invalid live safe balance')
 s.request=A.global_read(NC_REQUEST);s.collect=A.global_read(NC_COLLECT)
 s.income=A.global_read(NC_INCOME);s.done=A.global_read(NC_DONE)
 s.idle=s.request==0 and s.collect==0 and s.income==0
 return s
end
local function nc_log(s)
 return 'saved='..s.cash..' | live='..s.live..' | request='..s.request..' | collect='..s.collect..' | income='..s.income..' | done='..s.done
end
local function nc_clock()
 local t=A.now();assert(type(t)=='number' and t==t and math.abs(t)<math.huge,'Clock unavailable');return t
end
local function nc_restore()
 if not nc_backup then return true end
 local ok,e=pcall(nc_backup.restore_all)
 if ok then nc_backup=nil;nc_event('Temporary income tiers restored');return true end
 nc_event('RESTORE FAILED | '..tostring(e));return false,e
end
local function nc_stop(reason)
 nc_afk=nil;nc_pending=nil
 local ok,e=nc_restore()
 nc_status=reason..(ok and '' or '; income restore failed: '..tostring(e))
 nc_event(nc_status)
 return ok
end
local function nc_begin()
 assert(not nc_afk,'Turn off AFK safe loop first')
 assert(not nc_pending,'Nightclub safe action already pending')
 assert(nc_restore(),'Restore previous income values before retrying')
 local s=nc_state();assert(s.idle,'Nightclub transaction already pending')
 M.set(NC,false);observations[NC]=nil
 return s,nc_clock()
end
local function nc_collect(s,t)
 assert(s.idle and s.cash>0 and s.live==s.cash,'Nightclub balance not synchronized for collection')
 local check=nc_state();assert(same(s,check) and check.cap==s.cap and check.cash==s.cash and check.live==s.live and check.idle,'Nightclub collection state changed')
 nc_event('COLLECT REQUEST | '..nc_log(check))
 A.global_write(NC_REQUEST,1)
 nc_pending={id=s,phase='collect',started=t,next=t+250}
 nc_status='Waiting for game collection';return nc_status
end
 
 
local function nc_fill_cycle(s,t,cycles)
 assert(s.idle and s.cash==s.live,'Nightclub balance or transaction not synchronized')
 assert(s.cash<s.cap,'Nightclub safe already full')
 assert(cycles<100,'Nightclub fill cycle limit reached')
 local timer=F.stat('CLUB_PAY_TIME_LEFT')
 assert(timer>0 and timer<=2880000,'Nightclub income timer not initialized')
 local check=nc_state();assert(same(s,check) and check.cap==s.cap and check.cash==s.cash and check.live==s.live and check.idle,'Nightclub fill state changed')
 nc_event('FILL INCOME REQUEST | '..nc_log(check)..' | timer='..timer..' | cycle='..(cycles+1))
 A.setstat('MPX_CLUB_PAY_TIME_LEFT',-1)
 nc_pending={id=s,phase='fill',started=t,next=t+250,cycles=cycles+1}
 nc_status='Waiting for income: '..s.cash..' / '..s.cap
 return nc_status
end
function M.fill_nightclub(identity)
 local s,t=nc_begin()
 if identity then assert(same(s,identity),'Safe identity changed') end
 assert(s.cash==s.live,'Nightclub saved and live balances differ; wait for sync or repair')
 if s.cash==s.cap then nc_status='Safe full; saved/live verified';return nc_status end
 local ok,result=pcall(nc_fill_cycle,s,t,0)
 if not ok then nc_stop('Fill stopped: '..tostring(result));error(result,0) end
 return result
end
function M.nightclub_filling() return nc_pending~=nil and (nc_pending.phase=='fill' or nc_pending.phase=='fill_wait') end
function M.cancel_nightclub_fill()
 assert(M.nightclub_filling(),'No Nightclub fill pending')
 nc_stop('Fill cancelled; issued income may still complete');return nc_status
end
function M.claim_nightclub()
 local s,t=nc_begin()
 if s.cash==0 and s.live==0 then nc_status='Safe already empty; use Repair if icon is stuck';return nc_status end
 assert(s.cash>0 and s.cash==s.live,'Balances differ; wait for sync or use Repair on an empty saved safe')
 return nc_collect(s,t)
end
function M.claim_status() return nc_status end
function M.repair_nightclub()
 local s,t=nc_begin()
 assert(s.cash==0,'Repair is for an empty saved safe; collect existing cash first')
 local timer=F.stat('CLUB_PAY_TIME_LEFT');assert(timer>0 and timer<=2880000,'Nightclub income timer not initialized')
  
 local get_float=assert(SCRIPT and SCRIPT.GET_GLOBAL_F,'Income multiplier reader unavailable')
 local multiplier=get_float(262145+24017)
 assert(type(multiplier)=='number' and multiplier>=0.5 and multiplier<1.5,'Income multiplier does not permit a $1 repair')
 local check=nc_state();assert(same(s,check) and check.cap==s.cap and check.cash==0 and check.live==s.live and check.idle,'Nightclub repair state changed')
 nc_backup=A.backups()
 local ok,e=pcall(function()
  for i=262145+23750,262145+23769 do nc_backup.write('i',i,1) end
  A.setstat('MPX_CLUB_PAY_TIME_LEFT',-1)
 end)
 if not ok then nc_stop('Repair stopped: '..tostring(e));error(nc_status,0) end
 nc_pending={id=s,phase='income',started=t,next=t+250}
 nc_status='Waiting for $1 income cycle';nc_event('REPAIR REQUEST | '..nc_log(check)..' | timer='..timer)
 return nc_status
end
function M.nightclub_afk_enabled() return nc_afk~=nil end
function M.set_nightclub_afk(enabled)
 if not enabled then
  if nc_afk then nc_stop('AFK safe loop off; issued action may still complete') end
  return nc_status
 end
 if nc_afk then return nc_status end
 local s,t=nc_begin()
 assert(s.cash==s.live,'Nightclub saved/live balances differ')
 assert(s.cap<=NC_AFK_MAX,'Disable extra safe capacity before using AFK loop')
 nc_afk={id=s,next=t,cycles=0}
 nc_status='AFK safe loop enabled';nc_event(nc_status);return nc_status
end
local function nc_afk_tick(now)
 local f=nc_afk
 if not f or nc_pending or now<f.next then return end
 local ok,e=pcall(function()
  local s=nc_state()
  assert(same(s,f.id) and s.cap==f.id.cap and s.cap<=NC_AFK_MAX,'Nightclub identity or capacity changed')
  if not s.idle or s.cash~=s.live then
   f.wait=f.wait or now;assert(now-f.wait<45000,'AFK safe state not synchronized within 45s')
   f.next=now+1000;nc_status='AFK: waiting for synchronized safe';return
  end
  f.wait=nil
  if s.cash==s.cap then nc_collect(s,now) else nc_fill_cycle(s,now,0) end
 end)
 if not ok then nc_stop('AFK stopped: '..tostring(e)) end
end
local function nc_afk_complete(now,message)
 if nc_afk then
  nc_pending=nil;nc_afk.next=now+NC_AFK_DELAY;nc_status=message..'; AFK next check in 5s';nc_event(nc_status)
 else nc_stop(message) end
end
local function nc_tick(now)
 if not nc_pending then return end
 local p=nc_pending;if now<p.next then return end;p.next=now+250
 local ok,e=pcall(function()
  local s=nc_state();assert(same(s,p.id) and s.cap==p.id.cap,'Nightclub identity or capacity changed')
  nc_event('OBSERVE | '..p.phase..' | '..nc_log(s))
  if p.phase=='income' then
    
   if s.income~=0 or s.cash>0 then assert(nc_restore(),'Income tier restore failed') end
   assert(s.cash<=1,'Unexpected income amount; not collecting automatically')
   if s.cash==1 and s.live==1 and s.idle then
    assert(nc_restore(),'Income tier restore failed');nc_collect(s,now);return
   end
  elseif p.phase=='fill' then
   assert(s.cash>=p.id.cash and s.live>=p.id.cash,'Nightclub safe collected during fill')
   if s.cash>p.id.cash and s.cash==s.live and s.idle then
    nc_event('FILL INCOME CONFIRMED | '..nc_log(s))
    if s.cash==s.cap then nc_afk_complete(now,'Safe full; saved/live verified');return end
    nc_pending={id=s,phase='fill_wait',started=now,next=now+5000,cycles=p.cycles}
    nc_status='Income confirmed: '..s.cash..' / '..s.cap;return
   end
  elseif p.phase=='fill_wait' then
   assert(s.cash>=p.id.cash and s.live>=p.id.cash,'Nightclub safe collected during fill')
   if s.cash==s.live and s.idle then
    if s.cash==s.cap then nc_afk_complete(now,'Safe full; saved/live verified');return end
    nc_fill_cycle(s,now,p.cycles);return
   end
  elseif p.phase=='collect' then
   if s.cash==0 and s.live==0 and s.idle then
    nc_afk_complete(now,'Safe empty; saved/live balances verified');return
   end
  end
  assert(now-p.started<45000,'No confirmed '..p.phase..' within 45s ('..nc_log(s)..')')
 end)
 if not ok then nc_stop('Stopped: '..tostring(e)) end
end
 
function M.reset_nightclub()
 assert(not nc_afk and not nc_pending and not nc_backup,'Nightclub safe action pending or cleanup required')
 local char=F.ready();assert(char==0 or char==1,'Invalid character slot')
 local prefix='MP'..char..'_'
 local property=A.getstat(prefix..'NIGHTCLUB_OWNED')
 assert(math.tointeger(property) and property>0,'Nightclub not owned')
 local stat=prefix..'CLUB_SAFE_CASH_VALUE'
 local before=assert(math.tointeger(A.getstat(stat)),'Safe balance unavailable')
 assert(F.ready()==char and A.getstat(prefix..'NIGHTCLUB_OWNED')==property,'Safe identity changed')
 M.set('Nightclub',false);observations.Nightclub=nil
 trace.event('NIGHTCLUB SAFE RESET','slot='..char..' | before='..before..' | requested=0')
 if before~=0 then A.setstat(stat,0) end
 assert(A.getstat(stat)==0,'Nightclub safe reset readback mismatch')
 trace.event('NIGHTCLUB SAFE RESET','slot='..char..' | saved=0 verified')
 return 'Saved Nightclub safe reset to $0; change session if display is stale'
end
 
 
local function clubhouse_fill(s)
 local idx=1845347+1+s.pid*884+260+394
 assert(A.threads('freemode')==1,'Clubhouse freemode controller unavailable')
 assert(A.threads('fm_content_bar_resupply')==0,'Wait until bar resupply ends')
 assert(A.global_read(idx)==s.cash,'Clubhouse saved/live earnings differ; wait for sync')
 if s.cash==s.cap then return 'Clubhouse bar earnings full' end
 local c=snapshot('MC Clubhouse')
 assert(same(s,c) and c.cash==s.cash and c.cap==s.cap and A.global_read(idx)==s.cash,'Clubhouse state changed')
 local stat='MP'..s.char..'_BIKER_BAR_RESUPPLY_CASH'
 trace.event('CLUBHOUSE SAFE','REQUEST | saved='..s.cash..' | capacity='..s.cap)
 A.setstat(stat,s.cap)
 local after=snapshot('MC Clubhouse')
 assert(same(s,after) and after.cash==s.cap and after.cap==s.cap,'Clubhouse identity or saved balance changed')
 local live=A.global_read(idx)
 assert(live==s.cash or live==s.cap,'Clubhouse live earnings changed during fill')
 if live~=s.cap then A.global_write(idx,s.cap) end
 assert(A.global_read(idx)==s.cap,'Clubhouse live readback mismatch')
 trace.event('CLUBHOUSE SAFE','VERIFIED | saved='..after.cash..' | live='..s.cap)
 return 'Clubhouse bar earnings full; saved/live verified'
end
 
 
local newer={
 ['Garment Factory']={cap=36743,period=36742,setup=28288,busy=2708989,collect=2708994},
 ['Hands On Car Wash']={cap=37181,period=37180,setup=28311,busy=2708998,collect=2709001}}
local newer_jobs,newer_status={},{}
local function newer_event(n,m) trace.event('PROPERTY SAFE INCOME',n..' | '..m) end
local function newer_state(n)
 local d=newer[n];local s=snapshot(n)
 assert(A.threads('freemode')==1,'Freemode controller unavailable')
 assert(A.global_read(262145+d.cap)==s.cap,'Safe capacity tunable mismatch')
 local base=1845347+1+s.pid*884+260+544
 if n=='Garment Factory' then
  assert(A.global_read(base)~=0,'Garment Factory live ownership unavailable')
  s.live=A.global_read(base+2)
 else
  base=1882797+1+s.pid*321+158+27
  assert((A.global_read(base)&2)~=0,'Car Wash live ownership unavailable')
  s.live=A.global_read(base+2)
  local heat=assert(STATS.GET_PACKED_STAT_INT,'Heat reader unavailable')(24924,s.char)
  assert(math.tointeger(heat) and heat>=0 and heat<=100,'Heat unavailable')
  assert(heat<100,'Car Wash heat is full; complete legitimate work first')
 end
 local get=assert(STATS.GET_PACKED_STAT_BOOL or STATS.GET_PACKED_STAT_BOOL_CODE,'Setup stat reader unavailable')
 local setup=get(d.setup,s.char);assert(setup==true or setup==1,'Property income not initialized')
 assert(s.live>=0 and s.live<=s.cap,'Invalid live safe balance')
 s.idle=A.global_read(d.busy)==0 and A.global_read(d.collect)==0 and A.global_read(d.collect+1)==0
 return s
end
local function newer_stop(n,reason)
 newer_jobs[n]=nil;newer_status[n]=reason
 if jobs[n] then jobs[n].enabled=false;jobs[n].last=reason end
 newer_event(n,reason)
end
local function newer_begin(n,identity,manual)
 local s=newer_state(n)
 if identity then assert(same(s,identity) and s.cap==identity.cap,'Safe identity or capacity changed') end
 if newer_jobs[n] then return 'Safe income fill already pending' end
 if s.cash==s.cap and s.live==s.cap then newer_status[n]='Safe full; saved/live verified';return newer_status[n] end
 newer_jobs[n]={id=s,last=s.cash,next=A.now(),started=A.now(),cycles=0,manual=manual}
 newer_status[n]='Waiting for synchronized safe income';return newer_status[n]
end
local function newer_tick(now)
 for n,d in pairs(newer) do
  local f=newer_jobs[n]
  if not f and jobs[n] and jobs[n].enabled and now>=jobs[n].next then
   jobs[n].next=now+60000
   local ok,e=pcall(newer_begin,n,jobs[n].id,false);if not ok then newer_stop(n,'Stopped: '..tostring(e)) end
   f=newer_jobs[n]
  end
  if f and now>=f.next then
   f.next=now+1000
   local ok,e=pcall(function()
    local s=newer_state(n);assert(same(s,f.id) and s.cap==f.id.cap,'Safe identity or capacity changed')
    assert(s.cash>=f.last and s.live>=f.last,'Safe collected during fill')
    if f.pending then
     if s.idle and s.cash==s.live and s.cash>f.last then
      newer_event(n,'CONFIRMED | before='..f.last..' | saved='..s.cash..' | live='..s.live)
      f.last=s.cash;f.pending=false;f.started=now;f.next=now+5000
      if s.cash==s.cap then newer_jobs[n]=nil;newer_status[n]='Safe full; saved/live verified' else newer_status[n]='Income confirmed: '..s.cash..' / '..s.cap end
      return
     end
     assert(now-f.started<60000,'No confirmed income within 60s; saved='..s.cash..' live='..s.live..' timer='..F.stat(defs[n][3]))
     return
    end
    if s.cash==s.cap and s.cash==s.live then newer_jobs[n]=nil;newer_status[n]='Safe full; saved/live verified';return end
     
    local other_pending=false;for other,j in pairs(newer_jobs) do if other~=n and j.pending then other_pending=true end end
    if not s.idle or s.cash~=s.live or other_pending then
     if other_pending then f.started=now end
     assert(now-f.started<60000,'Safe income/collection not synchronized within 60s')
     newer_status[n]='Waiting for safe synchronization';return
    end
    assert(f.cycles<100,'Safe income cycle limit reached')
    local period=A.global_read(262145+d.period)
    local timer=F.stat(defs[n][3]);assert(period>0 and timer>=-60000 and timer<=period,'Income timer not initialized: '..tostring(timer))
    local check=newer_state(n);assert(same(s,check) and check.cash==s.cash and check.live==s.live and check.cap==s.cap and check.idle,'Safe state changed')
    newer_event(n,'REQUEST | saved='..s.cash..' | live='..s.live..' | capacity='..s.cap..' | timer='..timer)
    if timer>100 then A.setstat('MP'..s.char..'_'..defs[n][3],100) end
    f.pending=true;f.last=s.cash;f.started=now;f.cycles=f.cycles+1
    newer_status[n]='Waiting for normal income: '..s.cash..' / '..s.cap
   end)
   if not ok then newer_stop(n,'Stopped: '..tostring(e)) end
  end
 end
end
function M.income_safe(n) return newer[n]~=nil end
function M.income_filling(n) return newer_jobs[n]~=nil end
function M.cancel_income_fill(n) newer_stop(n,'Cancelled; issued income may still complete');return newer_status[n] end
function M.fill(name,identity)
 if newer[name] then return newer_begin(name,identity,true) end
 if name==NC then return M.fill_nightclub(identity) end
 local s=snapshot(name);if identity then assert(same(s,identity),'Safe identity changed') end
 if name=='MC Clubhouse' then return clubhouse_fill(s) end
 if name==BAIL then return M.fill_bail() end
 if name=='Arcade' then
  local ok,result=pcall(arcade_cycle,s)
  if not ok then arcade_stop('Stopped: '..tostring(result));error(result,0) end
  return result
 end
 if s.cash==s.cap then return 'Safe full' end
 local d=defs[name];local idx=d[5] and (1845347+1+s.pid*884+260+d[5]) or (1882797+1+s.pid*321+158+27+2)
 A.global_read(idx);assert(same(s,snapshot(name)),'Safe identity changed')
 observations[name]=nil
 local ok,err=pcall(A.setstat,'MPX_'..d[2],s.cap)
 if not ok then
   
   
   
  if tostring(err):find('Stat readback mismatch',1,true) then
   local clock_ok,t=pcall(A.now)
   if clock_ok and type(t)=='number' and t==t and math.abs(t)<math.huge then
    observations[name]={id=s,start=t,step=1,requested=s.cap,stat=d[2]}
    trace.event('SAFE OBSERVE START',name..' | baseline='..s.cash..' | requested='..s.cap)
   end
  end
  error(err,0)
 end
 A.global_write(idx,s.cap);if d[3] then A.setstat('MPX_'..d[3],100) end
 return 'Safe fill requested; refresh to verify'
end
function M.fill_arcade()
 local s=snapshot('Arcade');if s.cash==s.cap then return 'Safe full' end
 if arcade_fill then return 'Full safe request already active' end
 assert(not arcade_pending,'Income cycle already pending; wait for confirmation')
 local result=arcade_cycle(s)
 arcade_fill={id=s,cycles=1,last_cash=s.cash,next=A.now()+arcade_interval}
 return result..'; continuing until full'
end
function M.arcade_filling() return arcade_fill~=nil end
function M.cancel_arcade_fill() arcade_fill=nil;arcade_status='Fill cancelled; issued cycle may still complete';return arcade_status end
function M.enabled(n) return jobs[n] and jobs[n].enabled or false end
function M.status(n) if newer[n] then return newer_status[n] or 'Off' end;if n==NC then return nc_status end;if n==BAIL then return bail_status end;if n=='Arcade' then return arcade_status end;return jobs[n] and jobs[n].last or 'Off' end
function M.set(n,v) if n==NC and v then assert(not nc_afk and not nc_pending and not nc_backup,'Nightclub safe action pending or cleanup required') end;if not v then if newer[n] then newer_stop(n,'Off (issued income may still complete)') end;jobs[n]={enabled=false,last='Off'};if n==BAIL then bail_fill=nil;bail_status='Off (issued cycle may still complete)' end;if n=='Arcade' then arcade_pending=nil;arcade_fill=nil;arcade_status='Off (issued cycle may still complete)' end;return end; local s=newer[n] and newer_state(n) or snapshot(n);jobs[n]={enabled=true,id=s,next=A.now(),last='Waiting for check'};if newer[n] then newer_status[n]='Waiting for check' end;if n=='Arcade' then arcade_status='Waiting for check' elseif n==BAIL then bail_status='Waiting for check' end end
function M.stop_all(reason) for n in pairs(newer) do if newer_jobs[n] or (jobs[n] and jobs[n].enabled) then newer_stop(n,reason or 'Stopped') end end;local restored=true;if nc_afk or nc_pending or nc_backup then restored=nc_stop(reason or 'Stopped') end;observations={};if bail_pending or bail_fill or (jobs[BAIL] and jobs[BAIL].enabled) then bail_stop(reason or 'Stopped') end;if arcade_pending or arcade_fill or (jobs.Arcade and jobs.Arcade.enabled) then arcade_stop(reason or 'Stopped') end;for _,j in pairs(jobs) do if j.enabled then j.enabled=false;j.last=reason or 'Stopped' end end;return restored end
function M.tick(now)
 if type(now)~='number' or now~=now or math.abs(now)==math.huge or (last_clock and now<last_clock) then M.stop_all('Clock unavailable or reset');last_clock=nil;return end;last_clock=now
 nc_tick(now)
 nc_afk_tick(now)
 arcade_tick(now)
 bail_tick(now)
 newer_tick(now)
 for name,o in pairs(observations) do
  if now-o.start>=delays[o.step] then
   local ok,value=pcall(function()
    assert(F.ready()==o.id.char and PLAYER.PLAYER_ID()==o.id.pid and F.stat(defs[name][1])==o.id.property,'Safe identity changed')
    return F.stat(o.stat)
   end)
   trace.event('SAFE OBSERVE READ',name..' | elapsed_ms='..math.floor(now-o.start)..' | requested='..o.requested..' | actual='..tostring(ok and value or 'unavailable')..(not ok and (' | reason='..tostring(value)) or ''))
   o.step=o.step+1
   if not ok or o.step>#delays then observations[name]=nil end
  end
 end
 for n,j in pairs(jobs) do if not newer[n] and n~='Arcade' and n~=BAIL and j.enabled and now>=j.next then j.next=now+60000;local ok,v=pcall(function() local s=snapshot(n);assert(same(s,j.id),'Safe identity changed');if s.cash==s.cap then return 'Safe full; waiting for collection' end;return M.fill(n,j.id) end);j.last=ok and v or ('Stopped: '..tostring(v));if not ok then j.enabled=false end end end
end
return M
