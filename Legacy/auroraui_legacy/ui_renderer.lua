-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function raw_rect(x,y,w,h,r,g,b,a)
    state.ui.counts.rects=state.ui.counts.rects+1; return UI.DRAW_RECT(x,y,w,h,r,g,b,a,false)
end
function point(x,y) local k=state.scale/100; return .5+(x-.5)*k+state.dx,.5+(y-.5)*k+state.dy end
function inverse(x,y) local k=state.scale/100; return .5+(x-.5-state.dx)/k,.5+(y-.5-state.dy)/k end
function fill(x,y,w,h,r,g,b,a)
    local px,py=point(x+w/2,y+h/2); local k=state.scale/100
    raw_rect(px,py,w*k,h*k,r,g,b,math.floor((a or 255)*state.alpha+.5))
end
-- Native sprite path with one fixed wrapper signature, no speculative retry.
function state.ui.sprite(dict,texture,x,y,w,h,r,g,b,a,angle)
 local u=state.ui
 if not state.sprites or u.sprite_failed or w<=0 or h<=0 or u.counts.sprites>=170 then return false end
 if not UI or type(UI.DRAW_SPRITE)~='function' or type(UI.HAS_STREAMED_TEXTURE_DICT_LOADED)~='function' or type(UI.REQUEST_STREAMED_TEXTURE_DICT)~='function' then return false end
 local d=u.dicts[dict] or {frame=-1,next=0};u.dicts[dict]=d
 if d.frame~=u.frame then
  d.frame=u.frame;d.ready=yes(read(UI.HAS_STREAMED_TEXTURE_DICT_LOADED,dict))
  if not d.ready and u.frame>=d.next then d.next=u.frame+60;local ok,v=pcall(UI.REQUEST_STREAMED_TEXTURE_DICT,dict,false);d.requested=ok and v~=false end
 end
 if not d.ready then return false end
 local px,py=point(x+w/2,y+h/2);local k=state.scale/100
 local key=dict..'/'..texture;u.texture_seen=u.texture_seen or {};if not u.texture_seen[key] then u.texture_seen[key]=true;u.trace.event('SPRITE FIRST',key..' | 11 args') end
 local ok,v=pcall(UI.DRAW_SPRITE,dict,texture,px,py,w*k,h*k,angle or 0,r,g,b,math.floor((a or 255)*state.alpha+.5))
 if not ok or v==false then u.sprite_failed=true;u.trace.event('SPRITE FALLBACK',tostring(v));return false end
 u.counts.sprites=u.counts.sprites+1;return true
end
function state.ui.release()
 for dict,d in pairs(state.ui.dicts) do if d.requested then read(UI.SET_STREAMED_TEXTURE_DICT_AS_NO_LONGER_NEEDED,dict) end end
 state.ui.dicts={}
end
function round(x,y,w,h,r,g,b,a,radius)
 if w<=0 or h<=0 then return end
 local u=state.ui;local aspect=u.aspect
 local rx=math.min(radius or .006,w/2,h/(2*aspect)); local ry=rx*aspect
 if rx<=0.0005 then fill(x,y,w,h,r,g,b,a);return end
 -- Keep silhouettes rounded in every quality tier. Reserve sprite headroom for rings.
 local quota=state.page==1 and 48 or 88
 if (a==nil or a==255) and state.alpha>=.99 and u.corners+4<=quota and u.counts.sprites+4<=145 then
  local d=2*rx/.78;local dy=d*aspect
  if u.sprite('mpinventory','in_world_circle',x+rx-d/2,y+ry-dy/2,d,dy,r,g,b) and
     u.sprite('mpinventory','in_world_circle',x+w-rx-d/2,y+ry-dy/2,d,dy,r,g,b) and
     u.sprite('mpinventory','in_world_circle',x+rx-d/2,y+h-ry-dy/2,d,dy,r,g,b) and
     u.sprite('mpinventory','in_world_circle',x+w-rx-d/2,y+h-ry-dy/2,d,dy,r,g,b) then
   u.corners=u.corners+4;fill(x+rx,y,w-2*rx,h,r,g,b,a);fill(x,y+ry,w,h-2*ry,r,g,b,a);return
  end
 end
 local n=u.tier==0 and 3 or 2
 for i=0,n-1 do local t=(i+.5)/n;local inset=rx*(1-math.sqrt(1-(1-t)^2));fill(x+inset,y+i*ry/n,w-2*inset,ry/n,r,g,b,a);fill(x+inset,y+h-(i+1)*ry/n,w-2*inset,ry/n,r,g,b,a) end
 if h>2*ry then fill(x,y+ry,w,h-2*ry,r,g,b,a) end
end
function state.ui.gradient(x,y,w,h,r,g,b)
 local u=state.ui;local radius=.006
 round(x,y,w,h,r,g,b,255,radius)
 -- Inset gradient avoids covering the rounded perimeter.
 if u.sprite('commonmenu','gradient_nav',x+radius,y+.003,w-2*radius,h-.006,r,g,b,180) then return end
 if u.tier==0 then fill(x+radius,y+.004,w-2*radius,.003,math.min(255,r+18),math.min(255,g+18),math.min(255,b+18),130) end
end
function state.ui.focus(x,y,w,h,r,g,b)
 fill(x+.004,y+.009,.002,h-.018,r,g,b)
 fill(x+.010,y+.002,w-.020,.0015,r,g,b)
end
function text(x,y,s,scale,r,g,b,center)
    state.ui.counts.text=state.ui.counts.text+1; x,y=point(x,y); UI.SET_TEXT_FONT(0); UI.SET_TEXT_SCALE(0.0,scale*state.scale/100); UI.SET_TEXT_COLOUR(r,g,b,math.floor(255*state.alpha+.5)); UI.SET_TEXT_CENTRE(center==true)
    UI.BEGIN_TEXT_COMMAND_DISPLAY_TEXT('STRING'); UI.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME(state.ui.budget.trim(tostring(s):gsub('~',''):gsub('%c',' '),99))
    UI.END_TEXT_COMMAND_DISPLAY_TEXT(x,y,0)
end
function hit(x,y,w,h)
    local mx,my=state.mouse_x,state.mouse_y; if not mx then return false end
    mx,my=inverse(mx,my); return mx>=x and mx<=x+w and my>=y and my<=y+h
end
function ring(cx,cy,progress,r,g,b)
 local u=state.ui;local segments=u.tier==0 and 16 or u.tier==1 and 12 or 10;local rx=.021;local ry=rx*u.aspect
 if u.tier==2 then
  fill(cx-.027,cy-.004,.054,.008,56,48,72)
  if progress and progress>0 then fill(cx-.027,cy-.004,.054*clamp(progress,0,1),.008,r,g,b) end
  return true
 end
 local sw=2*math.pi*rx/segments*1.12;local sh=sw*u.aspect
 local lit=progress and math.floor(clamp(progress,0,1)*segments+.5) or 0
 for j=0,segments-1 do local a=-math.pi/2+2*math.pi*(j+.5)/segments;local on=j<lit;local cr,cg,cb=on and r or 56,on and g or 48,on and b or 72;local x,y=cx+rx*math.cos(a)-sw/2,cy+ry*math.sin(a)-sh/2
  if not u.sprite('mpinventory','in_world_circle',x,y,sw,sh,cr,cg,cb) then fill(x,y,sw,sh,cr,cg,cb) end
 end
 return false
end
function short(s,n) return state.ui.budget.trim(s,n) end
-- Enhanced fallback text-width estimate, no extra native bindings needed.
function fit(s,scale,width,minscale)
    s=tostring(s or ''); if s=='' then return s,scale end
    local estimated=#s*scale*.029
    if estimated<=width then return s,scale end
    scale=math.max(minscale or .20,scale*width/estimated*.98)
    return short(s,math.max(4,math.floor(width/(scale*.029)))),scale
end
function centered(x,cy,s,scale,r,g,b,left)
    text(x,cy-scale*.050,s,scale,r,g,b,not left)
end
-- Enhanced dashboard palette; semantic colours do not depend on the selected accent.
function accent_tint(r,g,b)
    local function tint(c,base) return math.floor(base*.8+c*.2+.5) end
    return tint(r,23),tint(g,20),tint(b,31)
end
function render()
    local u=state.ui; local theme=u.themes[state.accent]
    u.trace.stage('RENDER CHROME',pages[state.page])
    local r,g,b=table.unpack(accents[state.accent])
    local hr,hg,hb=accent_tint(r,g,b)
    round(.154,.124,.692,.752,0,0,0,90,.014)
    round(.160,.130,.680,.740,theme.border[1],theme.border[2],theme.border[3],255,.012)
    round(.161,.132,.678,.736,theme.top[1],theme.top[2],theme.top[3],255,.011)
    if u.tier<2 then u.sprite('commonmenu','gradient_bgd',.164,.151,.672,.696,255,255,255,160) end
    round(.165,.135,.670,.077,theme.panel[1],theme.panel[2],theme.panel[3],255,.008); fill(.160,.212,.680,.002,r,g,b)
    round(.176,.151,.025,.040,r,g,b); text(.1885,.151,'A',.48,255,255,255,true)
    for i,v in ipairs({{'Au',0},{'r',2},{'o',3},{'ra',4},{'UI',6}}) do local c=gradient[i];text(.211+v[2]*.014,.145,v[1],.52,c[1],c[2],c[3]) end
    text(.211,.181,'LEGACY / NATIVE HUD',.23,169,158,189); centered(.725,.170,'v2.0',.29,187,178,205)
    round(.769,.146,.030,.048,45,35,60); round(.805,.146,.026,.048,54,34,58)
    centered(.784,.170,'<',.36,230,219,246); centered(.818,.170,'X',.33,245,226,240)
    round(.165,.219,.158,.593,theme.panel[1],theme.panel[2],theme.panel[3])
    for i,label in ipairs(pages) do local y=.260+(i-1)*.044
        if i==state.page then state.ui.gradient(.171,y,.142,.040,theme.button[1],theme.button[2],theme.button[3]); if state.focus=='sidebar' then u.focus(.171,y,.142,.040,r,g,b) end elseif hit(.171,y,.142,.040) then round(.171,y,.142,.040,theme.hover[1],theme.hover[2],theme.hover[3]) end
        u.navicons=u.navicons or {[2]={'mpinventory','mp_specitem_ped'},[3]={'mpinventory','mp_specitem_car'},[4]={'mpinventory','mp_specitem_cash'},[5]={'mpinventory','mp_specitem_package'},[6]={'commonmenutu','custom_mission'},[8]={'mpleaderboard','leaderboard_globe_icon'}}
        local asset=u.navicons[i];local drawn=asset and u.sprite(asset[1],asset[2],.177,y+.007,.014,.014*u.aspect,230,220,248)
        if not drawn then
          local shapes={
            [1]={{-5,-4,10,1},{-4,-3,1,8},{3,-3,1,8},{-4,4,8,1},{-1,1,2,4}},
            [7]={{-5,-5,10,1},{-5,4,10,1},{-5,-4,1,8},{4,-4,1,8},{-3,-3,2,2},{2,2,2,2},{-1,-1,2,2}},
            [9]={{-5,-4,10,1},{-5,0,10,1},{-5,4,10,1},{-3,-5,2,3},{2,-1,2,3},{-1,3,2,3}},
            [10]={{-5,4,10,1},{-5,2,2,2},{-3,0,2,2},{-1,-2,2,2},{1,0,2,2},{3,2,2,2}},
            [11]={{-5,-2,10,1},{-5,4,10,1},{-5,-1,1,5},{4,-1,1,5},{-2,-4,4,2}},
            [12]={{-4,-4,6,1},{-5,-3,1,6},{2,-3,1,6},{-4,3,6,1},{2,3,2,2},{4,5,2,2}}}
          if shapes[i] then for _,v in ipairs(shapes[i]) do fill(.184+v[1]*.0012,y+.020+v[2]*.0012*u.aspect,v[3]*.0012,v[4]*.0012*u.aspect,r,g,b) end
          else centered(.184,y+.020,({'O','P','V','B','C','H','D','N','S','W','E','F'})[i],.25,r,g,b) end
        end
        centered(.198,y+.020,label,.30,i==state.page and 247 or 177,i==state.page and 240 or 170,i==state.page and 255 or 192,true)
    end
    local crumbs={pages[state.page]}
    if feature.is_page() then for _,entry in ipairs(feature.stack) do crumbs[#crumbs+1]=entry.label end
    elseif state.business_detail then if state.business_section then crumbs[#crumbs+1]=state.business_section=='fronts' and 'Money Fronts' or 'Property businesses' end; crumbs[#crumbs+1]=state.business_detail
    elseif state.business_section then crumbs[#crumbs+1]=state.business_section=='fronts' and 'Money Fronts' or 'Property businesses'
    elseif state.overview_tools then crumbs[#crumbs+1]='Tools' end
    if state.business_sub then
        local titles={shared='All business controls',automation='Business Automation',settings='Automation Settings',sales='Sell Mission Settings',safes='Safe Management',remote='Remote Computers',warehouse='Warehouse tools',vehiclewarehouse='Vehicle Warehouse',factory='Business controls',nightclub='Business controls',goods='Warehouse goods',salvage='Weekly robbery vehicles',autoshop='Auto Shop contract controls',salvageplanning='Robbery planning',salvagestatus='Mission status'}
        local function sub_title(sub) return titles[sub] or sub:gsub('^safe:','Safe: '):gsub('^filter:','Mission filters '):gsub('^hub:','Warehouse good '):gsub('^salvage_slot:','Vehicle ') end
        for _,parent in ipairs(state.sub_stack or {}) do if parent.key then crumbs[#crumbs+1]=sub_title(parent.key) end end
        crumbs[#crumbs+1]=sub_title(state.business_sub)
    end
    local breadcrumb,bs=fit(table.concat(crumbs,' / '),.24,.482,.20)
    text(.338,.227,breadcrumb,bs,160,150,180)
    local report=report_page_active()
    local heading=report and (state.business_sub and crumbs[#crumbs] or state.business_detail or (state.overview_tools and 'Overview tools') or (state.business_section and crumbs[#crumbs]) or (state.page==5 and 'Cargo Warehouses' or state.page==4 and 'Businesses' or 'Business overview')) or crumbs[#crumbs]
    local ht,hs=fit(heading,.46,.37,.26); text(.338,.253,ht,hs,248,244,255)
    if report then text(.340,.286,business.status,.21,169,158,189) end
    u.trace.stage('ROW BUILD BEGIN',table.concat(crumbs,' / '));local list=rows();u.trace.stage('ROW BUILD END',#list);sync_selection(list);u.trace.stage('RENDER CONTENT',table.concat(crumbs,' / '))
    if u.popup then u.render_popup() elseif overview_root() then render_overview(list,r,g,b) else
    if #list==0 then
        round(.338,.311,.482,.12,30,25,41)
        text(.350,.325,'Module not installed',.39,245,240,255)
        text(.350,.367,'This page is reserved for a future Legacy module.',.27,174,164,194)
    end
    local bands,pos=content_bands(list)
    local first=report_first()
    for bi=first,math.min(#bands,first+6) do
        for _,i in ipairs(bands[bi]) do
            local row=list[i]; local x,y,w,h,compact=content_cell(bands,pos,i,first)
            local cy=y+h/2; local active=state.focus=='content' and i==state.selection
            local hovered=hit(x,y,w,h)
            local c=active and theme.button or hovered and theme.hover or compact and theme.field or theme.panel
            if active or hovered then u.gradient(x,y,w,h,c[1],c[2],c[3]) else round(x,y,w,h,c[1],c[2],c[3]) end
            if active then u.focus(x,y,w,h,r,g,b) end
            local vr,vg,vb=187,179,206; if active then vr,vg,vb=r,g,b end
            if compact then
                local left=x+.010
                if row.swatch then local sr,sg,sb=table.unpack(row.swatch); round(left,cy-.013,.017,.026,sr,sg,sb,255,.003); left=left+.023 end
                local label,ls=fit(row.label,.28,x+w-.028-left,.20)
                local subtitle=feature.tile_hints and feature.tile_hints[row.label]
                centered(left,subtitle and cy-.010 or cy,label,ls,245,242,255,true)
                if subtitle then local st,ss=fit(subtitle,.21,x+w-.028-left,.18); centered(left,cy+.013,st,ss,168,157,189,true) end
                centered(x+w-.014,cy,'>',.30,r,g,b)
            elseif row.named and row.slider then
                local label,ls=fit(row.label,.24,.430,.19); text(.350,y+.001,label,ls,183,173,202)
                local v,vs=fit(row.value,.32,.380,.19); centered(.579,y+.038,v,vs,245,242,255)
                centered(.356,y+.037,'<',.30,r,g,b); centered(.802,y+.037,'>',.30,r,g,b)
            elseif row.slider then
                local label,ls=fit(row.label,.33,.310,.20); centered(.350,cy,label,ls,245,242,255,true)
                local sl=row.slider; local fraction=sl.max>sl.min and clamp((sl.value-sl.min)/(sl.max-sl.min),0,1) or 0
                fill(.680,cy-.003,.069,.006,68,59,82)
                if fraction>0 then fill(.680,cy-.003,.069*fraction,.006,r,g,b) end
                fill(.680+.069*fraction-.002,cy-.009,.004,.018,241,235,250)
                local v,vs=fit(row.value,.26,.064,.19); centered(.783,cy,v,vs,vr,vg,vb)
            elseif row.kind=='toggle' or row.change then
                local label,ls=fit(row.label,.33,.357,.20); centered(.350,cy,label,ls,245,242,255,true)
                local on=row.value=='On'; local tr,tg,tb=70,61,85; if on then tr,tg,tb=r,g,b end
                round(.773,cy-.011,.034,.022,tr,tg,tb,255,.007)
                round(on and .792 or .776,cy-.008,.012,.016,240,235,249,255,.005)
                centered(.748,cy,on and 'ON' or 'OFF',.25,on and 116 or vr,on and 218 or vg,on and 157 or vb)
            elseif row.kind=='business' then
                local d=row.data; local label,ls=fit(row.label,.30,.26,.20)
                text(.350,y+.003,label,ls,245,242,255)
                if d.heat and d.heat>=75 then vr,vg,vb=241,172,83 end
                local v,vs=fit(row.value,.27,.16,.19); centered(.719,y+.016,v,vs,vr,vg,vb)
                local sr,sg,sb=supply_colour(d,166,156,184)
                if d.owned~=true then sr,sg,sb=145,143,158 end
                local desc,ds=fit(d.owned==true and (d.secondary or d.metric) or (d.owned==false and 'Not owned' or 'Ownership unavailable'),.22,.26,.19)
                text(.350,y+.030,desc,ds,sr,sg,sb)
                if d.owned==true and d.value~=nil and d.cap and d.cap>0 then
                    local f=clamp(d.value/d.cap,0,1); fill(.641,y+.039,.138,.005,74,65,91)
                    if f>0 then local cr,cg,cb=meter_colour(d,r,g,b); fill(.641,y+.039,.138*f,.005,cr,cg,cb) end
                end
            elseif row.progress~=nil then
                local label,ls=fit(row.label,.30,.265,.20); text(.350,y+.003,label,ls,245,242,255)
                local cr,cg,cb=r,g,b; if row.tone=='good' then cr,cg,cb=116,218,157 elseif row.tone=='warning' then cr,cg,cb=241,172,83 end
                local v,vs=fit(row.value,.27,.17,.19); centered(.719,y+.016,v,vs,cr,cg,cb)
                fill(.641,y+.039,.138,.005,74,65,91); if row.progress>0 then fill(.641,y+.039,.138*row.progress,.005,cr,cg,cb) end
            elseif row.kind=='submenu' then
                local label,ls=fit(row.label,.33,.275,.20); centered(.350,cy,label,ls,245,242,255,true)
                if row.value then local v,vs=fit(row.value,.27,.15,.19); centered(.718,cy,v,vs,vr,vg,vb) end
                centered(.800,cy,'>',.34,r,g,b)
            elseif row.action and not row.value then
                local label,ls=fit(row.label,.33,.382,.20); centered(.350,cy,label,ls,245,242,255,true)
                round(.752,y+.008,.057,h-.016,54,42,72,255,.004)
                centered(.7805,cy,'RUN',.27,221,202,249)
            else
                local label,ls=fit(row.label,.33,.265,.20); centered(.350,cy,label,ls,245,242,255,true)
                if row.swatch then local sr,sg,sb=table.unpack(row.swatch); round(.610,cy-.014,.025,.028,sr,sg,sb,255,.003) end
                local value,vs=fit(row.value or '>',.32,.178,.19); if row.tone=='good' then vr,vg,vb=116,218,157 elseif row.tone=='warning' then vr,vg,vb=241,172,83 end; centered(.718,cy,value,vs,vr,vg,vb)
            end
        end
    end
    if #bands>7 then
        local track=.441; local h=track*7/#bands
        fill(.826,.311,.002,track,58,49,74); fill(.825,.311+(track-h)*(first-1)/(#bands-7),.004,h,r,g,b)
    end
    end
    u.trace.stage('RENDER FOOTER'); round(.165,.817,.670,.048,theme.panel[1],theme.panel[2],theme.panel[3],255,.006)
    fill(.176,.837,.005,.009,116,218,157)
    centered(.186,.841,'READY',.26,187,214,197,true)
    local footer,fs=fit('D-pad / Arrows: Navigate   A / Enter: Select   B / Left: Back',.27,.53,.19)
    centered(.561,.841,footer,fs,195,187,215)
end
end
