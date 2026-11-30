 
local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local M={}
local defs={
 ['Arcade']={'ARCADE_OWNED','ARCADE_SAFE_CASH_VALUE','ARCADE_PAY_TIME_LEFT','MAXARCADESAFESTORAGE',444},
 ['Agency']={'FIXER_HQ_OWNED','FIXER_SAFE_CASH_VALUE','FIXER_PASSIVE_PAY_TIME_LEFT','MAXFIXERHQSAFESTORAGE',521},
 ['Bail Office']={'BAIL_OFFICE_OWNED','BAIL_SAFE_CASH_VALUE',false,-1736487760,534},
 ['Garment Factory']={'HACKER_DEN_OWNED','HDEN24_SAFE_CASH_VALUE','HDEN24_PAY_TIME_LEFT',-792265290,546},
 ['Salvage Yard']={'SALVAGE_YARD_OWNED','SALVAGE_SAFE_CASH_VALUE','SALVAGE_PAY_TIME_LEFT',1839510301,510},
 ['Nightclub']={'NIGHTCLUB_OWNED','CLUB_SAFE_CASH_VALUE','CLUB_PAY_TIME_LEFT','NIGHTCLUBMAXSAFEVALUE',370},
 ['Hands On Car Wash']={'SB_CAR_WASH_OWNED','CWASH_SAFE_CASH_VALUE','CWASH_PAY_TIME_LEFT','TYCOON_CAR_WASH_SAFE_MAX_STORAGE_AMOUNT',false}}
local jobs,observations={},{}; local last_clock
local trace=require('auroraui_enhanced.mission_trace')
local delays={250,1000,3000}
function M.supported(name) return defs[name]~=nil end
local function snapshot(name)
 local d=assert(defs[name],'Unsupported safe'); local char=F.ready(); local property=F.stat(d[1]);assert(property>0,'Property not owned')
 local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable');assert(pid>=0 and pid<32,'Invalid player')
 local key=d[4];if name=='Salvage Yard' and F.stat('SALVAGE_YARD_WALL_SAFE')==1 then key=594814186 end
 local cap=assert(math.tointeger(g_tunables.get_int(type(key)=='string' and A.hash(key) or key)),'Capacity unavailable');assert(cap>0 and cap<=10000000,'Invalid safe capacity')
 local cash=F.stat(d[2]);assert(cash>=0 and cash<=cap,'Invalid safe balance')
 return {char=char,property=property,pid=pid,cap=cap,cash=cash}
end
local function same(a,b) return a.char==b.char and a.pid==b.pid and a.property==b.property end
function M.fill(name,identity)
 local s=snapshot(name);if identity then assert(same(s,identity),'Safe identity changed') end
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
function M.enabled(n) return jobs[n] and jobs[n].enabled or false end
function M.status(n) return jobs[n] and jobs[n].last or 'Off' end
function M.set(n,v) if not v then jobs[n]={enabled=false,last='Off'};return end; local s=snapshot(n);jobs[n]={enabled=true,id=s,next=A.now(),last='Waiting for check'} end
function M.stop_all(reason) observations={};for _,j in pairs(jobs) do if j.enabled then j.enabled=false;j.last=reason or 'Stopped' end end end
function M.tick(now)
 if type(now)~='number' or now~=now or math.abs(now)==math.huge or (last_clock and now<last_clock) then M.stop_all('Clock unavailable or reset');last_clock=nil;return end;last_clock=now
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
 for n,j in pairs(jobs) do if j.enabled and now>=j.next then j.next=now+60000;local ok,v=pcall(function() local s=snapshot(n);assert(same(s,j.id),'Safe identity changed');if s.cash~=0 then return 'Waiting for empty safe' end;return M.fill(n,j.id) end);j.last=ok and v or ('Stopped: '..tostring(v));if not ok then j.enabled=false end end end
end
return M
