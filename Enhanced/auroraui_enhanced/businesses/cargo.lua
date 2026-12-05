 
local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local trace=require('auroraui_enhanced.mission_trace')
local registry=require('auroraui_enhanced.native_registry')
local M={};local caps={16,16,16,16,16,111,42,111,16,42,42,42,42,42,42,111,111,111,111,111,42,111}
local queue,active,states={},nil,{};local last_clock;local jobs,types={},{}
local interval=300000
function M.interval()return interval end
function M.set_interval(v)assert(v==300000 or v==600000 or v==900000,'Invalid cargo interval');interval=v end
function M.enqueue_all()local good,failed,errors=0,0,{};for slot=0,4 do local ok,e=pcall(M.enqueue,slot);if ok then good=good+1 else failed=failed+1;local why=tostring(e):gsub('^.-:%d+: ','');errors[#errors+1]='Warehouse '..(slot+1)..': '..why;trace.event('WAREHOUSE RESTOCK REJECTED','slot='..slot..' | '..why) end end;return good,failed,errors end
function M.set_group(v)
 local good,failed,errors=0,0,{}
 for slot=0,4 do local ok,e=pcall(M.set_auto,slot,v);if ok then good=good+1;if v then jobs[slot].next=jobs[slot].next+slot*500 end else failed=failed+1;local why=tostring(e):gsub('^.-:%d+: ','');states[slot]={last='Unavailable: '..why};errors[#errors+1]='Warehouse '..(slot+1)..': '..why;trace.event('WAREHOUSE AUTOMATION REJECTED','slot='..slot..' | '..why) end end
 return good,failed,errors
end
function M.group_count()local n=0;for slot=0,4 do if jobs[slot] then n=n+1 end end;return n end
local function cfg(slot) assert(math.tointeger(slot) and slot>=0 and slot<=5,'Invalid cargo slot');if slot==5 then return 36828,1882787+7 end;return 32359+slot,1882762+13 end
local function identity(slot)
 cfg(slot);local char=F.ready();local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable');assert(pid>=0 and pid<32,'Invalid player')
 local id=F.stat(slot==5 and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot);local cap=slot==5 and (id>=1 and id<=5 and 50 or nil) or (slot~=5 and caps[id] or nil);assert(cap,'Cargo property not owned or ID invalid (slot '..slot..', ID '..id..')')
 return {char=char,pid=pid,id=id,cap=cap}
end
local function snapshot(slot)
 local s=identity(slot);local stock=F.stat(slot==5 and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot);assert(stock>=0 and stock<=s.cap,'Invalid cargo stock: '..stock..' / '..s.cap);s.stock=stock;return s
end
local function same(a,b) return a.char==b.char and a.pid==b.pid and a.id==b.id end
local function state(slot) cfg(slot);states[slot]=states[slot] or {last='Idle'};return states[slot] end
function M.status(slot) return state(slot).last end
local function flag(v) assert(v==true or v==false or v==0 or v==1,'Request flag unavailable');return v==true or v==1 end
 
local function packed_api(set)
 local old=set and 'SET_PACKED_STAT_BOOL' or 'GET_PACKED_STAT_BOOL'
 local canonical=old..'_CODE'
 local wrapper=STATS and (STATS[old] or STATS[canonical])
 if type(wrapper)=='function' then return wrapper end
 return assert(registry.STATS[canonical],'Packed stat API unavailable: '..canonical)
end
local function hangar_state(s)
 local player=2658296+1+s.pid*468
 local property=1845347+1+s.pid*884+260+304
 local bits=A.global_read(player+205)
 return {packed=flag(packed_api(false)(36828,-1)),pending=(bits&(1<<9))~=0,
  cooldown=(bits&(1<<8))~=0,purchase=flag(A.global_read(1882787)),
  sourcing=flag(A.global_read(1882787+5)),transaction=A.global_read(1882787+6),
  quantity=A.global_read(1882787+7),kind=A.global_read(1882787+8),stock=s.stock,
  cached_id=A.global_read(property),cached_stock=A.global_read(property+3),
  org_job=A.global_read(player+325+8),org_boss=A.global_read(player+325+11),
  mission=A.global_read(1893070+1+s.pid*615+10+34)}
end
 
 
local function hangar_processing(h)
 return h.purchase or h.sourcing or h.transaction==1
end
local function hangar_log(r,h)
 local msg=string.format('stock=%d packed=%s pending=%s cooldown=%s purchase=%s sourcing=%s transaction=%d quantity=%d type=%d pass=%d cached_id=%d cached_stock=%d org_job=%d org_boss=%d mission=%d',h.stock,tostring(h.packed),tostring(h.pending),tostring(h.cooldown),tostring(h.purchase),tostring(h.sourcing),h.transaction,h.quantity,h.kind,r.pass,h.cached_id,h.cached_stock,h.org_job,h.org_boss,h.mission)
 if r.last_trace~=msg then trace.event('HANGAR RESTOCK STATE',msg);r.last_trace=msg end
end
 
local function release_org(r,reason)
 local o=r.org_override;if not o then return true end
 local ok,why=pcall(function()
  local s=snapshot(5);assert(same(s,r.id),'Player/character/property changed')
  local boss=A.global_read(o.index+3);local job=A.global_read(o.index)
  if boss~=o.boss or job~=-1 then return 'Skipped: game state changed (job='..job..', boss='..boss..')' end
  A.global_write(o.index,o.original);return 'Restored '..o.original
 end)
 r.org_override=nil
 trace.event('HANGAR ORG CLEANUP',reason..' | '..tostring(why))
 return ok
end
local function prepare_org(r,h,s)
 if h.org_job<83 or h.org_job>87 or h.org_boss~=s.pid then return end
 local index=2658296+1+s.pid*468+325+8
 r.org_override={index=index,original=h.org_job,boss=h.org_boss}
 A.global_write(index,-1)
 trace.event('HANGAR ORG OVERRIDE',string.format('pid=%d original=%d temporary=-1',s.pid,h.org_job))
end
local function hangar_wait_reason(h,s)
 if h.cached_id==0 then return 'Hangar ownership cache not loaded' end
 if h.cached_stock~=s.stock then return 'Hangar cached stock differs from saved stock' end
 if h.org_job>=83 and h.org_job<=87 and h.org_boss==s.pid then return 'Organisation activity blocks Rooster delivery' end
 if h.mission==229 or h.mission==230 or h.mission==315 or h.mission==316 then return 'Mission state may block Rooster delivery' end
 if hangar_processing(h) then return 'Hangar transaction processing' end
 if h.cooldown then return 'Rooster cooldown active' end
 if h.pending then return 'Queued Rooster delivery not yet processed by game' end
 if h.packed then return 'Packed request not yet consumed by game' end
 return 'Awaiting game stock update'
end
local function busy(slot,char)
 if slot==5 then error('Use Hangar transaction state') end
 local b=flag(A.global_read(1882762+11));for i=0,4 do if flag(STATS.GET_PACKED_STAT_BOOL(32359+i,char)) or flag(A.global_read(1882762+6+i)) then b=true end end;return b
end
local hangar_types={'Unchanged','Animal Materials','Art & Antiques','Chemicals','Counterfeit Goods','Jewelry & Gemstones','Medical Supplies','Narcotics','Tobacco & Alcohol','Random type (one batch)','Best sale value (full stock)'}
local warehouse_types={'Unchanged','Medical Supplies','Tobacco & Alcohol','Art & Antiques','Electronic Goods','Weapons & Ammo','Narcotics','Gemstones','Animal Materials','Counterfeit Goods','Jewelry','Bullion','Random / mixed'}
function M.choices(slot) cfg(slot);return slot==5 and hangar_types or warehouse_types end
function M.get_type(slot) return types[slot] or (slot==5 and #hangar_types or 1) end
 
local function best_hangar_type()
 local best,value=nil,-1
 for kind=0,7 do
  local group=(kind==2 or kind==5 or kind==6) and 3 or (kind==3 or kind==7) and 1 or 2
  local threshold=A.global_read(262145+22593+group)
  local bonus=assert(SCRIPT and SCRIPT.GET_GLOBAL_F,'Float tunable reader unavailable')(262145+22596+group)
  local rate=A.global_read(262145+22586+kind)
  assert(threshold>0 and threshold<=50 and type(bonus)=='number' and bonus>=0 and bonus<=10 and rate>0,'Invalid Hangar value tunables')
  local total=50*rate*(1+math.floor(50/threshold)*bonus)
  if total>value then best,value=kind,total end
 end
 return best,value
end
function M.hangar_batch(selection,free)
 local ok,best,value=pcall(best_hangar_type)
 local chosen=(selection>=2 and selection<=9) and selection-2 or -1
 if selection==#hangar_types and ok then chosen=best end
  
 local premium=false
 if ok and chosen>=0 then
  local group=(chosen==2 or chosen==5 or chosen==6) and 3 or (chosen==3 or chosen==7) and 1 or 2
  local valid,score=pcall(function() return 50*A.global_read(262145+22586+chosen)*(1+math.floor(50/A.global_read(262145+22593+group))*SCRIPT.GET_GLOBAL_F(262145+22596+group)) end)
  premium=valid and math.abs(score-value)<.01
 end
 return premium and free or math.min(2,free),chosen,premium
end
function M.set_type(slot,i) assert(math.tointeger(i) and i>=1 and i<=#M.choices(slot),'Invalid cargo type');types[slot]=i end
function M.enabled(slot) return jobs[slot]~=nil end
function M.set_auto(slot,v) if not v then jobs[slot]=nil;M.cancel(slot);return end; jobs[slot]={id=identity(slot),next=A.now()};state(slot).last='Auto enabled; waiting for stock check' end
function M.enqueue(slot)
 local s=snapshot(slot);assert(s.stock<s.cap,'Cargo storage full');if slot==5 then packed_api(true);packed_api(false) else assert(type(STATS.SET_PACKED_STAT_BOOL)=='function' and type(STATS.GET_PACKED_STAT_BOOL)=='function','Packed stat API unavailable') end
 if active and active.slot==slot then return 'Request already active' end;for _,r in ipairs(queue) do if r.slot==slot then return 'Request already queued' end end
 queue[#queue+1]={slot=slot,id=s,pass=0,due=0,kind=M.get_type(slot)};state(slot).last='Queued';return 'Cargo restock queued'
end
function M.cancel(slot) jobs[slot]=nil;for i=#queue,1,-1 do if queue[i].slot==slot then table.remove(queue,i) end end;if active and active.slot==slot then if slot==5 then release_org(active,'cancel') end;active=nil end;state(slot).last='Stopped; submitted requests may still complete' end
function M.stop_all() jobs={}; for _,r in ipairs(queue) do state(r.slot).last='Stopped' end;queue={};if active then M.cancel(active.slot) end end
function M.tick(now)
 if type(now)~='number' or (last_clock and now<last_clock) then M.stop_all();last_clock=nil;return end;last_clock=now
 for slot,j in pairs(jobs) do if now>=j.next then j.next=now+interval;local ok,e=pcall(function() local s=snapshot(slot);assert(same(s,j.id),'Cargo identity changed');if s.stock<s.cap then M.enqueue(slot) else state(slot).last='Full; auto waiting for sale' end end);if not ok then jobs[slot]=nil;state(slot).last='Auto stopped: '..tostring(e);trace.event('CARGO AUTOMATION STOP','slot='..slot..' | '..state(slot).last) end end end
 if not active then active=table.remove(queue,1) end;local r=active;if not r or now<r.due then return end
 local ok,e=pcall(function()
  local s=snapshot(r.slot);assert(same(s,r.id),'Cargo identity changed');local packed,quantity=cfg(r.slot)
  if r.slot==5 then
   local h=hangar_state(s);hangar_log(r,h)
   local processing=hangar_processing(h)
   local outstanding=h.packed or h.pending or processing
    
    
   if r.before~=nil then
    if r.org_override and (h.org_boss~=r.org_override.boss or h.org_job~=-1) then
     trace.event('HANGAR ORG OVERRIDE CHANGED','Game updated organisation state; not forcing it repeatedly')
     r.org_override=nil
    end
    if outstanding then
     local reason=hangar_wait_reason(h,s)
     assert(now-r.sent<120000,reason..'; timed out after 120 seconds; check trace')
     state(5).last=reason;r.due=now+1000;return
    end
    if s.stock>r.before then
     trace.event('HANGAR RESTOCK CONFIRMED',string.format('stock %d -> %d',r.before,s.stock));r.before=nil;release_org(r,'stock confirmed')
     if s.stock<s.cap then state(5).last='Batch confirmed: '..s.stock..' / '..s.cap;active=nil;return end
    elseif now-r.sent<15000 then r.due=now+1000;return
    else error('No Hangar stock increase; check transaction state in trace') end
   end
   if s.stock>=s.cap then state(5).last='Full; stock confirmed';active=nil;return end
    
    
    
   if processing then
    r.wait=r.wait or now;assert(now-r.wait<120000,'Existing Hangar transaction still processing; check trace')
    state(5).last='Waiting for active Hangar transaction';r.due=now+1000;return
   end
   r.wait=nil
   local laptop=A.threads('appsmuggler');assert(laptop~=nil,'Hangar laptop state unavailable')
   assert(laptop==0,'Close the Hangar laptop before restocking')
   assert(A.threads('gb_smuggler')==0 and A.threads('fm_content_smuggler_sell')==0 and A.threads('fm_content_smuggler_resupply')==0,'Wait for Hangar mission to end')
   assert(r.pass==0,'Full-stock request already submitted')
    
    
   local wanted,chosen,premium=M.hangar_batch(r.kind,s.cap-s.stock)
   trace.event('HANGAR VALUE SELECTION','selection='..M.choices(5)[r.kind]..' | type='..chosen..' | premium='..tostring(premium)..' | quantity='..wanted)
   local mode=h.pending and 'adopt-pending' or h.packed and 'adopt-packed' or 'new-packed-request'
   local ok,e=pcall(function()
    prepare_org(r,h,s)
    A.global_write(quantity,wanted)
    A.global_write(1882787+8,chosen)
    if not (h.pending or h.packed) then
      
     assert(packed_api(true)(packed,true,-1)~=false,'Hangar packed request rejected')
    end
   end)
   if not ok then
     
    local check_ok,current=pcall(hangar_state,s)
    if check_ok and not (current.packed or current.pending or hangar_processing(current)) then
     pcall(A.global_write,quantity,h.quantity);pcall(A.global_write,1882787+8,h.kind)
    end
    error(e)
   end
   r.pass=r.pass+1;r.before=s.stock;r.sent=now;r.due=now+1000
   trace.event('HANGAR RESTOCK REQUEST',string.format('mode=%s pass=%d stock=%d requested=%d selection=%s',mode,r.pass,s.stock,wanted,M.choices(5)[r.kind]))
   state(5).last='Requested '..wanted..' crates; awaiting confirmation';return
  end
  if busy(r.slot,s.char) then r.wait=r.wait or now;assert(now-r.wait<60000,'Sourcing transaction still pending');r.due=now+1000;return end;r.wait=nil
  if r.before~=nil then if s.stock>r.before then r.no_progress=0 elseif now-r.sent<5000 then r.due=now+1000;return else r.no_progress=(r.no_progress or 0)+1;assert(r.no_progress<3,'No stock increase after three requests') end;r.before=nil end
  local mixed=r.kind==#M.choices(r.slot)
  if s.stock>=s.cap or (r.slot==5 and r.pass>=(mixed and 50 or 1)) then
   local message=s.stock>=s.cap and 'Full; stock confirmed' or 'Restock requested; check stock'
   if r.pass>0 then
    local ok,v=pcall(STATS.STAT_SAVE,0,false,3,0)
    if not ok and tostring(v):lower():find('incorrect args',1,true) then ok,v=pcall(STATS.STAT_SAVE,0,false,3) end
    if not ok or v==false then message=message..'; save unconfirmed' end
   end
   state(r.slot).last=message;active=nil;return
  end
  assert(r.pass<s.cap+3,'Request limit reached');if not mixed then if r.kind>1 then A.global_write(r.slot==5 and 1882787+8 or 1882762+16,r.kind-2) end; A.global_write(quantity,r.slot==5 and s.cap or s.cap-s.stock) end;assert(STATS.SET_PACKED_STAT_BOOL(packed,true,s.char)~=false,'Packed request rejected');r.pass=r.pass+1;r.before=s.stock;r.sent=now;r.wait=now;r.due=now+1500;state(r.slot).last='Request '..r.pass..' sent; awaiting stock'
 end)
 if not ok then state(r.slot).last='Stopped: '..tostring(e):gsub('^.-:%d+: ','');if r.slot==5 then release_org(r,'error/timeout');trace.event('HANGAR RESTOCK STOP',state(5).last);jobs[5]=nil end;active=nil end
end
return M
