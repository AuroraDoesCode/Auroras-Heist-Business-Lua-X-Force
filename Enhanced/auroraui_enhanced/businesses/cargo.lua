 
local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local M={};local caps={16,16,16,16,16,111,42,111,16,42,42,42,42,42,42,111,111,111,111,111,42,111}
local queue,active,states={},nil,{};local last_clock;local jobs,types={},{}
local interval=300000
function M.interval()return interval end
function M.set_interval(v)assert(v==300000 or v==600000 or v==900000,'Invalid cargo interval');interval=v end
function M.enqueue_all()local good,failed=0,0;for slot=0,4 do local ok=pcall(M.enqueue,slot);if ok then good=good+1 else failed=failed+1 end end;return good,failed end
function M.set_group(v)local good,failed=0,0;for slot=0,4 do local ok=pcall(M.set_auto,slot,v);if ok then good=good+1 else failed=failed+1 end end;return good,failed end
function M.group_count()local n=0;for slot=0,4 do if jobs[slot] then n=n+1 end end;return n end
local function cfg(slot) assert(math.tointeger(slot) and slot>=0 and slot<=5,'Invalid cargo slot');if slot==5 then return 36828,1882787+7 end;return 32359+slot,1882762+13 end
local function snapshot(slot)
 cfg(slot);local char=F.ready();local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable');assert(pid>=0 and pid<32,'Invalid player')
 local id=F.stat(slot==5 and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot);local cap=slot==5 and (id>=1 and id<=5 and 50 or nil) or (slot~=5 and caps[id] or nil);assert(cap,'Cargo property not owned')
 local stock=F.stat(slot==5 and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot);assert(stock>=0 and stock<=cap,'Invalid cargo stock');return {char=char,pid=pid,id=id,cap=cap,stock=stock}
end
local function same(a,b) return a.char==b.char and a.pid==b.pid and a.id==b.id end
local function state(slot) cfg(slot);states[slot]=states[slot] or {last='Idle'};return states[slot] end
function M.status(slot) return state(slot).last end
local function flag(v) assert(v==true or v==false or v==0 or v==1,'Request flag unavailable');return v==true or v==1 end
local function busy(slot,char)
 if slot==5 then return flag(STATS.GET_PACKED_STAT_BOOL(36828,char)) end
 local b=flag(A.global_read(1882762+11));for i=0,4 do if flag(STATS.GET_PACKED_STAT_BOOL(32359+i,char)) or flag(A.global_read(1882762+6+i)) then b=true end end;return b
end
local hangar_types={'Unchanged','Animal Materials','Art & Antiques','Chemicals','Counterfeit Goods','Jewelry & Gemstones','Medical Supplies','Narcotics','Tobacco & Alcohol','Random / mixed'}
local warehouse_types={'Unchanged','Medical Supplies','Tobacco & Alcohol','Art & Antiques','Electronic Goods','Weapons & Ammo','Narcotics','Gemstones','Animal Materials','Counterfeit Goods','Jewelry','Bullion','Random / mixed'}
function M.choices(slot) cfg(slot);return slot==5 and hangar_types or warehouse_types end
function M.get_type(slot) return types[slot] or 1 end
function M.set_type(slot,i) assert(math.tointeger(i) and i>=1 and i<=#M.choices(slot),'Invalid cargo type');types[slot]=i end
function M.enabled(slot) return jobs[slot]~=nil end
function M.set_auto(slot,v) if not v then jobs[slot]=nil;M.cancel(slot);return end; jobs[slot]={id=snapshot(slot),next=A.now()} end
function M.enqueue(slot)
 local s=snapshot(slot);assert(s.stock<s.cap,'Cargo storage full');assert(type(STATS.SET_PACKED_STAT_BOOL)=='function' and type(STATS.GET_PACKED_STAT_BOOL)=='function','Packed stat API unavailable')
 if active and active.slot==slot then return 'Request already active' end;for _,r in ipairs(queue) do if r.slot==slot then return 'Request already queued' end end
 queue[#queue+1]={slot=slot,id=s,pass=0,due=0,kind=M.get_type(slot)};state(slot).last='Queued';return 'Cargo restock queued'
end
function M.cancel(slot) jobs[slot]=nil;for i=#queue,1,-1 do if queue[i].slot==slot then table.remove(queue,i) end end;if active and active.slot==slot then active=nil end;state(slot).last='Stopped; submitted requests may still complete' end
function M.stop_all() jobs={}; for _,r in ipairs(queue) do state(r.slot).last='Stopped' end;queue={};if active then M.cancel(active.slot) end end
function M.tick(now)
 if type(now)~='number' or (last_clock and now<last_clock) then M.stop_all();last_clock=nil;return end;last_clock=now
 for slot,j in pairs(jobs) do if now>=j.next then j.next=now+interval;local ok,e=pcall(function() local s=snapshot(slot);assert(same(s,j.id),'Cargo identity changed');if s.stock<s.cap then M.enqueue(slot) end end);if not ok then jobs[slot]=nil;state(slot).last='Auto stopped: '..tostring(e) end end end
 if not active then active=table.remove(queue,1) end;local r=active;if not r or now<r.due then return end
 local ok,e=pcall(function()
  local s=snapshot(r.slot);assert(same(s,r.id),'Cargo identity changed');local packed,quantity=cfg(r.slot)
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
 if not ok then state(r.slot).last='Stopped: '..tostring(e):gsub('^.-:%d+: ','');active=nil end
end
return M
