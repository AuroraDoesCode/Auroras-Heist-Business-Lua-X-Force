 
local M={}
local sink,clock,window,seen,count
function M.attach(fn,now)
 sink=type(fn)=='function' and fn or nil; clock=now; window=nil; seen={}; count=0
end
local function send(event,detail)
 if not sink then return end
 pcall(sink,event,tostring(detail or '-'))
end
function M.event(event,detail) send(event,detail) end
function M.detail(event,detail)
 if not sink then return end
 local ok,t=pcall(clock or function() return os.time()*1000 end)
 if not ok or type(t)~='number' or t~=t then return end
 if not window or t<window or t-window>=5000 then window=t; seen={};count=0 end
 local key=event..'|'..tostring(detail)
 if seen[key] or count>=32 then return end
 seen[key]=true;count=count+1;send(event,detail)
end
function M.wrap(kind,id,fn)
 return function(...)
  send(kind..' BEGIN',id)
  local protected=table.pack(pcall(fn,...))
  if not protected[1] then send(kind..' ERROR',id..' | '..tostring(protected[2])); error(protected[2],0) end
  local out=table.pack(table.unpack(protected,2,protected.n))
  if out[1]==false then
   local why=type(out[2])=='table' and out[2].error or out[2]
   send(kind..' REJECTED',id..' | '..(type(why)=='string' and why or 'See status'))
  else send(kind..' END',id) end
  return table.unpack(out,1,out.n)
 end
end
return M
