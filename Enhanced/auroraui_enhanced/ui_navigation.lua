 
local M={}
local function clamp(v,a,b)return math.max(a,math.min(b,v))end
local function center(t)return t.x+t.w/2,t.y+t.h/2 end
local function overlap(a,b,c,d)return math.min(b,d)-math.max(a,c)>0 end
function M.kind(id)
 if id:match('^nav%d+$') then return 'nav' end
 if id=='settings' or id=='close' or id=='bannerinfo' then return 'chrome' end
 if id:match(':category%d+$') or id:match(':group:%d+$') or id:match(':.*tab[:%w_%-]*$') or id:match('^overview:filter:') then return 'tab' end
 if id:match(':back$') then return 'back' end
 return 'control'
end
function M.find(items,id) for _,t in ipairs(items or {}) do if t.id==id then return t end end end
function M.first(items,zone,miny)
 local best
 for _,t in ipairs(items or {}) do
  if t.zone==zone and (not miny or t.y>=miny-1) then
   if not best or t.y<best.y-3 or (math.abs(t.y-best.y)<=3 and ((t.selected and not best.selected) or (t.selected==best.selected and t.x<best.x))) then best=t end
  end
 end
 return best
end
function M.move(items,from,dir)
 if not from then return nil end
 local x,y=center(from);local vertical=dir=='up' or dir=='down';local sign=(dir=='up' or dir=='left') and -1 or 1
 local best,score
 for _,t in ipairs(items) do
  if t.id~=from.id and t.zone==from.zone then
   local tx,ty=center(t);local primary=sign*(vertical and (ty-y) or (tx-x));local cross=math.abs(vertical and (tx-x) or (ty-y))
   local aligned=vertical and overlap(from.x,from.x+from.w,t.x,t.x+t.w) or (not vertical and overlap(from.y,from.y+from.h,t.y,t.y+t.h))
    
   if primary>3 and (vertical or aligned) then
    local s=primary+cross*(aligned and .12 or 1.7)+(aligned and 0 or 100)
    if not score or s<score then score=s;best=t end
   end
  end
 end
 return best
end
function M.parent(items,from)
 if not from or from.zone~='content' then return nil end
 local best
 for _,t in ipairs(items) do if t.zone=='content' and t.kind=='tab' and t.selected and t.y+t.h<=from.y+2 then
  if not best or t.y>best.y then best=t end
 end end
 return best
end
function M.reveal(t,scroll,max_scroll,view)
 if not t or t.zone~='content' or not view then return scroll end
 local dy=0
 if t.y<view.y+4 then dy=t.y-view.y-4 elseif t.y+t.h>view.y+view.h-4 then dy=t.y+t.h-view.y-view.h+4 end
 return clamp(scroll+dy,0,max_scroll)
end
function M.repeat_key(state,key,held,now,initial,interval)
 local t=state[key]
 if not held then state[key]=nil;return false end
 if not t then state[key]=now+(initial or 310);return true end
 if now>=t then state[key]=now+(interval or 105);return true end
 return false
end
return M
