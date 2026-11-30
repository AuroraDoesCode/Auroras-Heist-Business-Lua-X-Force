 
local IO=require('auroraui_enhanced.profile_io');local M={}
function M.new(root,entries)
 local s={items={}};local path=root..'/activity_playlist.txt'
 local function save(t)local d={count=#t};for i,v in ipairs(t)do d['a'..i]=v end;IO.write(path,IO.encode('AURORA_PLAYLIST_1',d))end
 function s.load()local raw=IO.read(path);if not raw then return end;local d=IO.decode(raw,'AURORA_PLAYLIST_1');assert(math.tointeger(d.count) and d.count>=0 and d.count<=40,'Invalid playlist');local t={};for i=1,d.count do local n=d['a'..i];assert(math.tointeger(n) and entries[n],'Invalid animation');t[i]=n end;s.items=t end
 function s.add(v)assert(math.tointeger(v) and entries[v] and #s.items<40,'Invalid selection or playlist full');local t={table.unpack(s.items)};t[#t+1]=v;save(t);s.items=t end
 function s.remove(i)assert(s.items[i],'No selection');local t={table.unpack(s.items)};table.remove(t,i);save(t);s.items=t end
 function s.move(i,delta)local j=i+delta;assert(s.items[i] and s.items[j],'Cannot move selection');local t={table.unpack(s.items)};t[i],t[j]=t[j],t[i];save(t);s.items=t;return j end
 local ok,e=pcall(s.load);if not ok then s.error=tostring(e)end;return s
end
return M
