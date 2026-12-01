-- Local UI breadcrumbs. Never records callback arguments or game-state values.
local M={}
local LIMIT=256*1024
local function clean(v)
 return tostring(v or '-'):gsub('[%c]',' '):sub(1,1800)
end
function M.traceback(err)
 local s=tostring(err)
 if debug and type(debug.traceback)=='function' then return debug.traceback(s,2) end
 return s
end
function M.new(root,logger)
 local t={path=root..'/legacy_ui_crash_trace.log',previous=root..'/legacy_ui_crash_trace.previous.log',size=0,seq=0,enabled=true}
 local function warn(msg) if type(logger)=='function' then pcall(logger,'[Aurora UI trace] '..clean(msg)) end end
 local function rotate()
  if not io or not io.open or not os or not os.rename then return false end
  local old=io.open(t.path,'rb');if not old then return true end
  old:close();os.remove(t.previous)
  local ok,e=os.rename(t.path,t.previous);if not ok then warn('Rotation failed: '..tostring(e));return false end
  t.size=0;return true
 end
 local function write(event,detail)
  if not t.enabled then return end
  t.seq=t.seq+1
  local date=os and os.date and os.date('!%Y-%m-%dT%H:%M:%SZ') or '-'
  local row=('%s #%d %s %s\n'):format(date,t.seq,clean(event),clean(detail))
  local ok,err=pcall(function()
   if not io or not io.open then error('File IO unavailable') end
   if t.size+#row>LIMIT and not rotate() then error('Trace size limit reached') end
   local f,e=io.open(t.path,'ab');if not f then error(e or 'Cannot open trace') end
   local wrote,we=f:write(row);local closed,ce=f:close()
   if not wrote or not closed then error(we or ce or 'Trace write failed') end
   t.size=t.size+#row
  end)
  if not ok then t.enabled=false;warn(err) end
 end
 function t.event(event,detail) write(event,detail) end
 function t.guard(event,fn,...)
  local result=table.pack(xpcall(fn,M.traceback,...))
  if not result[1] then write('ERROR '..event,result[2]);warn(event..': '..tostring(result[2])) end
  return table.unpack(result,1,result.n)
 end
 function t.action(id,fn,...)
  write('ACTION BEGIN',id)
  local result=table.pack(t.guard('action '..id,fn,...))
  if not result[1] then error(result[2],0) end
  write('ACTION END',id)
  return table.unpack(result,2,result.n)
 end
 function t.sample(context,verbose)
  local now=os and os.time and os.time() or 0
  local changed=context~=t.context
  t.sampling=changed or (now>0 and (not t.last or now<t.last or now-t.last>=(verbose and 1 or 5)))
  if t.sampling then t.context=context;t.last=now;write('FRAME BEGIN',context) end
 end
 function t.stage(name,detail) if t.sampling then write(name,detail) end end
 function t.finish(detail) if t.sampling then write('FRAME END',detail) end;t.sampling=false end
 local ok,result=pcall(rotate)
 if not ok or not result then t.enabled=false;warn('Trace startup failed; console errors only') end
 write('SESSION START','Legacy v2.0 Native HUD; UI trace only')
 return t
end
return M
