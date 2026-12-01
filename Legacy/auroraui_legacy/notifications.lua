-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function state.clean_notice(message)
    local value=tostring(message or '')
    while true do
        local cleaned,n=value:gsub('^%s*%[string .-%]:%d+:%s*','',1)
        if n==0 then cleaned,n=value:gsub('^%s*[^\r\n]-%.lua:%d+:%s*','',1) end
        if n==0 then cleaned,n=value:gsub('^%s*%[C%]:%s*','',1) end
        if n==0 then break end
        value=cleaned
    end
    value=value:gsub('~',''):gsub('[%c]',' '):match('^%s*(.-)%s*$')
    return value~='' and value or 'An unexpected error occurred'
end
function notice(s,tone)
    if not state.notifications or state.stop or unload_requested then return end
    local value=state.clean_notice(s)
    if not state.debug_logging then
        value=value:gsub('%s*%(see log%)','; enable Debug Logging and retry')
        value=value:gsub('see log','enable Debug Logging and retry')
        value=value:gsub('diagnostics logged','diagnostics checked (Debug Logging off)')
    end
    if #value>140 then value=value:sub(1,137)..'...' end
    local t=now(); local q=state.notice_queue; local last=q[#q]
    if last and last.message==value and t-last.start<500 then return end
    if #q>=3 then table.remove(q,1) end
    q[#q+1]={message=value,tone=tone or 'info',start=t}
end
-- Enhanced notification geometry and timing, using verified Legacy draw signatures.
function state.render_notices(t)
    if not state.notifications then return end
    local q=state.notice_queue
    for i=#q,1,-1 do if t-q[i].start>=4200 then table.remove(q,i) end end
    local function rect_at(x,y,w,h,r,g,b,a)
        if w>0 and h>0 then raw_rect(x+w/2,y+h/2,w,h,r,g,b,a) end
    end
    local function rounded_at(x,y,w,h,r,g,b,a)
        local rx=.006; local ry=rx*16/9
        for i=0,3 do
            local v=(i+.5)/4; local inset=rx*(1-math.sqrt(1-(1-v)^2))
            rect_at(x+inset,y+i*ry/4,w-2*inset,ry/4,r,g,b,a)
            rect_at(x+inset,y+h-(i+1)*ry/4,w-2*inset,ry/4,r,g,b,a)
        end
        rect_at(x,y+ry,w,h-2*ry,r,g,b,a)
    end
    local function notice_text(x,y,s,scale,r,g,b,a)
        UI.SET_TEXT_FONT(0); UI.SET_TEXT_SCALE(0.0,scale); UI.SET_TEXT_COLOUR(r,g,b,a); UI.SET_TEXT_CENTRE(false)
        state.ui.counts.text=state.ui.counts.text+1; UI.BEGIN_TEXT_COMMAND_DISPLAY_TEXT('STRING'); UI.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME(state.ui.budget.trim(s,99))
        UI.END_TEXT_COMMAND_DISPLAY_TEXT(x,y,0)
    end
    local w=.30
    for i,n in ipairs(q) do
        local age=math.max(0,t-n.start)
        local opacity=clamp(math.min(1,age/180,(4200-age)/350),0,1)
        local a=math.floor(opacity*255+.5)
        local x,y=.975-w+(1-opacity)*.025,.055+(i-1)*.092
        local r,g,b=table.unpack(accents[state.accent]); if n.tone=='error' then r,g,b=244,105,117 end
        rounded_at(x,y,w,.081,24,20,33,math.floor(a*.95))
        rect_at(x+.0025,y+.0105,.003,.060,r,g,b,a)
        notice_text(x+.011,y+.006,n.tone=='error' and 'AURORA / ERROR' or 'AURORA',.25,r,g,b,a)
        local max=56; local line=n.message:sub(1,max)
        if #n.message>max then local cut=line:match('^.*() '); if cut and cut>max/2 then line=line:sub(1,cut-1) end end
        local rest=n.message:sub(#line+1):gsub('^%s+','')
        notice_text(x+.011,y+.027,line,.26,245,239,255,a)
        if #rest>0 then notice_text(x+.011,y+.048,#rest>max and rest:sub(1,max-3)..'...' or rest,.25,219,211,233,a) end
        local remaining=w*clamp(1-age/4200,0,1)
        rect_at(x,y+.077,remaining,.002,r,g,b,a)
    end
end
end
