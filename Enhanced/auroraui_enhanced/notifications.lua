 
local M={}
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function clean(message)
 local s=tostring(message or '')
 repeat
  local old=s; s=s:gsub('^%s*%[string .-%]:%d+:%s*',''):gsub('^%s*[^\r\n]-%.lua:%d+:%s*',''):gsub('^%s*%[C%]:%s*','')
  if s==old then break end
 until false
 s=s:gsub('~',''):gsub('%c',' '):match('^%s*(.-)%s*$')
 return s~='' and s or 'An unexpected error occurred'
end
local function lines(s,cap)
 local a={}
 while #s>cap and #a<1 do
  local chunk=s:sub(1,cap); local cut=chunk:match('^.*() ')
  if cut and cut>cap/2 then chunk=chunk:sub(1,cut-1) end
  a[#a+1]=chunk; s=s:sub(#chunk+1):gsub('^%s+','')
 end
 a[#a+1]=#s>cap and s:sub(1,cap-3)..'...' or s
 return a
end
function M.new(api)
 local q={}; local self={clean=clean}
 function self.clear() q={} end
 function self.count() return #q end
 function self.push(message,tone,preview)
  local now=api.clock(); if type(now)~='number' or now~=now then return false,'clock unavailable' end
  local s=clean(message); if #s>140 then s=s:sub(1,137)..'...' end
  local last=q[#q]; if not preview and last and last.message==s and now-last.start>=0 and now-last.start<500 then return false,'duplicate' end
  if preview then for i=#q,1,-1 do if q[i].preview then table.remove(q,i) end end end
  if #q>=3 then table.remove(q,1) end
  q[#q+1]={message=s,tone=tone or 'info',start=now,preview=preview==true};return true
 end
 function self.draw(now,aspect,area,animate,modal)
  if type(now)~='number' or now~=now or math.abs(now)==math.huge then return 0 end
   
   
  for i=#q,1,-1 do
   local age=now-q[i].start
   if age< -1000 or age>=4200 then table.remove(q,i) end
  end
  if #q==0 then return 0 end
  local preview
  for i=#q,1,-1 do if q[i].preview then preview=q[i];break end end
  if modal and not preview then return 0 end
  aspect=type(aspect)=='number' and aspect>=1 and aspect<=4 and aspect or 16/9
  local w=math.min(.32,.30*(16/9)/aspect); local h=.081; local gap=.011; local x,y,count=.975-w,.055,#q
   
  if area then
   local right=1-area.x-area.w; local left=area.x
   if right>=w+.025 then x=area.x+area.w+.012
   elseif left>=w+.025 then x=area.x-w-.012
   else
    local top=area.y-.008; local bottom=1-area.y-area.h-.008
    if top>=h+.006 then y=math.max(.006,area.y-h-.008); count=1
    elseif bottom>=h+.006 then y=area.y+area.h+.008; count=1
    else
      
      
     local preview;for i=#q,1,-1 do if q[i].preview then preview=i;break end end
     if preview then local n=table.remove(q,preview);q[#q+1]=n;x=math.max(.006,math.min(.975-w,area.x+area.w-w-.012));y=math.max(.006,area.y+.012);count=1
     else return 0 end
    end
   end
  end
   
   
  if modal then count=1 end
  local function rect(xx,yy,ww,hh,c,a) api.rect(xx+ww/2,yy+hh/2,ww,hh,c,a) end
  for i=1,count do
   local n=(preview and count==1) and preview or q[#q-count+i]; local age=math.max(0,now-n.start)
   local opacity=animate and clamp(math.min(1,age/180,(4200-age)/350),0,1) or 1
   if n.preview then opacity=math.max(.88,opacity) end
   local a=math.floor(opacity*255+.5); local yy=y+(i-1)*(h+gap)
   local col=api.colors[n.tone] or api.colors.info
   local bg={24,20,33}; local ba=math.floor(a*.95)
   rect(x,yy,w,h,bg,ba)
   rect(x+.004,yy+.01,.003,h-.02,col,a)
   local title=({error='AURORA / ERROR',warning='AURORA / WARNING',success='AURORA / SUCCESS'})[n.tone] or 'AURORA'
   api.text(x+.012,yy+.006,title,.25,col,false,a)
   local cap=math.max(24,math.floor(w*aspect/(.30*16/9)*54))
   for j,l in ipairs(lines(n.message,cap)) do api.text(x+.012,yy+.027+(j-1)*.021,l,.25,{245,239,255},false,a) end
   local remain=w*clamp(1-age/4200,0,1); if remain>0 then rect(x,yy+h-.003,remain,.002,col,a) end
   if not n.drawn then
    n.drawn=true
    if api.on_draw then pcall(api.on_draw,n.preview==true,n.tone,x,yy) end
   end
  end
  return count
 end
 return self
end
return M
