 
 
 
local M={}
local unpack_args=table.unpack or unpack
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
function M.new(opts)
 opts=opts or {}
 local clock=opts.clock or function() return g_os.time_ms() end
 local report=opts.report or function(name,err)
  if g_gui and type(g_gui.add_toast)=='function' then g_gui.add_toast("scheduler '"..tostring(name).."' error: "..tostring(err),1) end
 end
 local budget=opts.budget or math.huge
 assert(budget==math.huge or (finite(budget) and budget>=1 and budget%1==0),'Invalid worker budget')
 local s={};local registry,order={},{};local sealed,ticking,closing=false,false,false;local last_clock
 local function notify(name,err) pcall(report,name,err) end
 local function forget(name)
  local e=registry[name];if not e then return false end
  registry[name]=nil
  for i=#order,1,-1 do if order[i]==name then table.remove(order,i);break end end
  if coroutine.close and coroutine.status(e.co)~='running' then
   local ok,closed,err=pcall(coroutine.close,e.co)
   if not ok or closed==false then notify(name,ok and err or closed) end
  end
  return true
 end
 function s.spawn(name,fn,...)
  if sealed or closing or registry[name] then return false end
  assert(type(name)=='string' and name~='' and type(fn)=='function','Invalid worker')
  registry[name]={co=coroutine.create(fn),args={...},n=select('#',...)};order[#order+1]=name;return true
 end
 function s.is_running(name) return registry[name]~=nil end
 function s.count() return #order end
 function s.seal() sealed=true end
 function s.kill(name)
   
  if ticking or closing then return false end
  closing=true;local removed=forget(name);closing=false;return removed
 end
 function s.kill_all()
  if ticking or closing then return false end
  closing=true;for i=#order,1,-1 do forget(order[i]) end;closing=false;return true
 end
 function s.tick(now)
  if ticking or closing then return false,'Reentrant scheduler tick' end
  if now==nil then local ok,v=pcall(clock);if ok then now=v end end
  if not finite(now) then return false,'Clock unavailable' end
  if last_clock and now<last_clock then
    
   for _,e in pairs(registry) do e.resume_at=nil end
  end
  last_clock=now;ticking=true
  local names={};for i,n in ipairs(order) do names[i]=n end
  local resumed=0
  for _,name in ipairs(names) do
   local e=registry[name]
   if e and (not e.resume_at or now>=e.resume_at) then
     
     
    for i,n in ipairs(order) do if n==name then table.remove(order,i);break end end
    order[#order+1]=name
    local ok,value
    if e.started then ok,value=coroutine.resume(e.co)
    else e.started=true;ok,value=coroutine.resume(e.co,unpack_args(e.args,1,e.n));e.args=nil end
    resumed=resumed+1
    if not ok then
     local detail=value
     if debug and type(debug.traceback)=='function' then local good,trace=pcall(debug.traceback,e.co,tostring(value));if good then detail=trace end end
     notify(name,detail);forget(name)
    elseif coroutine.status(e.co)=='dead' then forget(name)
    elseif finite(value) and value>0 then
      
     local good,after=pcall(clock);if not good or not finite(after) or after<now then after=now end
     e.resume_at=after+value
    else e.resume_at=nil end
    if resumed>=budget then break end
   end
  end
  ticking=false;return true,resumed
 end
 return s
end
return M
