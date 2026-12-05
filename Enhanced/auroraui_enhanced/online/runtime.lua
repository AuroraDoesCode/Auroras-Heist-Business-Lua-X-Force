 
local A=require('auroraui_enhanced.heists.runtime_api')
local Native=require('auroraui_enhanced.native_compat')
local data=require('auroraui_enhanced.online.catalog')
local Magnet=require('auroraui_enhanced.online.magnet')
local M={stats=data.stats,timers=data.timers}
local function integer(v) assert(type(v)=='number' and math.tointeger(v),'Integer unavailable'); return math.tointeger(v) end
local function tunable_hash(v) return type(v)=='number' and v or A.hash(v) end
local function stat_get(d)
 local hash=A.stat_hash(d.name)
 local name=d.kind=='bool' and 'STAT_GET_BOOL' or d.kind=='float' and 'STAT_GET_FLOAT' or 'STAT_GET_INT'
 local f=assert(STATS and STATS[name],'Stat getter unavailable: '..name)
 local v=f(hash)
 assert(type(v)=='number' or type(v)=='boolean','Stat unavailable')
 return v
end
local function field_read(d)
 if d.kind=='stat' then return integer(A.getstat(d.t)) end
 return integer(assert(g_tunables and g_tunables.get_int,'Tunable getter unavailable')(tunable_hash(d.t)))
end
local function safe(fn,...) local ok,v=pcall(fn,...); if ok then return v end end
function M.new(note)
 local self={status='Ready',saved={},session={},stat_value=nil,timer_values=nil}
 self.magnet=Magnet.new(note)
 function self.tick(now) self.magnet.tick(now) end
 local function run(fn)
  local ok,v=pcall(fn); self.status=ok and tostring(v or 'Done') or tostring(v):gsub('^.-:%d+: ',''); note(self.status,ok and 'success' or 'error'); return ok
 end
 function self.read_stat(i)
  self.stat_value=nil
  return run(function() A.ready(nil); local d=assert(data.stats[i]); self.stat_value={name=d.name,kind=d.kind,value=stat_get(d)}; return 'Stat read: '..d.name end)
 end
 function self.inspect_timer(i)
  self.timer_values=nil
  return run(function()
   A.ready(false); local d=assert(data.timers[i]); local values={}
   for _,f in ipairs(d.defs) do values[#values+1]={name=tostring(f.t),value=field_read(f),target=f.v,kind=f.kind} end
   self.timer_values=values; return 'Timer values read'
  end)
 end
 function self.count() local n=0; for _ in pairs(self.saved) do n=n+1 end; return n end
 function self.restore()
  local failures,restored,skipped=0,0,0
  for h,d in pairs(self.saved) do
   local ok=pcall(function()
    local cur=integer(g_tunables.get_int(h)); if cur==d.last then
     assert(g_tunables.set_int(h,d.original)~=false,'Tunable restore rejected'); assert(integer(g_tunables.get_int(h))==d.original,'Tunable restore mismatch'); restored=restored+1
    else skipped=skipped+1 end
   end)
   if ok then self.saved[h]=nil else failures=failures+1 end
  end
  assert(failures==0,failures..' tunable restores pending')
  return string.format('Restored %d; skipped %d externally changed',restored,skipped)
 end
 function self.restore_action() return run(self.restore) end
 function self.apply_timer(i)
  self.timer_values=nil
  return run(function()
   A.ready(false); local d=assert(data.timers[i]); if d.ownership then assert(A.getstat('MPX_'..d.ownership)>0,'Property ownership not confirmed') end
   local slot=integer(A.getstat('MPPLY_LAST_MP_CHAR')); assert(slot==0 or slot==1,'Character unavailable')
   local before={}
   for j,f in ipairs(d.defs) do before[j]=field_read(f) end
   local values={}
   for j,f in ipairs(d.defs) do
    assert(A.getstat('MPPLY_LAST_MP_CHAR')==slot,'Character changed')
    if f.kind=='stat' then A.setstat(f.t,f.v)
    else
     local h=tunable_hash(f.t); local e=self.saved[h] or {original=before[j]}; self.saved[h]=e
     e.last=f.v
     assert(g_tunables.set_int(h,f.v)~=false,'Tunable write rejected')
     assert(integer(g_tunables.get_int(h))==f.v,'Tunable readback mismatch')
    end
    values[j]={name=tostring(f.t),value=field_read(f),target=f.v,kind=f.kind}
   end
   self.timer_values=values; return 'Applied: '..d.name
  end)
 end
 function self.refresh()
  local status={}
  status.online=safe(A.online); status.transition=safe(A.transition); status.slot=safe(A.getstat,'MPPLY_LAST_MP_CHAR')
  status.players=safe(Native.call,'NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS')
  status.activity=safe(Native.call,'NETWORK','NETWORK_IS_ACTIVITY_SESSION')
  self.session=status
 end
 function self.inspect_scripts(names)
  local rows={}; for _,n in ipairs(names) do local threads=safe(A.threads,n); rows[#rows+1]={name=n,threads=threads} end; return rows
 end
 function self.shutdown() self.magnet.shutdown(); if self.count()>0 then self.restore() end end
 return self
end
return M
