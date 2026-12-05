 
 
local PROJECT_ROOT = [[C:/X-Folder/lua]]
local module_name = "auroraui_enhanced.heists.init"
local roots = {}
local source = debug and debug.getinfo and debug.getinfo(1, "S").source or ""
if source:sub(1,1) == "@" then
    local folder = source:sub(2):match("^(.*[/\\])")
    if folder then roots[#roots+1] = folder end
end
roots[#roots+1] = PROJECT_ROOT
local paths = {}
for _, root in ipairs(roots) do
    root = root:gsub("\\", "/"):gsub("/+$", "")
    paths[#paths+1] = root .. "/?.lua"
    paths[#paths+1] = root .. "/?/init.lua"
end
package.path = table.concat(paths, ";") .. ";" .. package.path
 
local module_file = package.searchpath(module_name, package.path)
if not module_file and not package.preload[module_name] and not package.loaded[module_name] then
    error("AuroraUI modules missing. Extract auroraui_enhanced into " .. PROJECT_ROOT ..
        " or set PROJECT_ROOT to its parent folder. Expected auroraui_enhanced/heists/init.lua", 0)
end
local heist_factory = require(module_name)
assert(type(heist_factory) == "function", "Invalid AuroraUI heist module")
local heist_page_factory = require("auroraui_enhanced.pages.heists")
assert(type(heist_page_factory) == "function", "Invalid AuroraUI heist page module")
 
 
 
g_lua.register()
local NAME = 'AuroraUI'
local S = {visible=false, stopping=false, unload_requested=false, debug=true,
    page=1, scroll=0, max_scroll=0, focus=nil, mx=nil, my=nil, down=false,
    ready=false, keys={}, keyboard_mode=false, popup=nil, drag=nil, dx=0, dy=0, quality=2, rect_count=0, peak_rects=0,
    show_banner=true, sprites=true, animations=true, motion={}, motion_dt=1/60, sprite_count=0, extra_sprites=0, small_sprites=0, peak_sprites=0, panel_sprites=0, status='Ready', hits={}, focusables={}, preset=1,
    flags={}}
local W,H=1240,760
local Nav=require("auroraui_enhanced.ui_navigation")
local Input={held={},repeat_state={},clock=0,blocked=false,chord=false,controller=false}
S.navitems={}
S.theme=1; S.size=2
S.version='v2.0 Native HUD | R103'
local C={white={249,244,255},muted={179,161,204},dim={129,111,156},
    top={10,8,18},bottom={79,15,122},border={106,53,157},panel={25,15,42},
    panel2={37,17,59},button={62,31,99},hover={105,48,158},field={37,20,61},
    accent={193,53,230},pink={245,169,184},blue={91,206,250},green={119,230,177},
    warn={238,177,100},black={0,0,0}}
local function log(s)
    if S.trace then S.trace.event('DEBUG',tostring(s)) end
    if S.debug and g_logger and type(g_logger.log_info)=='function' then pcall(g_logger.log_info,'['..NAME..'] '..tostring(s)) end
end
local function read(fn,...) if type(fn)=='function' then local ok,v=pcall(fn,...); if ok then return v end end end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function yes(v) return v==true or v==1 end
local function mix(a,b,t) return {math.floor(a[1]+(b[1]-a[1])*t+.5),math.floor(a[2]+(b[2]-a[2])*t+.5),math.floor(a[3]+(b[3]-a[3])*t+.5)} end
 
local budget=require('auroraui_enhanced.ui_render_budget')
local rect_args,text_args
local function native_rect(x,y,w,h,c,a)
    if S.counting then S.rect_count=S.rect_count+1 end
    local r,g,b=table.unpack(c); a=a or 255
    if rect_args==8 then return UI.DRAW_RECT(x,y,w,h,r,g,b,a) end
    if rect_args==9 then return UI.DRAW_RECT(x,y,w,h,r,g,b,a,false) end
    local ok,e=pcall(UI.DRAW_RECT,x,y,w,h,r,g,b,a)
    if ok then rect_args=8; return end
    ok,e=pcall(UI.DRAW_RECT,x,y,w,h,r,g,b,a,false)
    if not ok then error(e) end; rect_args=9
end
local function native_text(x,y,s,scale,c,center,alpha,font)
    if S.counting then S.text_count=S.text_count+1 end
    s=budget.trim(s,99)  
    UI.SET_TEXT_FONT(font or 0); UI.SET_TEXT_SCALE(0.0,scale)
    UI.SET_TEXT_COLOUR(c[1],c[2],c[3],alpha or 255); UI.SET_TEXT_CENTRE(center==true)
    UI.BEGIN_TEXT_COMMAND_DISPLAY_TEXT('STRING')
    UI.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME(s)
    if text_args==2 then return UI.END_TEXT_COMMAND_DISPLAY_TEXT(x,y) end
    if text_args==3 then return UI.END_TEXT_COMMAND_DISPLAY_TEXT(x,y,0) end
    local ok,e=pcall(UI.END_TEXT_COMMAND_DISPLAY_TEXT,x,y)
    if ok then text_args=2; return end
    ok,e=pcall(UI.END_TEXT_COMMAND_DISPLAY_TEXT,x,y,0)
    if not ok then error(e) end; text_args=3
end
local V={aspect=16/9,scale=.001,ox=0,oy=0,clip=nil,occlusion=nil}
 
 
local function obscured(x,y,w,h)
    local p=V.occlusion
    return p~=nil and x<p.x+p.w and x+w>p.x and y<p.y+p.h and y+h>p.y
end
local DROP_ROWS=7
local function popup_filter(p)
    local list={}; local q=(p.query or ''):lower()
    for i,v in ipairs(p.items) do
        if q=='' or tostring(v):lower():find(q,1,true) then list[#list+1]=i end
    end
    p.matches=list
    p.pages=math.max(1,math.ceil(#list/DROP_ROWS))
    p.page=clamp(p.page or 1,1,p.pages)
end
local function popup_rect(p)
    if not p or not p.x or not p.y or not p.w then return nil end
    local count=#(p.matches or p.items)
    local rows=math.max(1,math.min(DROP_ROWS,count))
    local h=46+rows*34+42
    local w=math.min(W-110,math.max(p.w,300))
    local x=clamp(p.x,90,W-16-w)
    local y=p.y
    if y+h>H-48 and p.y-38-h>=76 then y=p.y-38-h end
    return {x=x,y=clamp(y,76,H-48-h),w=w,h=h}
end
local function popup_page(p,delta)
    p.page=clamp(p.page+delta,1,p.pages)
    local i=p.matches[(p.page-1)*DROP_ROWS+1]
    S.focus=i and ('option'..i) or nil
end
local function popup_query(p,q)
    p.query=q; p.page=1; popup_filter(p); popup_page(p,0)
end
local function layout()
    local a=read(GRAPHICS and GRAPHICS.GET_ASPECT_RATIO,false)
    if type(a)=='number' and a>=1 and a<=4 then V.aspect=a end
    V.scale=math.min(({.70,.80,.90})[S.size]/H,.94*V.aspect/W)
    local nx,ny=W*V.scale/V.aspect,H*V.scale
    V.ox=clamp((1-nx)/2+S.dx,0,1-nx); V.oy=clamp((1-ny)/2+S.dy,0,1-ny)
    S.dx,S.dy=V.ox-(1-nx)/2,V.oy-(1-ny)/2
end
local function bounds(x,y,w,h)
    local c=V.clip; if not c then return x,y,w,h end
    local x2,y2=math.min(x+w,c.x+c.w),math.min(y+h,c.y+c.h)
    x,y=math.max(x,c.x),math.max(y,c.y); return x,y,x2-x,y2-y
end
local function fill(x,y,w,h,c,a)
    x,y,w,h=bounds(x,y,w,h); if w<=0 or h<=0 then return end
    local o=V.occlusion
    if o and x>=o.x and y>=o.y and x+w<=o.x+o.w and y+h<=o.y+o.h then return end
    native_rect(V.ox+(x+w/2)*V.scale/V.aspect,V.oy+(y+h/2)*V.scale,w*V.scale/V.aspect,h*V.scale,c,a)
end
 
 
 
local T={frame=0,dicts={},args=nil,failed=false}
local function sprite_begin()
    T.frame=T.frame+1; S.sprite_count=0; S.extra_sprites=0; S.small_sprites=0; S.panel_sprites=0; S.corner_sprites=0
end
local function sprite_ready(dict)
    if not S.sprites or T.failed or type(UI.DRAW_SPRITE)~='function' then return false end
    if type(UI.HAS_STREAMED_TEXTURE_DICT_LOADED)~='function' or type(UI.REQUEST_STREAMED_TEXTURE_DICT)~='function' then return false end
    local d=T.dicts[dict]
    if not d then d={frame=-1,next_request=0}; T.dicts[dict]=d end
    if d.frame==T.frame then return d.ready end
    d.frame=T.frame
    d.ready=yes(read(UI.HAS_STREAMED_TEXTURE_DICT_LOADED,dict))
    if not d.ready and T.frame>=d.next_request then
        d.next_request=T.frame+60
        local ok,result=pcall(UI.REQUEST_STREAMED_TEXTURE_DICT,dict,false)
        if not ok or result==false then ok,result=pcall(UI.REQUEST_STREAMED_TEXTURE_DICT,dict) end
        if ok and result~=false then d.requested=true end
    end
    return d.ready
end
local function sprite(dict,name,x,y,w,h,c,angle,a)
    if w<=0 or h<=0 then return false end
    local bx,by,bw,bh=bounds(x,y,w,h)
    if bx~=x or by~=y or bw<w-0.0001 or bh<h-0.0001 then return false end
     
    if obscured(x,y,w,h) then return true end
    if not sprite_ready(dict) then return false end
    local args={dict,name,V.ox+(x+w/2)*V.scale/V.aspect,V.oy+(y+h/2)*V.scale,w*V.scale/V.aspect,h*V.scale,angle or 0,c[1],c[2],c[3],a or 255,false,0}
    local function call(n)
        local ok,r=pcall(UI.DRAW_SPRITE,table.unpack(args,1,n)); return ok and r~=false
    end
    if T.args then
        if not call(T.args) then T.failed=true; log('Sprite draw failed; rectangle fallback active'); return false end
    else
        for _,n in ipairs({11,12,13}) do if call(n) then T.args=n; break end end
        if not T.args then T.failed=true; log('Unsupported DRAW_SPRITE signature; rectangle fallback active'); return false end
    end
    S.sprite_count=S.sprite_count+1; return true
end
local function sprite_release(step)
    local all_ok=true
    for dict,d in pairs(T.dicts) do
        if d.requested then
            if step then
                local ok,v=pcall(UI.SET_STREAMED_TEXTURE_DICT_AS_NO_LONGER_NEEDED,dict)
                if not ok or v==false then all_ok=false; log("Texture release unverified: "..dict.." | "..tostring(v)); step("texture "..dict.." unverified") else step("texture "..dict.." released") end
            else read(UI.SET_STREAMED_TEXTURE_DICT_AS_NO_LONGER_NEEDED,dict) end
        end
    end
    T.dicts={}
    return all_ok
end
local function set_sprites(v)
    S.sprites=v==true; T.failed=false; T.args=nil
    if not S.sprites then sprite_release() end
end
 
 
 
local function rounded(x,y,w,h,r,c,a)
    if w<=0 or h<=0 then return end
    r=math.min(r,w/2,h/2)
    if r<2 or h<=6 then fill(x,y,w,h,c,a); return end
    local bx,by,bw,bh=bounds(x,y,w,h)
    if bw<=0 or bh<=0 then return end
    local quota=88
    if (a==nil or a==255) and r>=4 and (S.corner_sprites or 0)+4<=quota
        and S.sprite_count+4<=150 and bx==x and by==y and bw>=w-.0001 and bh>=h-.0001
        and not obscured(x,y,w,h) and sprite_ready('mpinventory') then
        local d=2*r/.78
        local clip=V.clip;V.clip=nil
        local ok=sprite('mpinventory','in_world_circle',x+r-d/2,y+r-d/2,d,d,c)
            and sprite('mpinventory','in_world_circle',x+w-r-d/2,y+r-d/2,d,d,c)
            and sprite('mpinventory','in_world_circle',x+r-d/2,y+h-r-d/2,d,d,c)
            and sprite('mpinventory','in_world_circle',x+w-r-d/2,y+h-r-d/2,d,d,c)
        V.clip=clip
        if ok then
            S.corner_sprites=(S.corner_sprites or 0)+4
            fill(x+r,y,w-2*r,h,c,a)
            fill(x,y+r,w,h-2*r,c,a)
            return
        end
    end
    local n=2
    local step=r/n
    for i=0,n-1 do
        local dy=r-(i+.5)*step
        local inset=r-math.sqrt(math.max(0,r*r-dy*dy))
        fill(x+inset,y+i*step,w-2*inset,step,c,a)
        fill(x+inset,y+h-(i+1)*step,w-2*inset,step,c,a)
    end
    fill(x,y+r,w,h-2*r,c,a)
end
local function framed(x,y,w,h,r,c,edge)
    if r>=4 then
        rounded(x,y,w,h,r,edge or C.border)
        rounded(x+1,y+1,w-2,h-2,math.max(2,r-1),c)
    else
        fill(x,y,w,h,edge or C.border)
        fill(x+1,y+1,w-2,h-2,c)
    end
end
local function gradient(x,y,w,h,r,a,b,n)
    if w<=0 or h<=0 then return end
    r=math.min(r,w/2,h/2)
    n=math.max(5,n or 10)
    local function band(y0,y1,inset)
        if y1>y0 then fill(x+inset,y+y0,w-2*inset,y1-y0,mix(a,b,(y0+y1)/(2*h))) end
    end
    local cap=r*.24; local shoulder=r*.56
    band(0,cap,r*.48); band(cap,shoulder,r*.14)
    for i=0,n-5 do band(shoulder+i*(h-2*shoulder)/(n-4),shoulder+(i+1)*(h-2*shoulder)/(n-4),0) end
    band(h-shoulder,h-cap,r*.14); band(h-cap,h,r*.48)
end
local TextFit=require("auroraui_enhanced.ui_text_fit")
local function label(x,cy,s,size,c,center,maxw,font)
    s=tostring(s or ''):gsub('~',''):gsub('%c',' ')
    font=font or 0
    if size<=17 then size=size*.94 end
    local clip=V.clip
    if clip then
        local available=center and 2*math.min(x-clip.x,clip.x+clip.w-x) or clip.x+clip.w-x
        maxw=math.min(maxw or available,available)
    end
    if maxw and maxw<=0 then return end
    if maxw then s,size=TextFit.fit(s,size,maxw,font) else s=budget.trim(s,99) end
    local scale=size*.021*(V.scale/.00105)
    if clip and (cy-size/2<clip.y or cy+size/2>clip.y+clip.h or x<clip.x or x>clip.x+clip.w) then return end
    local tw=TextFit.width(s,size,font)
    local lx=center and x-tw/2 or x
     
     
    if obscured(lx-3,cy-size*.40,tw+6,size*1.18) then return end
    native_text(V.ox+x*V.scale/V.aspect,V.oy+(cy-size*.58)*V.scale,s,scale,c or C.white,center,nil,font)
end
local function inside(x,y,w,h) return S.mx and S.my and S.mx>=x and S.mx<x+w and S.my>=y and S.my<y+h end
local function hit(id,x,y,w,h,fn,adjust,kind,selected)
    local zone=S.drawing_popup and 'popup' or V.clip and 'content' or id:match('^nav%d+$') and 'nav' or 'chrome'
    local full={id=id,x=x,y=y,w=w,h=h,run=fn,adjust=adjust,kind=kind or Nav.kind(id),selected=selected,zone=zone}
    S.navitems[#S.navitems+1]=full
    local bx,by,bw,bh=bounds(x,y,w,h); if bw<=0 or bh<=0 then return false end
    local item={id=id,x=bx,y=by,w=bw,h=bh,run=fn,adjust=adjust,kind=full.kind,zone=zone}
    S.hits[#S.hits+1]=item; S.focusables[#S.focusables+1]=item
    return not V.occlusion and not S.keyboard_mode and inside(bx,by,bw,bh)
end
local function active(id,hover) return not V.occlusion and (hover or (S.keyboard_mode and S.focus==id)) end
 
local function motion(id, target)
    local a=S.motion[id]
    if not a then a={value=target,frame=T.frame}; S.motion[id]=a end
    if not S.animations or S.quality~=2 or T.frame-a.frame>1 then
        a.value=target
    elseif a.frame~=T.frame then
        local rate=1-math.exp(-S.motion_dt*20)
        a.value=a.value+(target-a.value)*rate
        if math.abs(a.value-target)<.005 then a.value=target end
    end
    a.frame=T.frame
    return a.value
end
local function hover_amount(id,hot)
    return motion('hover:'..S.page..':'..id,hot and 1 or 0)
end
local notices=require('auroraui_enhanced.notifications').new({
    clock=function() return read(g_os and g_os.time_ms) end,
    rect=native_rect,text=native_text,
    on_draw=function(preview,tone,x,y)
        if S.trace then S.trace.event('NOTIFICATION DRAW',string.format('preview=%s tone=%s x=%.3f y=%.3f',tostring(preview),tostring(tone),x,y)) end
    end,
    colors={info=C.accent,success=C.green,warning=C.warn,error={244,105,117}}
})
local function note(s,tone,quiet)
    S.status=notices.clean(s); log(s)
    if not quiet then S.event_log=S.event_log or {};table.insert(S.event_log,1,S.status);if #S.event_log>40 then table.remove(S.event_log)end end
    if S.notifications and not S.stopping and not quiet then
        if not tone and (S.status:match("^Error:") or S.status:find(": Error:",1,true)) then tone="error" end
        notices.push(s,tone)
    end
end
local function demo(s) return function() note(s..' (preview only)') end end
 
 
local function circle_sprite(cx,cy,diameter,c)
    local size=diameter/0.78
    return sprite('mpinventory','in_world_circle',cx-size/2,cy-size/2,size,size,c)
end
 
 
 
local function native_accent_surface(x,y,w,h,base,tint,alpha)
    if S.sprite_count+5>172 or w<30 or h<18 or obscured(x,y,w,h) or not sprite_ready('commonmenu') or not sprite_ready('mpinventory') then return false end
    local r=math.min(7,h*.22,w*.2)
    local bx,by,bw,bh=bounds(x,y,w,h)
    if bx~=x or by~=y or bw<w-.0001 or bh<h-.0001 then return false end
    local a=(alpha or 255)/255
    local left=mix(base,tint,a); local right=mix(base,mix(C.black,tint,.70),a)
     
     
    local saved=V.clip; V.clip=nil
    local ok=circle_sprite(x+r,y+r,2*r,left) and circle_sprite(x+r,y+h-r,2*r,left)
        and circle_sprite(x+w-r,y+r,2*r,right) and circle_sprite(x+w-r,y+h-r,2*r,right)
    V.clip=saved
    if not ok then return false end
    fill(x,y+r,r,h-2*r,left)
    fill(x+w-r,y+r,r,h-2*r,right)
    fill(x+r,y,w-2*r,h,base)
    return sprite('commonmenu','gradient_nav',x+r,y,w-2*r,h,tint,0,alpha or 255)
end
 
 
local function sprite_button(x,y,w,h,top,bottom)
    if S.render_tier~=0 or not S.sprites or T.failed or obscured(x,y,w,h) or h<20 or w<40 then return false end
    local r=math.min(7,h*.21,w*.25)
    local d=2*r
    local pad=r/0.78-r
    local bx,by,bw,bh=bounds(x-pad,y-pad,w+2*pad,h+2*pad)
    if bx~=x-pad or by~=y-pad or bw<w+2*pad-.0001 or bh<h+2*pad-.0001 then return false end
    if not sprite_ready('mpinventory') then return false end
    if not circle_sprite(x+r,y+r,d,top) then return false end
    if not circle_sprite(x+w-r,y+r,d,top) then return false end
    if not circle_sprite(x+r,y+h-r,d,bottom) then return false end
    if not circle_sprite(x+w-r,y+h-r,d,bottom) then return false end
    fill(x+r,y,w-2*r,r,top)
    local n=S.quality==2 and 5 or 3
    local middle=(h-2*r)/n
    for i=0,n-1 do
        fill(x,y+r+i*middle,w,middle,mix(top,bottom,(i+.5)/n))
    end
    fill(x+r,y+h-r,w-2*r,r,bottom)
    return true
end
 
local function soft_surface(x,y,w,h,c)
     
     
    if w<=0 or h<=0 then return true end
    local r=math.min(7,h*.23,w*.23)
    if r<2 then fill(x,y,w,h,c);return true end
    local inset=r*.42
    fill(x+inset,y,w-2*inset,r*.65,c)
    fill(x,y+r*.65,w,h-r*1.30,c)
    fill(x+inset,y+h-r*.65,w-2*inset,r*.65,c)
    return true
end
 
local function xforce_surface(x,y,w,h,fade)
    local r=math.min(7,h*.22,w*.2)
    local left=mix(C.accent_top,C.white,(fade or 0)*.10)
    local right=mix(C.accent_bottom,C.white,(fade or 0)*.10)
    rounded(x,y,w,h,r,left)
    rounded(x+w-2*r,y,2*r,h,r,right)
    local span=w-2*r
    for i=0,11 do
        fill(x+r+i*span/12,y,span/12,h,mix(left,right,(i+.5)/12))
    end
    return true
end
local function button(id,x,y,w,h,title,fn,primary)
    local over=hit(id,x,y,w,h,fn,nil,nil,primary==true)
    local focused=not V.occlusion and S.keyboard_mode and S.focus==id
    local hot=active(id,over)
    local fade=hover_amount(id,over or focused and primary~=true)
    if S.theme==6 and primary then
        xforce_surface(x,y,w,h,fade)
    elseif S.page==1 and id:match('^overview:') then
         
        rounded(x,y,w,h,7,primary and mix(C.accent_bottom,C.accent_top,.7+fade*.3) or mix(C.button,C.hover,focused and .46 or fade))
    elseif primary then
        local top=mix(C.accent_top,mix(C.accent_top,C.white,.16),fade)
        local bottom=mix(C.accent_bottom,mix(C.accent_bottom,C.accent_top,.35),fade)
         
        if not native_accent_surface(x,y,w,h,C.black,top,255) then
            if not sprite_button(x,y,w,h,top,bottom) then gradient(x,y,w,h,7,top,bottom,5) end
        end
    else
        local color=mix(C.button,C.hover,focused and .46 or fade)
        if not soft_surface(x,y,w,h,color) then rounded(x,y,w,h,7,color) end
        
    end
    label(x+w/2,y+h/2,title,17,C.white,true,w-12)
end
local function capsule(x,y,w,h,c)
    local r=h/2
    if S.sprite_count+2<=172 and w>=h and circle_sprite(x+r,y+r,h,c) then
        if circle_sprite(x+w-r,y+r,h,c) then
            fill(x+r,y,w-h,h,c)
            return
        end
    end
    rounded(x,y,w,h,7,c)
end
local function toggle(id,x,y,w,title,get,set)
    local value=get(); local fn=function() set(not get()) end
    local hot=active(id,hit(id,x,y,w,32,fn))
    local tw,th=42,20; local tx=x+w-tw-2
    if hot then fill(x,y,w,32,C.hover) end
    local progress=motion('switch:'..S.page..':'..id,value and 1 or 0)
    capsule(tx,y+6,tw,th,mix(mix(C.field,C.muted,.25),C.accent,progress))
    local kx,ky=tx+4+20*progress,y+9
    local knob=mix(C.muted,C.white,progress)
    if not circle_sprite(kx+7,ky+7,14,knob) then
        for j=0,5 do
            local h=14/6; local dy=(j+.5)*h-7
            local half=math.sqrt(49-dy*dy)
            fill(kx+7-half,ky+j*h,2*half,h,knob)
        end
    end
    label(x+3,y+16,title,16,hot and C.white or C.muted,false,w-tw-10)
end
local function flag(id) return function() return S.flags[id]==true end,function(v) S.flags[id]=v; note(id..': '..(v and 'On' or 'Off')) end end
 
local function field_surface(x,y,w,h,c,focused,quiet)
    if not soft_surface(x,y,w,h,c) then rounded(x,y,w,h,6,c) end
    if focused or not quiet then fill(x+5,y+1,w-10,1,focused and C.accent or C.border) end
end
local function dropdown(id,x,y,w,items,get,set)
    local n=#items
    local selected=math.tointeger(get() or 0) or 0
    local function choose(d)
        if n>0 then set((clamp(selected,1,n)-1+d)%n+1) end
    end
    local function open()
        if S.popup and S.popup.id==id then S.popup=nil; return end
        if n==0 then return end
        local p={id=id,items=budget.copy(items),get=get,set=set,x=x,y=y+38,w=w,page=1,query='',valid=true}
        popup_filter(p)
        local i=clamp(selected,1,n); p.page=(i-1)//DROP_ROWS+1
        S.popup=p; S.focus='option'..i
    end
    local over=n>0 and hit(id,x,y,w,36,open,choose,'dropdown') or false
    local opened=S.popup and S.popup.id==id
    local hot=active(id,over) or opened
    field_surface(x,y,w,36,mix(C.field,C.hover,hover_amount(id,hot)),hot)
    fill(x+w-34,y+7,1,22,C.border)
    label(x+12,y+18,tostring(items[selected] or (n==0 and 'No options available' or 'Select an option')),16,n==0 and C.dim or C.white,false,w-48)
    if not sprite('commonmenu','arrowright',x+w-24,y+11,14,14,C.muted,opened and 270 or 90) then label(x+w-17,y+18,opened and '^' or 'v',17,C.muted,true) end
    if opened then
        local p=S.popup
        p.x,p.y,p.w=x,y+38,w; p.get,p.set=get,set
         
        local _,_,bw,bh=bounds(x,y,w,36)
        if n==0 or bw<=0 or bh<36 then S.popup=nil; return end
        local changed=#p.items~=n
        if not changed and p.items~=items then for i=1,n do if p.items[i]~=items[i] then changed=true; break end end end
        if changed then p.items=budget.copy(items) end
        if changed then popup_query(p,p.query) end
        p.valid=true
    end
end
local function stepper(id,x,y,w,get,set,step,lo,hi)
    local function adjust(d) set(clamp(get()+d*step,lo,hi)) end
    local field=w-84
    local over=hit(id,x,y,field,34,function() end,adjust,'stepper')
    field_surface(x,y,field,34,C.field,active(id,over),true)
    label(x+11,y+17,tostring(get())..'%',17,C.white,false,field-20)
    button(id..'-',x+field+5,y,36,34,'-',function() adjust(-1) end)
    button(id..'+',x+field+44,y,40,34,'+',function() adjust(1) end)
end
 
local function card_surface(x,y,w,h)
    framed(x,y,w,h,12,C.panel,C.border)
    return true
end
local function panel(x,y,w,h,title,fn)
    if not card_surface(x,y,w,h) then framed(x,y,w,h,10,C.panel,C.border) end
    fill(x+14,y+15,3,23,C.accent)
    label(x+25,y+25,title,23,C.white,false,w-40,4)
    fill(x+14,y+45,w-28,1,C.border)
    if V.clip then S.panel_bottom=math.max(S.panel_bottom or 0,y+h) end
    fn(x+14,y+56,w-28)
end
 
local pages={[1]='Overview',[2]='Player',[3]='Vehicles',[4]='Businesses',[6]='Heists',[7]='Casino',[8]='Online',[9]='Settings',[10]='World',[11]='Extras',[12]='Find',[13]='Credits'}
local nav_order={1,2,3,10,4,6,7,8,11,12,9,13}
 
local function line(x1,y1,x2,y2,c)
    local dx,dy=x2-x1,y2-y1
    if math.abs(dx)<.1 then fill(x1-1,math.min(y1,y2),2,math.abs(dy)+1,c); return end
    if math.abs(dy)<.1 then fill(math.min(x1,x2),y1-1,math.abs(dx)+1,2,c); return end
    local n=math.max(1,math.ceil(math.max(math.abs(dx),math.abs(dy))/(S.render_tier==0 and 1.6 or 2.1)))
    for i=0,n do fill(x1+dx*i/n-1,y1+dy*i/n-1,2.3,2.3,c) end
end
local nav_sprites={
     
    [2]={'mpinventory','mp_specitem_ped',34},
    [3]={'mpinventory','mp_specitem_car',36},
    [4]={'mpinventory','mp_specitem_cash',34},
    [5]={'mpinventory','mp_specitem_package',36},
    [6]={'commonmenutu','custom_mission',40},
     
    [8]={'mpleaderboard','leaderboard_globe_icon',42},
     
}
local function icon(i,x,y,c)
     
     
    if S.page==1 and not sprite_ready('mpinventory') then
        local names={[1]='HOME',[2]='SELF',[3]='AUTO',[4]='BIZ',[6]='HEIST',[7]='CASINO',[8]='NET',[9]='SET',[10]='WORLD',[11]='TOOLS',[12]='FIND',[13]='CRED'}
        label(x,y,names[i] or '?',13,c,true,52); return
    end
    local asset=nav_sprites[i]
    if asset then
        local size=asset[3] or 38
        if sprite(asset[1],asset[2],x-size/2,y-size/2,size,size,c) then return end
    end
    if i==10 then
        line(x-12,y+9,x-3,y-6,c);line(x-3,y-6,x+3,y+3,c);line(x+3,y+3,x+7,y-2,c);line(x+7,y-2,x+12,y+9,c);line(x-12,y+9,x+12,y+9,c)
        if not circle_sprite(x+8,y-10,4,c) then fill(x+6,y-12,4,4,c) end;return
    elseif i==12 and (S.page~=1 or sprite_ready('shared')) then
         
         
        if not sprite('shared','emptydot_32',x-22,y-22,40,40,c) then
            for j=0,11 do local a,b=j*math.pi/6,(j+1)*math.pi/6;line(x-2+8*math.cos(a),y-2+8*math.sin(a),x-2+8*math.cos(b),y-2+8*math.sin(b),c) end
        end
        line(x+4,y+4,x+12,y+12,c);return
    end
     
    local shapes={
        {{-11,-9,22,2},{-9,-7,2,17},{7,-7,2,17},{-9,10,18,2},{-3,2,6,10},{-13,-12,26,2}},
        {{-4,-12,8,2},{-5,-10,10,6},{-3,-4,6,2},{-8,1,16,2},{-10,3,2,9},{8,3,2,9},{-10,12,20,2}},
        {{-8,-9,16,2},{-10,-7,2,5},{8,-7,2,5},{-12,-2,24,2},{-12,0,2,9},{10,0,2,9},{-12,9,24,2},{-9,11,4,3},{5,11,4,3}},
        {{-10,-12,20,2},{-10,10,20,2},{-10,-10,2,20},{8,-10,2,20},{-5,-6,10,2},{-5,0,10,2},{-5,6,10,2}},
        {{-11,-10,22,2},{-11,10,22,2},{-11,-8,2,18},{9,-8,2,18},{-9,-1,18,2},{-1,-10,2,10}},
        {{-12,-7,24,2},{-12,10,24,2},{-12,-5,2,15},{10,-5,2,15},{-5,-12,10,2},{-5,-10,2,3},{3,-10,2,3},{-10,0,20,2}},
        {{-11,-11,22,2},{-11,9,22,2},{-11,-9,2,18},{9,-9,2,18},{-6,-6,3,3},{3,-6,3,3},{-1,-1,3,3},{-6,3,3,3},{3,3,3,3}},
        {{-7,-12,14,2},{-12,-7,2,14},{10,-7,2,14},{-7,10,14,2},{-1,-12,2,24},{-12,-1,24,2},{-9,-10,2,3},{7,7,2,3}},
        {{-12,-8,24,2},{-12,-1,24,2},{-12,6,24,2},{-6,-11,3,8},{4,-4,3,8},{-3,3,3,8}}
    }
     
    shapes[10]={{-13,9,26,2},{-11,5,4,4},{-8,1,4,4},{-5,-3,4,4},{-2,-7,4,4},{1,-3,4,4},{4,1,4,4},{7,5,4,4},{8,-9,4,4}}
    shapes[11]={{-12,-6,24,2},{-12,8,24,2},{-12,-4,2,12},{10,-4,2,12},{-5,-11,10,2},{-5,-9,2,3},{3,-9,2,3},{-10,0,20,2},{-2,-1,4,4}}
    shapes[12]={{-8,-12,12,2},{-12,-8,2,12},{6,-8,2,12},{-8,6,12,2},{-10,-10,3,3},{5,-10,3,3},{-10,5,3,3},{5,5,3,3},{8,8,3,3},{11,11,3,3}}
    shapes[13]={{-10,-12,20,2},{-10,10,20,2},{-10,-10,2,20},{8,-10,2,20},{-5,-5,10,2},{-5,0,10,2},{-5,5,7,2}}
    for _,r in ipairs(shapes[i] or shapes[8]) do fill(x+r[1],y+r[2],r[3],r[4],c) end
end
local function change_page(i)
    if i==5 then i=4; S.business_open_cargo=true end
    if not pages[i] then return end
    if S.trace then S.trace.event('PAGE',pages[i]) end; S.route=nil; S.page=i; S.scroll=0; S.popup=nil; S.heist_confirm=nil; S.page_epoch=(S.page_epoch or 0)+1; S.focus=nil; S.nav_pending=nil; note(i==1 and 'Overview' or i==4 and 'Business Manager' or pages[i],nil,true) end
 
 
 
 
local preset_root = (module_file and module_file:gsub("\\", "/"):match("^(.*)/heists/init%.lua$")) or (PROJECT_ROOT .. "/auroraui_enhanced")
S.trace=require('auroraui_enhanced.ui_trace').new(preset_root..'/config',g_logger and g_logger.log_info)
require('auroraui_enhanced.mission_trace').attach(S.trace.event,g_os and g_os.time_ms)
 
local function module_origin(name,fn)
    local origin=debug and debug.getinfo and type(fn)=='function' and debug.getinfo(fn,'S')
    return name..' | loaded='..tostring(origin and origin.source or 'unknown')..' | search='..tostring(package.searchpath(name,package.path))
end
S.trace.event('BUILD',S.version..' | kortz-prep-modes-20261205-r103')
local transport=require('auroraui_enhanced.heists.runtime_api')
S.trace.event('MODULE SOURCE',module_origin('auroraui_enhanced.heists.runtime_api',transport.setstat))
local safes_source=require('auroraui_enhanced.businesses.safes')
S.trace.event('MODULE SOURCE',module_origin('auroraui_enhanced.businesses.safes',safes_source.fill))

local config = require('auroraui_enhanced.config_store').new(preset_root..'/config')
local issues=config.load(S)
 
S.page=1; S.scroll=0; S.business_open_cargo=false
local themes={
 {top={10,8,18},bottom={65,14,99},panel={25,15,42},button={62,31,99},field={37,20,61},hover={105,48,158},accent={193,53,230},accent_top={205,64,234},accent_bottom={128,25,187},border={106,53,157},muted={179,161,204},dim={150,130,179}},
 {top={14,8,23},bottom={54,18,91},panel={29,16,47},button={65,34,105},field={42,22,69},hover={100,54,158},accent={166,102,220},accent_top={176,108,235},accent_bottom={97,47,159},border={105,68,148},muted={193,171,220},dim={156,134,185}},
 {top={8,10,18},bottom={30,24,63},panel={19,19,36},button={43,35,78},field={29,26,52},hover={75,57,118},accent={124,135,220},accent_top={133,149,235},accent_bottom={62,71,145},border={76,82,136},muted={179,185,219},dim={139,150,190}},
 {top={10,18,23},bottom={16,60,77},panel={17,31,42},button={26,67,86},field={22,40,53},hover={44,103,130},accent={55,174,218},accent_top={57,182,227},accent_bottom={21,105,148},border={44,108,137},muted={167,199,213},dim={123,163,183}},
 {top={24,12,20},bottom={88,24,49},panel={42,21,32},button={99,41,67},field={62,28,44},hover={150,57,89},accent={228,105,155},accent_top={239,115,163},accent_bottom={151,45,88},border={141,64,94},muted={218,177,195},dim={181,140,160}},
 {top={0,0,0},bottom={24,26,27},panel={37,40,41},button={43,46,47},field={30,33,34},hover={59,64,78},accent={112,118,214},accent_top={92,137,219},accent_bottom={132,95,207},border={91,99,151},muted={190,194,200},dim={145,150,158}}
}
local function set_theme(v)
    v=math.tointeger(v) or 1; if not themes[v] then v=1 end
    S.theme=v
    for k,c in pairs(themes[v]) do
         
        if C[k] then for i=1,3 do C[k][i]=c[i] end else C[k]={table.unpack(c)} end
    end
    C.panel2=mix(C.panel,C.button,.42)
    C.sidebar=mix(C.top,C.panel,.55)
    C.header=mix(C.top,C.panel,.65)
end
set_theme(S.theme)
local last_config_signature
local function save_config(force)
    local signature=table.concat({S.quality,S.theme,tostring(S.sprites),tostring(S.animations),tostring(S.show_banner),tostring(S.notifications),tostring(S.hide_game_hud),S.page,S.open_key,string.format('%.6f',S.dx),string.format('%.6f',S.dy),S.size},'|')
    if not force and signature==last_config_signature then return true end
    last_config_signature=signature
    local ok,result=pcall(config.save,S,force)
    if not ok or #result>0 then note('Config save failed: '..(ok and table.concat(result,'; ') or tostring(result))); return false end
    if force then note('UI preferences saved') end
    return true
end
local helpers = heist_factory(note, preset_root .. "/preset")
local render_heists = heist_page_factory(S, helpers, {
    panel=panel, dropdown=dropdown, button=button, label=label, toggle=toggle, hit=hit, active=active, fill=fill, circle_sprite=circle_sprite, rounded=rounded, stepper=stepper, note=note, C=C
})
local render_player,player_runtime=require('auroraui_enhanced.pages.player')(S,{panel=panel,dropdown=dropdown,button=button,label=label,toggle=toggle,C=C,note=note,search=function(current,callback) S.popup=nil; S.name_editor={text=current or '',title='Search catalogue',submit=callback} end},preset_root..'/preset')
local render_vehicles,vehicle_runtime=require('auroraui_enhanced.pages.vehicles')(S,{panel=panel,dropdown=dropdown,button=button,label=label,toggle=toggle,C=C,note=note,fill=fill,search=function(current,callback) S.popup=nil; S.name_editor={text=current or '',title='Edit value',submit=callback} end},preset_root..'/preset')
if #issues>0 then note('Config defaults used: '..table.concat(issues,'; ')) end
player_runtime.can_start=function()
    return not player_runtime.character.pending and not player_runtime.stopping and not (vehicle_runtime.pending and vehicle_runtime.pending.enter),'Cancel pending vehicle entry first'
end
vehicle_runtime.can_enter=function()
    return not (player_runtime.character.pending or player_runtime.active or player_runtime.stopping or (player_runtime.pending and player_runtime.pending.kind~='W')),'Stop the animation or scenario before entering a vehicle'
end
player_runtime.can_model=function() return not vehicle_runtime.pending,'Cancel vehicle loading first' end
vehicle_runtime.can_spawn=function() return not player_runtime.character.pending,'Cancel character model loading first' end
local factory_auto=require('auroraui_enhanced.businesses.automation')
local render_overview=require('auroraui_enhanced.pages.overview')(S,{panel=panel,button=button,label=label,C=C,change_page=change_page,dropdown=dropdown,fill=fill,hit=hit,active=active,note=note,circle_sprite=circle_sprite,rounded=rounded,framed=framed,overview_card=function(x,y,w,h,edge)
     
     
    rounded(x,y,w,h,10,C.panel)
    if edge==C.accent then fill(x+5,y+14,2,h-28,C.accent) end
end,ring_segments=function(count,partial,partial_count)
     
    if not sprite_ready('mpinventory') then return 0 end
    local preferred=({40,32,20})[(S.render_tier or 0)+1] or 20
    local limits=budget.overview_limits
     
     
    local spare=math.min(limits.sprites-S.sprite_count,
        limits.combined-S.sprite_count-S.rect_count)-2*count-2*partial_count-8
    if partial>0 then preferred=math.min(preferred,math.max(12,math.floor(spare/partial))) end
     
    return preferred
end},helpers,factory_auto)
local business_prefs=require('auroraui_enhanced.businesses.preferences').new(preset_root..'/config',note)
local render_businesses=require('auroraui_enhanced.pages.businesses')(S,{panel=panel,button=button,label=label,dropdown=dropdown,C=C,fill=fill,rounded=rounded,note=note,toggle=toggle},business_prefs)
local function open_search(current,callback)
    S.popup=nil; S.name_editor={text=current or '',title='Search catalogue',submit=callback}
end
local extra_ui={panel=panel,dropdown=dropdown,button=button,label=label,toggle=toggle,C=C,note=note,change_page=change_page,search=open_search}
local expansion=require('auroraui_enhanced.expansion.pages')
local render_world,world_runtime=expansion.world(S,extra_ui,preset_root..'/preset')
local render_extras=expansion.extras(S,extra_ui,preset_root..'/preset')
local render_casino,casino_runtime=require('auroraui_enhanced.pages.casino')(S,extra_ui,preset_root..'/preset')
local render_online,online_runtime=require('auroraui_enhanced.pages.online')(S,extra_ui,helpers)
local render_find=require("auroraui_enhanced.workspace.find_page")(S,extra_ui,preset_root.."/config",function(d) change_page(d.page); if d.group~="page" then S.route=d end end)
local settings_tab=1;local native_query="VEHICLE.GET_";local native_list={};local native_pick=1;local native_registry=require("auroraui_enhanced.native_registry");local log_page=1
local render_credits=require("auroraui_enhanced.pages.credits")(S,extra_ui)
local function render_other(x,y,w)
    if S.page==13 then return render_credits(x,y,w) end
    if S.page==12 then return render_find(x,y,w) end
    if S.page==1 then return render_overview(x,y,w) end
    if S.page==2 then return render_player(x,y,w) end
    if S.page==3 then return render_vehicles(x,y,w) end
    if S.page==4 then return render_businesses(x,y,w) end
    if S.page==7 then return render_casino(x,y,w) end
    if S.page==8 then return render_online(x,y,w) end
    if S.page==10 then return render_world(x,y,w) end
    if S.page==11 then return render_extras(x,y,w) end
    if S.page==9 then
        local bw=(w-12)/3
        for i,n in ipairs({'Preferences','Backup & events','Native reference'})do local k=i;button('settings:tab'..i,x+(i-1)*(bw+6),y,bw,34,n,function()settings_tab=k;S.popup=nil;S.scroll=0 end,settings_tab==i)end
        y=y+42
        if settings_tab==2 then
            local half=(w-12)/2
            panel(x,y,half,400,'Configuration backup',function(px,py,pw)
                button('settings:backup',px,py,pw,34,'Save UI backup',function()local ok,e=pcall(config.backup,S);note(ok and 'UI backup saved' or tostring(e),ok and 'success' or 'warning')end)
                button('settings:restore',px,py+42,pw,34,'Restore UI backup',function()local ok,e=pcall(config.restore,S);if ok then set_theme(S.theme);S.page=9;S.popup=nil;S.scroll=0;last_config_signature=nil;note(#e==0 and 'UI backup restored' or table.concat(e,'; '))else note(tostring(e),'warning')end end)
                label(px,py+105,'Backup includes appearance, window and preferences.',15,C.muted,false,pw)
                label(px,py+139,'Does not alter saved outfits or vehicle designs.',15,C.muted,false,pw)
                label(px,py+230,S.trace.enabled and 'Crash trace: active (config folder)' or 'Crash trace: file unavailable',14,S.trace.enabled and C.green or C.warn,false,pw)
                label(px,py+253,'log.txt / log.previous.txt',14,C.dim,false,pw)
                button('settings:trace_mark',px,py+278,pw,34,'Write trace marker',function() S.trace.event('MARKER','manual diagnostic marker');note('Trace marker requested') end)
                button('settings:clearlog',px,py+184,pw,34,'Clear event history',function()S.event_log={};log_page=1 end)
            end)
            panel(x+half+12,y,half,400,'Recent UI events',function(px,py,pw)
                local entries=S.event_log or {};local pages=math.max(1,math.ceil(#entries/7));log_page=math.min(pages,log_page)
                for i=(log_page-1)*7+1,math.min(log_page*7,#entries)do label(px,py+12+((i-1)%7)*35,entries[i],15,C.muted,false,pw)end
                button('settings:logprev',px,py+255,100,32,'Previous',function()log_page=math.max(1,log_page-1)end)
                button('settings:lognext',px+pw-100,py+255,100,32,'Next',function()log_page=math.min(pages,log_page+1)end)
                label(px,py+310,#entries..' events | '..log_page..' / '..pages,15,C.muted,false,pw)
            end)
            return 448
        elseif settings_tab==3 then
            local half=(w-12)/2
            panel(x,y,half,400,'Native contract browser',function(px,py,pw)
                button('settings:nativequery',px,py,pw,34,'Search: '..native_query,function()open_search(native_query,function(q)native_query=q;native_list=native_registry.search(q,false);native_pick=1 end)end)
                button('settings:nativerefresh',px,py+42,pw,34,'Refresh matches',function()native_list=native_registry.search(native_query,false);native_pick=1 end)
                label(px,py+105,#native_list..' native definitions',15,C.muted,false,pw)
                dropdown('settings:natives',px,py+122,pw,#native_list>0 and native_list or {'No results'},function()return native_pick end,function(v)native_pick=v end)
                label(px,py+191,'Reference only; does not invoke the selected native.',15,C.muted,false,pw)
            end)
            panel(x+half+12,y,half,400,'Native signature',function(px,py,pw)
                local d=native_list[native_pick] and native_registry.describe(native_list[native_pick]);if d then
                    label(px,py+16,d.key,16,C.white,false,pw);label(px,py+50,'Return: '..d.return_type,16,C.muted,false,pw)
                    label(px,py+83,'Arguments: '..#d.args,16,C.muted,false,pw)
                    for i=1,math.min(6,#d.args)do label(px,py+105+i*25,i..'. '..d.args[i],15,C.muted,false,pw)end
                    label(px,py+291,d.reason or 'Scalar contract registered; runtime not verified',15,d.reason and C.warn or C.green,false,pw)
                else label(px,py+20,'Choose a native definition.',16,C.muted,false,pw)end
            end)
            return 448
        end
    end
    local gap=12; local cw=(w-2*gap)/3
    local groups={'Appearance','Input & preferences','Diagnostics'}
    for i,title in ipairs(groups) do
        panel(x+(i-1)*(cw+gap),y,cw,S.page==9 and 460 or 240,title,function(px,py,pw)
            if S.page==9 and i==1 then
                dropdown('quality',px,py,pw,{'Low draw cost','Smooth'},function() return S.quality end,function(v) S.quality=v end)
                toggle('banner',px,py+52,pw,'Show status banner',function() return S.show_banner end,function(v) S.show_banner=v; S.scroll=0 end)
                toggle('sprites',px,py+92,pw,'Native sprites',function() return S.sprites end,function(v) set_sprites(v); note(v and 'Native sprites enabled' or 'Rectangle fallback enabled') end)
                toggle('animations',px,py+132,pw,'Animations',function() return S.animations end,function(v) S.animations=v; S.motion={}; note(v and 'Animations enabled' or 'Animations disabled') end)
                label(px,py+181,'Colour theme',15,C.muted,false,pw)
                dropdown('theme',px,py+195,pw,{'Aurora','Deep Violet','Midnight','Ocean','Rose','X-Force'},function() return S.theme end,set_theme)
                toggle('notifications',px,py+242,pw,'Custom notifications',function() return S.notifications end,function(v) S.notifications=v; if not v then notices.clear() end; note(v and 'Custom notifications enabled' or 'Custom notifications disabled') end)
                button('testnotice',px,py+282,pw,32,'Test notification',function()
                    if not S.notifications then note('Enable custom notifications first',nil,true);return end
                    local ok,why=notices.push('Aurora notification preview','info',true)
                    note(ok and 'Test notification queued' or ('Notification unavailable: '..tostring(why)),nil,true)
                    if S.trace then S.trace.event('NOTIFICATION TEST',ok and 'queued' or tostring(why)) end
                end)
                button('saveconfig',px,py+322,pw,34,'Save UI Preferences',function() save_config(true) end,true)
            elseif S.page==9 and i==2 then
                label(px,py+12,'F'..string.format('%d',S.open_key-0x6F)..' / Esc: open or hide',16,C.muted,false,pw)
                label(px,py+43,'D-pad / arrows: navigate',16,C.muted,false,pw)
                label(px,py+74,'A / Enter: select | B: back',15,C.muted,false,pw)
                button('center',px,py+106,pw,34,'Center window',function() S.dx,S.dy=0,0 end)
                label(px,py+163,'Window size',15,C.muted,false,pw)
                dropdown('windowsize',px,py+177,pw,{'Compact (70%)','Standard (80%)','Large (90%)'},function() return S.size end,function(v) S.size=v; S.dx,S.dy=0,0 end)
                label(px,py+229,'Dropdowns: type to search',15,C.muted,false,pw)
                label(px,py+249,'LB / RB: page | X / Y: focus',15,C.dim,false,pw)
                toggle('debug',px,py+264,pw,'Verbose debug logging',function() return S.debug end,function(v) S.debug=v; note(v and 'Debug logging on' or 'Debug logging off') end)
                toggle('hidegamehud',px,py+300,pw,'Hide game HUD while open',function() return S.hide_game_hud end,function(v) S.hide_game_hud=v end)
                label(px,py+352,'Menu hotkey',15,C.muted,false,pw)
                dropdown('openkey',px,py+365,pw,{'F6','F7','F8','F9'},function() return S.open_key-0x74 end,function(v) S.open_key=0x74+v; S.keys[S.open_key]=true end)
            elseif S.page==9 and i==3 then
                label(px,py+12,'Renderer status',17,C.white,false,pw)
                label(px,py+43,T.failed and 'Rectangle fallback active' or S.sprites and 'Native sprites enabled' or 'Rectangle mode',15,T.failed and C.warn or C.muted,false,pw)
                label(px,py+77,'Gradient: native NAV / BGD mask',15,C.muted,false,pw)
                label(px,py+109,'Sprite signature: '..tostring(T.args or '--'),15,C.muted,false,pw)
                local last=S.last_draw or {sprites=0,rects=0,text=0}
                local peak=S.draw_peaks or last
                label(px,py+141,('Sprites: %d | Peak: %d'):format(last.sprites,peak.sprites),15,C.muted,false,pw)
                label(px,py+169,('Rects: %d | Peak: %d'):format(last.rects,peak.rects),15,C.muted,false,pw)
                label(px,py+197,('Text: %d | Peak: %d'):format(last.text,peak.text),15,C.muted,false,pw)
                label(px,py+225,('2D: %d | Peak: %d'):format(last.sprites+last.rects,peak.combined or 0),15,C.muted,false,pw)
                label(px,py+253,'Adaptive: '..budget.names[(S.render_tier or 0)+1],15,C.accent,false,pw)
                label(px,py+281,'Overview: 140 sprites / 180 rects / 285 total',14,(last.text>budget.limits.text) and C.warn or C.dim,false,pw)
                label(px,py+306,Input.captured and 'Gameplay input captured' or 'Input capture unavailable',14,Input.captured and C.green or C.warn,false,pw)
                button('reset_render_budget',px,py+335,pw,30,'Reset render estimates',function() S.render_profiles={}; S.draw_peaks=nil; S.peak_sprites=0; S.peak_rects=0 end)
            end
        end)
    end
    return 460
end
local function draw_popup()
    local p=S.popup; if not p then return end
    if not p.valid then S.popup=nil; return end
    local r=popup_rect(p); if not r then S.popup=nil; return end
    local x,y,w,h=r.x,r.y,r.w,r.h
    S.hits={}; S.focusables={}; S.navitems={}; S.drawing_popup=true; V.clip=nil; V.occlusion=nil
    S.hits[1]={id='dismiss',x=0,y=0,w=W,h=H,run=function() S.popup=nil; S.focus=p.id end}
     
    S.hits[2]={id='popup_surface',x=x,y=y,w=w,h=h,run=function() end}
    framed(x,y,w,h,8,C.panel2,C.accent)
    field_surface(x+7,y+6,w-48,32,C.field,true)
    label(x+17,y+22,p.query=='' and (Input.controller and 'X: search | Y: clear' or 'Type to search...') or p.query..'_',16,p.query=='' and C.muted or C.white,false,w-62)
    button('popup_clear',x+w-36,y+6,29,32,'X',function() popup_query(p,'') end)
    local first=(p.page-1)*DROP_ROWS+1; local last=math.min(#p.matches,first+DROP_ROWS-1)
    local selected=p.get(); local focus_found=false
    for j=first,last do if S.focus=='option'..p.matches[j] then focus_found=true end end
    if S.keyboard_mode and not focus_found and S.focus~='popup_clear' and S.focus~='popup_prev' and S.focus~='popup_next' then
        S.focus=p.matches[first] and ('option'..p.matches[first]) or 'popup_clear'
    end
    for j=first,last do
        local i=p.matches[j]; local yy=y+44+(j-first)*34
        local over=hit('option'..i,x+6,yy,w-12,32,function() p.set(i); S.popup=nil; S.focus=p.id end)
        local chosen=i==selected; local hot=active('option'..i,over)
        soft_surface(x+6,yy,w-12,32,chosen and mix(C.button,C.accent,.38) or hot and C.hover or C.field)
        if chosen then fill(x+8,yy+5,3,22,C.accent) end
        label(x+17,yy+16,tostring(p.items[i]),16,C.white,false,w-58)
        if chosen then label(x+w-24,yy+16,'*',18,C.green,true) end
    end
    if #p.matches==0 then label(x+16,y+60,'No matching options',16,C.muted,false,w-32) end
    local yy=y+h-37
    fill(x+8,yy-3,w-16,1,C.border)
    if p.page>1 then button('popup_prev',x+7,yy,42,30,'<',function() popup_page(p,-1) end) end
    if p.page<p.pages then button('popup_next',x+w-49,yy,42,30,'>',function() popup_page(p,1) end) end
    label(x+w/2,yy+15,('%d items | %d / %d'):format(#p.matches,p.page,p.pages),14,C.muted,true,w-106)
    S.drawing_popup=false
end
 
 
local function chrome_surface(x,y,w,h,r,top,bottom,bands)
    if not sprite_ready('mpinventory') then return false end
    r=math.min(r,w/2,h/2)
    if r<1 then return false end
    bottom=bottom or top
    if not circle_sprite(x+r,y+r,2*r,top)
        or not circle_sprite(x+w-r,y+r,2*r,top)
        or not circle_sprite(x+r,y+h-r,2*r,bottom)
        or not circle_sprite(x+w-r,y+h-r,2*r,bottom) then return false end
    if top==bottom then
        fill(x+r,y,w-2*r,h,top)
        fill(x,y+r,w,h-2*r,top)
    else
        fill(x+r,y,w-2*r,r,top)
        local n=bands or 26
        local middle=(h-2*r)/n
        for i=0,n-1 do
            fill(x,y+r+i*middle,w,middle,mix(top,bottom,(i+.5)/n))
        end
        fill(x+r,y+h-r,w-2*r,r,bottom)
    end
    return true
end
 
 
 
local function window_gradient(x,y,w,h,r)
     
    local top=mix(C.top,C.panel,.22)
    local bottom=mix(C.bottom,C.panel,.65)
    if not chrome_surface(x,y,w,h,r,top,bottom,8) then
        gradient(x,y,w,h,r,top,bottom,8)
    end
end
local function render()
    S.trace.stage('RENDER CHROME',pages[S.page])
    S.render_serial=(S.render_serial or 0)+1; layout(); sprite_begin(); S.rect_count=0; S.text_count=0; S.counting=true
    S.render_profiles=S.render_profiles or {}
    local profile_key=table.concat({tostring(S.page),tostring(S.quality),tostring(S.sprites),tostring(S.size),tostring(S.show_banner),S.popup and 'popup' or S.name_editor and 'editor' or 'page'},':')
    local profile=S.render_profiles[profile_key] or budget.new(S.page==1 and 1 or 0)
    S.render_profiles[profile_key]=profile
     
    local tier_floor=math.max(S.page==1 and 1 or 0,S.quality==1 and 1 or 0,(S.popup or S.name_editor) and 1 or 0)
    S.render_tier=math.max(profile.tier,tier_floor)
    local dt=read(GAMEPLAY and GAMEPLAY.GET_FRAME_TIME)
    S.motion_dt=type(dt)=='number' and dt==dt and clamp(dt,1/240,.1) or 1/60; S.hits={}; S.focusables={}; S.navitems={}; S.drawing_popup=false; V.clip=nil
    V.occlusion=S.name_editor and {x=310,y=250,w=500,h=180} or popup_rect(S.popup)
    if S.popup then S.popup.valid=false end
     
     
    if S.quality==2 and S.render_tier==0 then
        for _,g in ipairs({{10,14},{5,28}}) do
            local d,a=g[1],g[2]
            rounded(-d,-d,W+2*d,H+2*d,7,C.accent,a)
        end
    end
    if not chrome_surface(0,0,W,H,15,C.accent) then
        rounded(0,0,W,H,15,C.accent)
    end
    window_gradient(1.6,1.6,W-3.2,H-3.2,13.4)
    rounded(9,66,66,H-80,7,C.sidebar)
    fill(83,65,1,H-80,C.border)
     
    for i,col in ipairs({C.pink,C.white,C.blue}) do
        local x=22+(i-1)*11
        local smooth=S.render_tier<2 and sprite_ready('mpinventory')
        if smooth then
            local samples=6
            for j=0,samples do
                local t=j/samples
                if not circle_sprite(x+12*t,39-20*t,3.8,col) then smooth=false;break end
            end
        end
        if not smooth then
            for j=0,5 do local t=j/5;fill(x+12*t-1.75,39-20*t-2.3,3.5,4.6,col) end
        end
    end
    local logo={{'Au',-53,C.pink},{'r',-26,C.blue},{'o',-10,C.white},{'ra',15,C.pink},{'UI',51,C.blue}}
    for _,part in ipairs(logo) do label(W/2+part[2],31,part[1],33,part[3],true) end
     
    fill(90,62,W-108,1,C.border)
    button('settings',W-98,15,38,36,'*',function() change_page(9) end)
    button('close',W-50,15,36,36,'X',function() Input.set_visible(false) end)
    for position,i in ipairs(nav_order) do
        local name=pages[i]
        local yy=76+(position-1)*math.min(53,(H-128)/#nav_order)
        local hot=hit('nav'..i,14,yy,56,52,function() change_page(i) end)
        local nav_hot=active('nav'..i,hot)
        local fade=hover_amount('nav'..i,nav_hot)
        if i==S.page or nav_hot then
            local color=i==S.page and C.accent_bottom or mix(C.panel,C.hover,fade)
            if not (i==S.page and (S.theme==6 and xforce_surface(14,yy,56,52,0) or native_accent_surface(14,yy,56,52,C.black,C.accent_top,255))) then
                if not chrome_surface(14,yy,56,52,9,color) then rounded(14,yy,56,52,7,color) end
            end
        end
        if i==S.page then fill(15,yy+10,2,32,C.accent) end
        icon(i,42,yy+26,C.white)
        if hot or (S.keyboard_mode and S.focus=='nav'..i) then S.hover_name=name end
    end
    local x,w=101,W-126
    local top=76
    framed(x,top,w,41,7,C.header,C.border)
    label(x+15,top+20,'AuroraUI  /  '..pages[S.page],22,C.white,false,w*.56,4)
    local header_status=S.page==1 and (S.overview_report_status or 'LOADING REPORTS') or S.page==4 and (S.business_report_ok==true and 'BUSINESS MANAGER' or 'BUSINESS REPORTS') or ({[2]='PLAYER',[3]='VEHICLES',[6]='HEIST MANAGER',[7]='CASINO TOOLS',[8]='ONLINE UTILITIES',[9]='PREFERENCES',[10]='WORLD CATALOGUE',[11]='RECORDS & TOOLS',[12]='FEATURE FINDER',[13]='CREDITS'})[S.page] or 'READY'
    local header_color=S.page==1 and not S.overview_report_ok and C.warn or C.green
    if S.page==8 and online_runtime and online_runtime.session then
        local st=online_runtime.session
        if yes(st.transition) then header_status='IN TRANSITION'; header_color=C.warn
        elseif st.online==true or st.online==1 then header_status='ONLINE SESSION'
        elseif st.online==false or st.online==0 then header_status='OFFLINE'; header_color=C.muted
        else header_status='SESSION UNKNOWN'; header_color=C.muted end
    end
    label(x+w-205,top+20,header_status,15,header_color,true,160,4)
    button('bannerinfo',x+w-100,top+5,90,31,S.show_banner and 'Hide info' or 'Show info',function() S.show_banner=not S.show_banner; S.scroll=0 end)
    top=top+50
    if S.show_banner then
        framed(x,top,w,27,7,C.panel2,C.border)
        label(x+12,top+13,S.page==1 and 'Read-only property reports | Automatic refresh every 5 seconds' or 'AuroraUI Enhanced',15,C.accent,false,w-24)
        top=top+35
    end
    local bottom=H-47; local area=bottom-top
    local total=S.page==1 and 410 or (S.page==6 or S.page==4) and 516 or (S.page==9 and 466 or (S.page==3 and 536 or (S.page==2 and 488 or 448)))
    S.view={x=x,y=top,w=w,h=area}
    S.scroll=clamp(S.scroll,0,math.max(S.max_scroll,total-area,0))
    V.clip=S.view
    local extent
    S.panel_bottom=nil
    S.trace.stage('RENDER CONTENT',pages[S.page])
    if S.page==6 then extent=render_heists(x,top-S.scroll,w-12) else extent=render_other(x,top-S.scroll,w-12) end
    total=math.max(total,type(extent)=='number' and extent or 0,S.panel_bottom and (S.panel_bottom-top+S.scroll+8) or 0)
    for _,t in ipairs(S.navitems) do if t.zone=='content' then total=math.max(total,t.y+t.h-top+S.scroll+8) end end
    S.max_scroll=math.max(0,total-area); S.scroll=clamp(S.scroll,0,S.max_scroll)
    local pending=S.nav_pending
    if pending and not S.popup and not S.name_editor then
        local t=pending.visible and Nav.first(S.focusables,'content') or Nav.first(S.navitems,'content',pending.miny)
        if t then S.focus=t.id; if not pending.visible then S.scroll=Nav.reveal(t,S.scroll,S.max_scroll,S.view) end end
        S.nav_pending=nil
    end
    V.clip=nil
    if S.max_scroll>0 then
        rounded(x+w-5,top,5,area,2,C.button)
        local thumb=math.max(25,area*area/total)
        rounded(x+w-5,top+(area-thumb)*S.scroll/S.max_scroll,5,thumb,2,C.accent)
    end
    fill(x,H-40,w,1,C.border)
    label(x,H-22,(S.page==1 and S.overview_footer and (S.status=='Ready' or S.status=='Overview') and S.overview_footer) or S.status,16,C.muted,false,w*.54)
    if S.hover_name and S.hover_name~=pages[S.page] then label(x+w*.62,H-22,'Open '..S.hover_name,14,C.dim,true,w*.20) end
    label(x+w-122,H-22,S.version,15,C.muted,true,220)
    S.hover_name=nil
    S.trace.stage('RENDER MODAL',S.popup and S.popup.id or (S.name_editor and 'editor' or 'none'))
    draw_popup()
    if S.keyboard_mode and S.focus and not S.name_editor then
        for _,t in ipairs(S.focusables) do if t.id==S.focus then
            local c=mix(C.accent,C.white,.55)
            local r=math.min(5,t.w/4,t.h/3)
            local x1,y1,w1,h1=t.x,t.y,t.w,t.h
            if w1>6 and h1>6 then
                fill(x1+r,y1+1,w1-2*r,1.5,c)
                fill(x1+r,y1+h1-2.5,w1-2*r,1.5,c)
                fill(x1+1,y1+r,1.5,h1-2*r,c)
                fill(x1+w1-2.5,y1+r,1.5,h1-2*r,c)
            end
            break
        end end
    end
    if S.name_editor then
        V.occlusion=nil; V.clip=nil; S.hits={}; S.focusables={}; S.navitems={}
        local editor=S.name_editor
        framed(310,250,500,180,10,C.panel,C.accent)
        label(330,275,editor.title or 'Name local preset',22,C.white,false,460)
        field_surface(330,300,460,36,C.field,true)
        label(342,318,editor.text..'_',17,C.white,false,436)
        label(330,354,'Keyboard: type | Pad up/down: choose | Right: add | Left: erase',14,C.muted,false,460)
        label(330,376,'Character: '..Input.chars:sub(editor.char or 1,editor.char or 1)..'   |   '..tostring(editor.max_chars or 24)..' character limit',15,C.accent,false,460)
        label(330,402,editor.submit and 'Enter / A: search    Esc / B: cancel' or 'Enter / A: save    Esc / B: cancel',16,C.white,false,460)
    end
    V.occlusion=nil
    S.peak_rects=math.max(S.peak_rects,S.rect_count)
    S.peak_sprites=math.max(S.peak_sprites,S.sprite_count)
    S.counting=false
    S.last_draw={sprites=S.sprite_count,rects=S.rect_count,text=S.text_count}
    local draw_limits=S.page==1 and budget.overview_limits or budget.limits
    if S.last_draw.rects+S.last_draw.sprites>draw_limits.combined or S.last_draw.sprites>draw_limits.sprites or S.last_draw.rects>draw_limits.rects or S.last_draw.text>draw_limits.text then
        S.trace.stage('UI DRAW PRESSURE',('sprites=%d rects=%d text=%d approx_text_natives=%d'):format(S.sprite_count,S.rect_count,S.text_count,S.text_count*7))
    end
    S.draw_peaks=budget.peaks(S.draw_peaks,S.last_draw)
    budget.observe(profile,S.last_draw,S.render_tier,tier_floor,S.page==1 and budget.overview_limits or budget.limits)
end
local function cursor()
    if type(g_native.invoke_void)=='function' then
        local ok,v=pcall(g_native.invoke_void,0xAAE7CE1D63167423); if ok and v~=false then return end
    end
    g_native.start(); g_native.call_void(0xAAE7CE1D63167423)
end
local function edge(k)
    local d=yes(g_util.is_key_pressed(k)); local pressed=d and not S.keys[k]; S.keys[k]=d; return pressed
end
 
 
function Input.native(name,...)
    local f=PAD and PAD[name]
    if type(f)=='function' then
        local ok,v=pcall(f,...); if ok and not ((name=='DISABLE_ALL_CONTROL_ACTIONS' or name=='DISABLE_CONTROL_ACTION') and v==false) then return true,v end
    end
    local ok,v=pcall(native_registry.call,'PAD.'..name,...)
    return ok and not ((name=='DISABLE_ALL_CONTROL_ACTIONS' or name=='DISABLE_CONTROL_ACTION') and v==false),v
end
function Input.hud(name,...)
    local f=(HUD and HUD[name]) or (UI and UI[name])
    if type(f)=='function' then local ok,v=pcall(f,...);if ok and v~=false then return true,v end end
    local ok,v=pcall(native_registry.call,'HUD.'..name,...)
    return ok and v~=false,v
end
function Input.hide_game_hud()
    if S.hide_game_hud==false then Input.hud_hidden=false;return end
    Input.hud_hidden=Input.hud('HIDE_HUD_AND_RADAR_THIS_FRAME')
     
    Input.hud('DISABLE_FRONTEND_THIS_FRAME')
    if not Input.hud_hidden then
         
        for _,id in ipairs({2,3,4,13,14,16,19,20,21,22}) do Input.hud('HIDE_HUD_COMPONENT_THIS_FRAME',id) end
    end
end
local function capture()
     
     
    local complete=true
    for group=0,2 do
        local ok=Input.native('DISABLE_ALL_CONTROL_ACTIONS',group)
        if not ok then
             
             
            local fallback=true
            for id=0,360 do
                local blocked=Input.native('DISABLE_CONTROL_ACTION',group,id,true)
                if not blocked then fallback=false;break end
            end
            if not fallback then complete=false end
        end
    end
    Input.hide_game_hud()
    if not complete and not Input.capture_warned then
        Input.capture_warned=true
        log('Full input capture unavailable on this host')
    end
    Input.captured=complete
    return complete
end
function Input.just_pressed(id)
    local ok,v=Input.native('IS_DISABLED_CONTROL_JUST_PRESSED',0,id)
    return ok and yes(v)
end
function Input.axis(id)
    local ok,v=Input.native('GET_DISABLED_CONTROL_NORMAL',0,id)
    if ok and type(v)=='number' then return v end
    ok,v=Input.native('GET_CONTROL_NORMAL',0,id)
    if ok then return v end
end
Input.chars='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -._abcdefghijklmnopqrstuvwxyz'
local function pad_down(...)
    for _,id in ipairs({...}) do
        for _,group in ipairs({0,2}) do
            local ok,v=Input.native('IS_DISABLED_CONTROL_PRESSED',group,id)
            if ok and yes(v) then return true end
            ok,v=Input.native('IS_CONTROL_PRESSED',group,id)
            if ok and yes(v) then return true end
        end
    end
    return false
end
local function keyboard_device()
    local ok,v=Input.native('IS_USING_KEYBOARD_AND_MOUSE',0)
    return ok and yes(v)
end
local function set_visible(v)
    S.trace.event('VISIBILITY',v and 'open' or 'closed')
    S.visible=v; S.page_epoch=(S.page_epoch or 0)+1; S.name_editor=nil; S.motion={}; S.ready=false; S.drag=nil; S.popup=nil; S.mx,S.my=nil,nil; S.down=false; S.focus=v and ('nav'..S.page) or nil; S.keyboard_mode=v and Input.controller or false; S.hits={}; S.focusables={}; S.navitems={}; S.nav_pending=nil; S.last_mouse_x=nil; S.last_mouse_y=nil; Input.held={}; Input.repeat_state={}; Input.blocked=true; if v then S.mouse_failed=false; capture() else Input.captured=false;Input.hud_hidden=false end
end
Input.set_visible=set_visible
local function focus(t)
    if t then S.focus=t.id; S.scroll=Nav.reveal(t,S.scroll,S.max_scroll,S.view) end
end
local function navigate_back(from)
    if from and from.zone=='content' then
        if from.kind~='tab' then
            local back=Nav.find(S.navitems,'overview:back'); if back then S.trace.action(back.id,back.run); S.focus=nil; return end
        end
        local parent=Nav.parent(S.navitems,from)
        if parent then focus(parent);return end
    end
    S.scroll=0; S.focus='nav'..S.page
end
local function enter_item(t)
    if not t then return end
    if t.zone=='nav' then S.trace.action(t.id,t.run); S.nav_pending={}; return end
    if t.kind=='tab' then
        local row=t.y+S.scroll; S.trace.action(t.id,t.run); S.nav_pending={miny=row+t.h+2}; S.focus=t.id;return
    end
    S.trace.action(t.id,t.run)
end
local function poll()
    local f7,esc,tab,up,down,left,right,enter=edge(S.open_key),edge(0x1B),edge(0x09),edge(0x26),edge(0x28),edge(0x25),edge(0x27),edge(0x0D)
    local pageup,pagedown=edge(0x21),edge(0x22)
    local findkey=edge(0x79)
    if S.visible then capture() end
    if yes(read(g_gui.is_menu_opened)) then S.ready=false; S.drag=nil; S.mx,S.my=nil,nil; Input.blocked=true; Input.chord=true; return end
    local now=read(g_os and g_os.time_ms); if type(now)~='number' then Input.clock=Input.clock+(S.motion_dt or 1/60)*1000;now=Input.clock end
    local kb=keyboard_device()
    if kb then Input.controller=false end
     
    local lb,rb=not kb and pad_down(205),not kb and pad_down(206)
     
    if not kb then lb=lb or pad_down(37); rb=rb or pad_down(44) end
    local chord=lb and rb; local chord_edge=chord and not Input.chord; Input.chord=chord
    if chord_edge then Input.controller=true; set_visible(not S.visible);return end
    if f7 then Input.controller=false; set_visible(not S.visible); return end
    if findkey and S.visible and not S.name_editor and not S.popup then change_page(12); return end
    if not S.visible then return end
    local raw={up=not kb and pad_down(188,172),down=not kb and pad_down(187,173),left=not kb and pad_down(189,174),right=not kb and pad_down(190,175),accept=not kb and pad_down(201,176),back=not kb and pad_down(202,177),search=not kb and pad_down(203),clear=not kb and pad_down(204),lb=lb and not chord,rb=rb and not chord}
     
    if Input.blocked then
        local any=chord;for _,v in pairs(raw) do any=any or v end
        if not any then Input.blocked=false end
        raw={}
    end
    local pad={};for k,v in pairs(raw) do
        if k=='up' or k=='down' then pad[k]=Nav.repeat_key(Input.repeat_state,'p'..k,v,now)
        else pad[k]=v and not Input.held[k] end
        Input.held[k]=v
    end
    if next(raw)==nil then Input.held={};Input.repeat_state={} end
    if pad.up or pad.down or pad.left or pad.right or pad.accept or pad.back or pad.lb or pad.rb or pad.search or pad.clear then Input.controller=true;S.keyboard_mode=true end
    if up or down or left or right or enter or tab or pageup or pagedown then Input.controller=false end
     
    local ku=Nav.repeat_key(Input.repeat_state,'ku',S.keys[0x26],now)
    local kd=Nav.repeat_key(Input.repeat_state,'kd',S.keys[0x28],now)
    up=up or ku or pad.up;down=down or kd or pad.down;left=left or pad.left;right=right or pad.right;enter=enter or pad.accept
    pageup=pageup or pad.lb;pagedown=pagedown or pad.rb;local back=pad.back
    if S.name_editor then
        local e=S.name_editor
        if esc or back then S.name_editor=nil; S.ready=false; S.down=false; if e.cancel then S.trace.action('editor:cancel',e.cancel) end; note('Name edit cancelled'); return end
        if enter then
            if e.submit then S.trace.action('editor:submit',e.submit,e.text); S.name_editor=nil; S.ready=false; S.down=false elseif S.trace.action('editor:rename',e.helper.rename,e.text,e.slot) then S.name_editor=nil; S.ready=false; S.down=false end
            return
        end
        e.char=e.char or 1
        if up or down or pageup or pagedown then e.char=(e.char-1+(up and 1 or down and -1 or pageup and -10 or 10))%#Input.chars+1 end
        if right and #e.text<(e.max_chars or 24) then e.text=e.text..Input.chars:sub(e.char,e.char) end
        if left then e.text=e.text:sub(1,-2) end
        for k=0x30,0x5A do if k<=0x39 or k>=0x41 then if edge(k) and e.primed and #e.text<(e.max_chars or 24) then e.text=e.text..string.char(k) end end end
        for _,v in ipairs({{0x20,' '},{0xBD,'-'},{0xBE,'.'},{0xBB,'_'}}) do if edge(v[1]) and e.primed and #e.text<(e.max_chars or 24) then e.text=e.text..v[2] end end
        if edge(0x08) and e.primed then e.text=e.text:sub(1,-2) end
        e.primed=true; return
    end
    if esc then if S.popup then S.focus=S.popup.id;S.popup=nil else set_visible(false) end;return end
    if back and not S.popup then
        local t=Nav.find(S.navitems,S.focus);if t and t.zone=='nav' then set_visible(false) else navigate_back(t) end;return
    end
    layout()
    local mouse_acted=false
    if not S.mouse_failed then
        local ok,e=S.trace.guard('mouse',function()
            if not S.keyboard_mode then cursor() end
            local nx,ny=Input.axis(239),Input.axis(240)
            if type(nx)~='number' or type(ny)~='number' or nx~=nx or ny~=ny or nx<0 or nx>1 or ny<0 or ny>1 then S.ready=false; S.mx,S.my=nil,nil; return end
            local moved=S.last_mouse_x and (math.abs(nx-S.last_mouse_x)+math.abs(ny-S.last_mouse_y)>.0008)
            S.last_mouse_x,S.last_mouse_y=nx,ny
            if moved and not Input.controller then S.keyboard_mode=false end
            S.mx,S.my=(nx-V.ox)*V.aspect/V.scale,(ny-V.oy)/V.scale
            local d=yes(g_util.is_key_pressed(0x01)); local click=S.ready and d and not S.down; S.down=d; S.ready=true
            if S.drag then
                if d then S.dx=S.drag.dx+nx-S.drag.x; S.dy=S.drag.dy+ny-S.drag.y; layout() else S.drag=nil end
                return
            end
            if click then
                mouse_acted=true; S.nav_pending=nil
                S.keyboard_mode=false
                local handled=false
                for i=#S.hits,1,-1 do local t=S.hits[i]; if inside(t.x,t.y,t.w,t.h) then S.focus=t.id; S.trace.action(t.id,t.run); handled=true; break end end
                if not handled and inside(80,0,W-190,64) then S.drag={x=nx,y=ny,dx=S.dx,dy=S.dy} end
                return
            end
            if S.popup then
                local r=popup_rect(S.popup)
                if r and inside(r.x,r.y,r.w,r.h) then
                    if Input.just_pressed(241) then popup_page(S.popup,-1) end
                    if Input.just_pressed(242) then popup_page(S.popup,1) end
                end
            elseif inside(90,65,W-90,H-65) then
                if Input.just_pressed(241) then S.scroll=clamp(S.scroll-45,0,S.max_scroll); S.focus=nil; S.keyboard_mode=false end
                if Input.just_pressed(242) then S.scroll=clamp(S.scroll+45,0,S.max_scroll); S.focus=nil; S.keyboard_mode=false end
            end
        end)
        if not ok then S.mouse_failed=true; S.mx,S.my=nil,nil; log('Mouse unavailable: '..tostring(e)) end
    end
    if mouse_acted then return end
    if S.popup then
        local p=S.popup
        local q=p.query or ''; local changed=false
        for k=0x30,0x5A do
            if k<=0x39 or k>=0x41 then
                if edge(k) and p.primed and #q<48 then q=q..string.char(k); changed=true end
            end
        end
        for _,v in ipairs({{0x20,' '},{0xBD,'-'}}) do
            if edge(v[1]) and p.primed and #q<48 then q=q..v[2]; changed=true end
        end
        if edge(0x08) and p.primed then q=q:sub(1,-2); changed=true end
        p.primed=true
        if changed then S.keyboard_mode=true; popup_query(p,q); return end
        if pad.search then
            S.popup=nil; S.name_editor={text=q,title='Search dropdown',max_chars=48,submit=function(v) popup_query(p,v);S.popup=p end,cancel=function() S.popup=p end};return
        end
        if pad.clear then popup_query(p,'');return end
        if back or left then S.focus=p.id; S.popup=nil; return end
        if pageup or pagedown then S.keyboard_mode=true; popup_page(p,pageup and -1 or 1); return end
        if enter or right then
            local t=Nav.find(S.navitems,S.focus); if t then S.trace.action(t.id,t.run) end; return
        end
        if up or down then
            S.keyboard_mode=true
            local pos=nil
            for j,i in ipairs(p.matches) do if S.focus=='option'..i then pos=j; break end end
            if #p.matches>0 then
                pos=pos and clamp(pos+(up and -1 or 1),1,#p.matches) or (p.page-1)*DROP_ROWS+1
                p.page=(pos-1)//DROP_ROWS+1; S.focus='option'..p.matches[pos]
            end
            return
        end
    end
    if not S.popup and (pageup or pagedown) then
        S.keyboard_mode=true
        S.scroll=clamp(S.scroll+(pagedown and 120 or -120),0,S.max_scroll);S.focus=nil;S.nav_pending={visible=true};return
    end
    if not (tab or up or down or left or right or enter or pad.search or pad.clear) then return end
    S.keyboard_mode=true
    local items=S.navitems;local t=Nav.find(items,S.focus)
    if not t then
        local visible=Nav.first(S.focusables,'content')
        if Input.controller or left then focus(Nav.find(items,'nav'..S.page)) else focus(visible or Nav.first(items,'content') or Nav.find(items,'nav'..S.page)) end
        return
    end
    if enter then enter_item(t);return end
    if tab or pad.search or pad.clear then
        local n=#items; local at=0
        for i,v in ipairs(items) do if v.id==t.id then at=i;break end end
        if n>0 then focus(items[(at-1+(pad.clear and -1 or 1))%n+1]) end;return
    end
    if t.zone=='nav' then
        if right then enter_item(t)
        elseif left then set_visible(false)
        else focus(Nav.move(items,t,up and 'up' or 'down')) end
        return
    end
    if t.kind=='dropdown' and right then local next_item=Nav.move(items,t,'right'); if next_item then focus(next_item) else S.trace.action(t.id,t.run) end;return end
    if t.kind=='dropdown' and left then local previous=Nav.move(items,t,'left'); if previous then focus(previous) else navigate_back(t) end;return end
    if t.kind=='stepper' and (left or right) then S.trace.action(t.id..':adjust',t.adjust,right and 1 or -1);return end
    local dir=up and 'up' or (down or tab) and 'down' or left and 'left' or 'right'
    local dest=Nav.move(items,t,dir)
    if down and t.kind=='tab' then enter_item(t)
    elseif dest then focus(dest)
    elseif right and (t.kind=='tab' or t.kind=='back') then enter_item(t)
    elseif left then navigate_back(t)
    elseif up and t.zone=='content' then focus(Nav.find(items,'bannerinfo') or Nav.find(items,'nav'..S.page))
    elseif down and t.zone=='chrome' then focus(Nav.first(items,'content'))
    elseif up and t.zone=='chrome' then focus(Nav.find(items,'settings'))
    elseif down and t.zone=='content' and S.scroll<S.max_scroll then S.scroll=clamp(S.scroll+90,0,S.max_scroll) end
end
local function draw_order(order)
    local f=(GRAPHICS and GRAPHICS.SET_SCRIPT_GFX_DRAW_ORDER) or (UI and UI.SET_SCRIPT_GFX_DRAW_ORDER)
    if type(f)=='function' then read(f,order) end
end
 
S.background=require('auroraui_enhanced.lib.scheduler').new{budget=1,report=function(name,err)
    S.trace.event('WORKER ERROR',name..' | '..tostring(err)); log('Worker stopped: '..name..' | '..tostring(err))
end}
S.gui_pending={}
function S.callbacks_open() return not S.stopping and not S.unload_requested end
function S.start_workers()
    local function worker(name,fn,delay,on_error)
        assert(S.background.spawn(name,function()
            while true do
                local now=read(g_os and g_os.time_ms)
                if type(now)=='number' and now==now and math.abs(now)<math.huge then
                    local good,err=pcall(fn,now)
                    if not good then
                        if on_error then local clean,why=pcall(on_error);if not clean then log(name..' cleanup: '..tostring(why)) end end
                        error(err,0)
                    end
                end
                coroutine.yield(delay or 0)
            end
        end))
    end
    if world_runtime then worker('object-studio',world_runtime.tick,0) end
    worker('business-automation',factory_auto.tick,0,factory_auto.stop_all)
    worker('business-notifications',business_prefs.tick,250)
end
function S.begin_unload()
    S.stopping=true;S.unload_requested=false;S.gui_pending={}
    set_visible(false);S.hits={};S.focusables={};S.navitems={}
    S.background.seal();S.background.kill_all()
    local stages={{'notifications',function() notices.clear() end}}
     
    stages[#stages+1]={'player',function() return player_runtime.shutdown() end}
    stages[#stages+1]={'vehicle',function() return vehicle_runtime.shutdown() end}
    stages[#stages+1]={'online',function() if online_runtime and online_runtime.shutdown then return online_runtime.shutdown() end end}
    stages[#stages+1]={'businesses',function(step) return factory_auto.stop_all('Unload',step) end}
    stages[#stages+1]={'casino',function() if casino_runtime and casino_runtime.shutdown then return casino_runtime.shutdown() end end}
    local keys={};for k,h in pairs(helpers) do if h.shutdown then keys[#keys+1]=k end end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    for _,k in ipairs(keys) do local h=helpers[k];stages[#stages+1]={'heist '..tostring(h.title or k),function() return h.shutdown() end} end
    if world_runtime then stages[#stages+1]={'objects',function(step) return world_runtime.shutdown(step) end} end
    stages[#stages+1]={'textures',function(step) return sprite_release(step) end}
    S.shutdown=require('auroraui_enhanced.lib.shutdown').new(stages,function(event,detail) S.trace.event(event,detail);if event=='UNLOAD STAGE FAILED' then log(detail) end end,function()
        log('Unloading AuroraUI');S.trace.event('SESSION END','unload');return g_lua.unregister()
    end)
    S.shutdown.begin()
end
local function setup()
    g_gui.add_submenu('Lua Options',NAME); g_util.yield()
    g_gui.add_button(NAME,'Open / Close AuroraUI',function() if S.callbacks_open() then S.gui_pending.toggle=not S.gui_pending.toggle end end); g_util.yield()
    g_gui.add_button(NAME,'Unload AuroraUI',function() if S.callbacks_open() then S.unload_requested=true end end); g_util.yield()
    g_gui.add_toggle(NAME,'Native Sprites',S.sprites,'Use built-in game textures; disable to use drawn icons.',function(v) if S.callbacks_open() then S.gui_pending.sprites=yes(v) end end); g_util.yield()
    g_gui.add_toggle(NAME,'Debug Logging',S.debug,'Enable console diagnostics and more frequent UI trace samples.',function(v) if S.callbacks_open() then S.gui_pending.debug=yes(v) end end); g_util.yield()
end
local ok,e=S.trace.guard('setup',setup); if not ok then log(e); S.unload_requested=true end
if ok and not S.unload_requested then local good,why=pcall(S.start_workers);if not good then log('Worker setup: '..tostring(why));S.unload_requested=true end end
while true do
    if S.unload_requested and not S.stopping then
        S.begin_unload()
    elseif S.stopping then
        if S.shutdown then S.shutdown.tick() end
    elseif ok then
        local pending=S.gui_pending;S.gui_pending={}
        if pending.toggle then set_visible(not S.visible) end
        if pending.sprites~=nil then set_sprites(pending.sprites) end
        if pending.debug~=nil then S.debug=pending.debug end
        local now=read(g_os and g_os.time_ms)
        if type(now)=='number' and now==now and math.abs(now)<math.huge then
             
             
            S.background.tick(now)
            if casino_runtime and casino_runtime.tick then local good,err=pcall(casino_runtime.tick,now); if not good then S.trace.event("CASINO TICK ERROR",tostring(err)) end end
            if online_runtime then local good,err=pcall(online_runtime.tick,now); if not good then pcall(online_runtime.magnet.shutdown); S.trace.event('LOBBY MAGNET ERROR',tostring(err)) end end
            for _,runtime in ipairs({player_runtime,vehicle_runtime}) do local good,err=pcall(runtime.tick,now); if not good then pcall(runtime.shutdown); log('Player/Vehicle tick: '..tostring(err)) end end
            for _,h in pairs(helpers) do if h.tick then local tick_ok,tick_err=pcall(h.tick,now); if not tick_ok then S.trace.event('HEIST TICK ERROR',h.id..' | '..tostring(tick_err)); h.last='Automation error: '..tostring(tick_err); local clean,err=pcall(h.shutdown); if not clean then log(h.title..' cleanup: '..tostring(err)) end end end end
        else
             
            if not S.clock_failed then S.clock_failed=true;local good,err=pcall(factory_auto.stop_all,'Clock unavailable');if not good then log(err) end end
        end
        if type(now)=='number' and now==now and math.abs(now)<math.huge then S.clock_failed=false end
        if S.visible then S.trace.sample(table.concat({pages[S.page] or '?',S.popup and S.popup.id or (S.name_editor and 'editor' or 'page'),tostring(S.focus or '-'),tostring(S.render_tier or '-'),Input.controller and 'pad' or S.keyboard_mode and 'keys' or 'mouse'},' | '),S.debug); S.trace.stage('INPUT BEGIN',pages[S.page]) end
        local good,err=S.trace.guard('input',poll)
        S.trace.stage('INPUT END',good and 'ok' or 'failed')
        if not good then S.status='Input error - menu hotkey to retry'; if not S.input_error then log('Input: '..tostring(err)); S.input_error=true end else S.input_error=false end
        if good and not S.drag then save_config(false) end
        if S.visible then
            if not S.trace.sampling then S.trace.sample(table.concat({pages[S.page] or '?',S.popup and S.popup.id or (S.name_editor and 'editor' or 'page'),tostring(S.focus or '-'),tostring(S.render_tier or '-'),Input.controller and 'pad' or S.keyboard_mode and 'keys' or 'mouse'},' | '),S.debug) end
            draw_order(7); good,err=S.trace.guard('render',render); draw_order(4)
            S.trace.finish(good and ('sprites=%d rects=%d text=%d combined=%d tier=%s'):format(S.sprite_count,S.rect_count,S.text_count,S.sprite_count+S.rect_count,budget.names[(S.render_tier or 0)+1]) or 'render failed')
            if not good then S.counting=false; set_visible(false); log('Render: '..tostring(err)) end
        elseif S.trace.sampling then S.trace.finish('menu closed') end
        if not S.visible and vehicle_runtime.speedometer and not yes(read(function() return native_registry.call('HUD.IS_PAUSE_MENU_ACTIVE') end)) and not yes(read(function() return native_registry.call('CAMERA.IS_SCREEN_FADING_OUT') end)) and not yes(read(function() return native_registry.call('CAMERA.IS_SCREEN_FADED_OUT') end)) then
            local speed_ok,speed,maximum,engine=pcall(vehicle_runtime.speed)
            if speed_ok and type(speed)=='number' then
                draw_order(7)
                local hud_ok=pcall(function()
                    local positions={{.86,.77},{.14,.72},{.86,.24}}
                    local x,y=table.unpack(positions[vehicle_runtime.gauge_position or 1] or positions[1])
                    local unit=vehicle_runtime.gauge_unit or 1; local factor=({2.236936,3.6,1})[unit] or 2.236936; local name=({'MPH','KM/H','M/S'})[unit] or 'MPH'
                    local current=speed*factor; local max=math.max(20,math.ceil((maximum or 60)*factor/20)*20)
                    local ratio=clamp(current/max,0,1); local a=engine==false and 145 or 255
                    local aspect=read(GRAPHICS and GRAPHICS.GET_ASPECT_RATIO,false); if type(aspect)~='number' or aspect<1 or aspect>4 then aspect=16/9 end
                    local k=clamp(vehicle_runtime.gauge_scale or .68,.4,1); local rx,ry=.062*(16/9)/aspect*k,.062*(16/9)*k
                    local bw,bh=.158*(16/9)/aspect*k,.25*k
                    native_rect(x,y,bw,bh,{12,11,19},clamp(vehicle_runtime.gauge_alpha or 180,100,240))
                    for i=0,24 do local t=i/24; local angle=math.rad(135+270*t); local size=(i%6==0 and .0042 or .0026)*k
                        local c=t<=ratio and speed>.05 and (t>=.85 and C.warn or C.accent) or {75,72,87}
                        native_rect(x+math.cos(angle)*rx,y+math.sin(angle)*ry,size*(16/9)/aspect,size*(16/9),c,a)
                    end
                    native_text(x,y-.071*k,'SPEED',.28*k,C.muted,true,a)
                    native_text(x,y-.033*k,string.format('%03d',math.floor(current+.5)),.72*k,C.white,true,a)
                    native_text(x,y+.024*k,name,.30*k,C.accent,true,a)
                    native_text(x,y+.061*k,string.format('%.0f %s',speed*(unit==1 and 3.6 or 2.236936),unit==1 and 'km/h' or 'mph'),.27*k,C.muted,true,a)
                end)
                draw_order(4)
                if not hud_ok then vehicle_runtime.speedometer=false end
            end
        end
         
         
         
        if S.notifications and notices.count()>0 then
            local toast_now=read(g_os and g_os.time_ms)
            if type(toast_now)~='number' then toast_now=now end
            local area
            if S.visible then area={x=V.ox,y=V.oy,w=W*V.scale/V.aspect,h=H*V.scale} end
            local aspect=read(GRAPHICS and GRAPHICS.GET_ASPECT_RATIO,false) or V.aspect
            draw_order(7)
            local n_ok,n_err=S.trace.guard('notifications',notices.draw,toast_now,aspect,area,S.animations,S.popup~=nil or S.name_editor~=nil)
            draw_order(4)
            if not n_ok then notices.clear(); S.notifications=false; log('Notifications disabled: '..tostring(n_err)) end
        end
    end
    g_util.yield()
end
