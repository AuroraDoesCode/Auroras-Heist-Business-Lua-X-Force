 
local M={}
function M.read(path)
 local f=io.open(path,'rb') or io.open(path..'.bak','rb'); if not f then return nil end
 local raw=f:read(16385); f:close(); assert(raw and #raw<=16384,'Invalid save size'); return raw
end
function M.write(path,raw)
 assert(type(raw)=='string' and #raw<=16384,'Invalid save size')
 local f=assert(io.open(path..'.tmp','wb'),'Cannot open save'); local ok,e=f:write(raw); local closed,ce=f:close(); assert(ok,e); assert(closed,ce)
 local old=io.open(path,'rb'); if old then old:close(); os.remove(path..'.bak'); assert(os.rename(path,path..'.bak')) end
 local committed,err=os.rename(path..'.tmp',path); if not committed then os.rename(path..'.bak',path); os.remove(path..'.tmp'); error(err or 'Save failed') end
end
function M.decode(raw,header)
 assert(raw,'Save not found'); local first,body=raw:match('^([^\r\n]+)\r?\n(.*)$'); assert(first==header,'Save model or format mismatch'); local d={}
 for line in body:gmatch('[^\r\n]+') do local k,v=line:match('^([%w_]+) (%-?%d+)$'); v=tonumber(v); assert(k and math.tointeger(v) and not d[k],'Invalid or duplicate save record'); d[k]=v end
 return d
end
function M.encode(header,d)
 local keys={}; for k in pairs(d) do keys[#keys+1]=k end; table.sort(keys); local lines={header}
 for _,k in ipairs(keys) do assert(k:match('^[%w_]+$') and math.tointeger(d[k]),'Invalid save record'); lines[#lines+1]=k..' '..d[k] end
 return table.concat(lines,'\n')..'\n'
end
return M
