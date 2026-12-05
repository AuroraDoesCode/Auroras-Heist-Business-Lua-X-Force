 
local M={}
local trace=require('auroraui_enhanced.mission_trace')
local extra={require('auroraui_enhanced.businesses.sales'),require('auroraui_enhanced.businesses.nightclub'),require('auroraui_enhanced.businesses.cargo'),require('auroraui_enhanced.businesses.safes'),(require('auroraui_enhanced.businesses.terminal'))}
local order={'Document Forgery','Weed Farm','Counterfeit Cash','Meth Lab','Cocaine Lockup','Bunker','Acid Lab'}
local files={'documents','weed','cash','meth','cocaine','bunker','acid'}
local entries={}
for i,name in ipairs(order) do
 entries[name]={helper=require('auroraui_enhanced.businesses.'..files[i]),threshold=20,supply={enabled=false,last='Off'},production={enabled=false,last='Off'},bar={last='No production batch'}}
end
local intervals={supply=60000,production=5000}
local allowed={supply={60000,120000,300000},production={5000,10000,15000,30000}}
local function contains(a,v)for _,n in ipairs(a)do if n==v then return true end end;return false end
function M.names()return {table.unpack(order)}end
function M.interval(kind)return assert(intervals[kind],'Unknown factory job')end
function M.set_interval(kind,v)assert(allowed[kind] and contains(allowed[kind],v),'Invalid interval');intervals[kind]=v end
function M.set_group(kind,v)
 assert(allowed[kind],'Unknown factory job');local good,failed,errors=0,0,{}
 for i,name in ipairs(order) do
  local ok,e=pcall(M.set,name,kind,v)
  if ok then good=good+1;if v then entries[name][kind].next=entries[name][kind].next+(i-1)*350+(kind=='production' and 175 or 0) end
  else failed=failed+1;local why=tostring(e):gsub('^.-:%d+: ','');entries[name][kind].last='Unavailable: '..why;errors[#errors+1]=name..': '..why;trace.event('FACTORY AUTOMATION REJECTED',kind..' | '..name..' | '..why) end
 end
 return good,failed,errors
end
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
 
function M.bar_status(name) return entry(name).bar.last end
function M.produce_bar(name)
 local e=entry(name);local b=e.bar
 if b.enabled then return b.last end
 local identity=e.helper.identity()
 local stock,supplies,cap=e.helper.bar_snapshot(identity)
 assert(stock<cap,'Stock full');assert(supplies>0,'No supplies')
 local target=math.min(cap,stock+math.ceil(cap/5))
 local t=clock()
 e.bar={enabled=true,identity=identity,target=target,start=stock,last_stock=stock,next=t,deadline=t+180000,last=string.format('Queued: %d -> %d stock',stock,target)}
 return e.bar.last
end
local function bar_step(e,now)
 local b=e.bar
 local stock,supplies=e.helper.bar_snapshot(b.identity)
 assert(stock>=b.last_stock,'Stock decreased; batch stopped')
 b.last_stock=stock
 if stock>=b.target then b.enabled=false;b.identity=nil;b.last=string.format('Bar complete: %d / %d',stock,b.target);return end
 if supplies<=0 then b.enabled=false;b.identity=nil;b.last='Stopped: no supplies';return end
 if now>=b.deadline then b.enabled=false;b.identity=nil;b.last='Stopped: batch timeout';return end
 if b.pending then
  if stock>b.pending.stock then b.pending=nil
  elseif now>=b.pending.deadline then b.enabled=false;b.identity=nil;b.last='Stopped: production not confirmed';return
  else b.last=string.format('Waiting for stock: %d / %d',stock,b.target);return end
 end
 local result=e.helper.auto_step('production',0,b.identity)
 if result=='Production timer updated; check stock after refresh' then b.pending={stock=stock,deadline=now+45000} end
 b.last=string.format('Producing bar: %d / %d',stock,b.target)
end
function M.stop_all(reason,step)
 local errors={}
  
 for _,name in ipairs(order) do local b=entry(name).bar;if b.enabled then b.enabled=false;b.identity=nil;b.last=reason or 'Stopped' end;for kind in pairs(intervals) do local j=job(name,kind);if j.enabled then j.last=reason or 'Stopped' end;j.enabled=false;j.identity=nil end end
 for i,m in ipairs(extra) do
  local fn=m.stop_all or m.cancel
  if fn then local ok,e=pcall(fn,reason); if not ok or e==false then errors[#errors+1]='Helper '..i..': '..tostring(e) end end
  if step then step('business helper '..i) end
 end
 if #errors>0 then error(table.concat(errors,'; ')) end
end
function M.count() local n=0;for _,name in ipairs(order) do if entry(name).bar.enabled then n=n+1 end;for kind in pairs(intervals) do if job(name,kind).enabled then n=n+1 end end end;return n end
function M.tick(now)
 if type(now)~='number' or now~=now or math.abs(now)==math.huge then M.stop_all('Clock unavailable');return end
 if last_clock and now<last_clock then M.stop_all('Clock reset; re-enable manually') end
 last_clock=now
 for _,m in ipairs(extra) do m.tick(now) end
 for _,name in ipairs(order) do
  local e=entry(name)
  local b=e.bar
  if b.enabled and now>=b.next then
   b.next=now+1000
   local ok,err=pcall(bar_step,e,now)
   if not ok then b.enabled=false;b.identity=nil;b.last='Stopped: '..clean(err);trace.event('FACTORY BAR STOP',name..' | '..b.last) end
   return
  end
  for kind,interval in pairs(intervals) do
   local j=e[kind]
   if j.enabled and now>=j.next and not (kind=='production' and b.enabled) then
    j.next=now+interval
    local ok,v=pcall(e.helper.auto_step,kind,e.threshold,j.identity)
    if ok then j.last=v else j.enabled=false;j.identity=nil;j.last='Stopped: '..clean(v);trace.event('FACTORY AUTOMATION STOP',kind..' | '..name..' | '..j.last) end
     
    return
   end
  end
 end
end
return M
