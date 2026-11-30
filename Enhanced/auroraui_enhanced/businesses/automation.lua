 
local M={}
local extra={require('auroraui_enhanced.businesses.sales'),require('auroraui_enhanced.businesses.nightclub'),require('auroraui_enhanced.businesses.cargo'),require('auroraui_enhanced.businesses.safes'),(require('auroraui_enhanced.businesses.terminal'))}
local order={'Document Forgery','Weed Farm','Counterfeit Cash','Meth Lab','Cocaine Lockup','Bunker','Acid Lab'}
local files={'documents','weed','cash','meth','cocaine','bunker','acid'}
local entries={}
for i,name in ipairs(order) do
 entries[name]={helper=require('auroraui_enhanced.businesses.'..files[i]),threshold=20,supply={enabled=false,last='Off'},production={enabled=false,last='Off'}}
end
local intervals={supply=60000,production=5000}
local allowed={supply={60000,120000,300000},production={5000,10000,15000,30000}}
local function contains(a,v)for _,n in ipairs(a)do if n==v then return true end end;return false end
function M.names()return {table.unpack(order)}end
function M.interval(kind)return assert(intervals[kind],'Unknown factory job')end
function M.set_interval(kind,v)assert(allowed[kind] and contains(allowed[kind],v),'Invalid interval');intervals[kind]=v end
function M.set_group(kind,v)assert(allowed[kind],'Unknown factory job');local good,failed=0,0;for _,name in ipairs(order)do local ok=pcall(M.set,name,kind,v);if ok then good=good+1 else failed=failed+1 end end;return good,failed end
function M.group_state(kind)local n=0;for _,name in ipairs(order)do if M.enabled(name,kind)then n=n+1 end end;return n,#order end
function M.resupply_all()local good,failed=0,0;for _,name in ipairs(order)do local ok=pcall(entries[name].helper.supply);if ok then good=good+1 else failed=failed+1 end end;return good,failed end
local last_clock
local function entry(name) return assert(entries[name],'Unknown factory') end
local function job(name,kind) return assert(entry(name)[kind],'Unknown factory job') end
local function clock()
 local v=g_os and g_os.time_ms and g_os.time_ms()
 assert(type(v)=='number' and v==v and math.abs(v)<math.huge,'Clock unavailable');return v
end
local function clean(e) return tostring(e):gsub('^.-:%d+: ','') end
function M.enabled(name,kind) return job(name,kind).enabled end
function M.status(name,kind) return job(name,kind).last end
function M.threshold(name) return entry(name).threshold end
function M.set_threshold(name,v) assert(v==10 or v==20 or v==30 or v==50,'Invalid threshold'); entry(name).threshold=v end
function M.set(name,kind,enabled)
 local e,j=entry(name),job(name,kind)
 if not enabled then j.enabled=false;j.last='Off';j.identity=nil;return end
 local t=clock(); local id=e.helper.identity()
 j.identity=id;j.next=t;j.last='Waiting for check';j.enabled=true
end
function M.stop_all(reason)
 local errors={}
  
 for _,name in ipairs(order) do for kind in pairs(intervals) do local j=job(name,kind);if j.enabled then j.last=reason or 'Stopped' end;j.enabled=false;j.identity=nil end end
 for i,m in ipairs(extra) do
  local fn=m.stop_all or m.cancel
  if fn then local ok,e=pcall(fn,reason); if not ok then errors[#errors+1]='Helper '..i..': '..tostring(e) end end
 end
 if #errors>0 then error(table.concat(errors,'; ')) end
end
function M.count() local n=0;for _,name in ipairs(order) do for kind in pairs(intervals) do if job(name,kind).enabled then n=n+1 end end end;return n end
function M.tick(now)
 for _,m in ipairs(extra) do m.tick(now) end
 if type(now)~='number' or now~=now or math.abs(now)==math.huge then M.stop_all('Clock unavailable');return end
 if last_clock and now<last_clock then M.stop_all('Clock reset; re-enable manually') end
 last_clock=now
 for _,name in ipairs(order) do
  local e=entry(name)
  for kind,interval in pairs(intervals) do
   local j=e[kind]
   if j.enabled and now>=j.next then
    j.next=now+interval
    local ok,v=pcall(e.helper.auto_step,kind,e.threshold,j.identity)
    if ok then j.last=v else j.enabled=false;j.identity=nil;j.last='Stopped: '..clean(v) end
   end
  end
 end
end
return M
