 
local Reports=require('auroraui_enhanced.business_reports')
return function(S,ui,helpers,factory_auto)
 local panel,button,label,C=ui.panel,ui.button,ui.label,ui.C
 local page,filter,detail=1,'All',nil
 local filters={'All','Business','Cargo','Property','Low supplies'}
 local snapshot,err,next_refresh=nil,'Waiting for report',0
 local seen_revision=-1
 local danger={244,112,136}
 local function supply_color(v) if v<=15 then return danger elseif v<=30 then return C.warn else return C.green end end
 local function now() if g_os and type(g_os.time_ms)=='function' then local ok,v=pcall(g_os.time_ms); if ok and type(v)=='number' then return v end end return nil end
 local function refresh()
  local t=now(); next_refresh=t and t+(t<(S.business_report_fast_until or 0) and 1000 or 5000) or math.huge
  local ok,r,e=pcall(Reports.snapshot)
  snapshot=ok and r or nil; if snapshot then err=nil else err=tostring(ok and e or r):gsub('^.-:%d+: ', '') end
  S.overview_report_status=snapshot and 'LIVE REPORTS' or 'REPORTS OFFLINE'
  S.overview_report_ok=snapshot~=nil
  S.overview_footer=snapshot and (#snapshot.cards..' owned | '..snapshot.unknown..' unknown | Reports ready') or 'Reports unavailable'
 end
 local function money(v)
  if type(v)~='number' then return '--' end
  local str=string.format('%.0f',v); return '$'..str:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,','')
 end
 local function ratio(v,max) if type(v)=='number' and type(max)=='number' and max>0 and v>=0 then return math.min(1,v/max) end end
 local function count(v) return v~=nil and tostring(v) or '--' end
 local function metric(d)
  if d.stock~=nil then return 'Stock: '..count(d.stock)..' / '..count(d.cap),ratio(d.stock,d.cap),d.stock_mismatch and C.warn or C.accent end
  if d.heat~=nil then return 'Heat: '..d.heat..'%',ratio(d.heat,100),d.heat>=75 and C.warn or C.accent end
  if d.income~=nil then return 'Income: '..d.income..'%',ratio(d.income,100),C.accent end
  if d.safe~=nil then return 'Safe: '..money(d.safe),ratio(d.safe,d.safe_cap),C.accent end
  if d.contract~=nil then local names={'Union Depository','Superdollar Deal','Bank Contract','ECU Job','Prison Contract','Agency Deal','Lost Contract','Data Contract'}; return names[d.contract+1] or 'No contract',nil,C.accent end
  return 'Owned - metric unavailable',nil,C.accent
 end
 local function ring(cx,cy,v,color,n)
   
  if type(v)~='number' or v~=v or v==math.huge or v==-math.huge then v=nil end
  if v then v=math.max(0,math.min(1,v)) end
  local caption=v and (math.floor(v*100+.5)..'%') or '--'
  local function linear()
   ui.fill(cx-25,cy+13,50,4,C.field)
   if v and v>0 then ui.fill(cx-25,cy+13,50*v,4,color) end
   label(cx,cy-3,caption,12,v and C.white or C.muted,true,nil,0)
  end
  if n<=0 then linear();return end
   
   
  local reverse=v and v>.5
  if not ui.circle_sprite(cx,cy,52,reverse and color or C.border) then linear();return end
  if v and v>0 and v<1 then
   local fraction=reverse and (1-v) or v
   local sweep=fraction*2*math.pi
   local start=(reverse and v*2*math.pi or 0)-math.pi/2
   local arc_color=reverse and C.border or color
    
   local radius=21; local diameter=10
   local inset=math.asin(diameter/(2*radius))
   if sweep<2*inset then
    diameter=math.min(diameter,2*radius*math.sin(sweep/2))
    inset=sweep/2
   end
   local span=math.max(0,sweep-2*inset)
   local steps=math.max(1,math.ceil(fraction*n))
   for i=0,steps do
    local angle=start+inset+span*i/steps
    if not ui.circle_sprite(cx+radius*math.cos(angle),cy+radius*math.sin(angle),diameter,arc_color) then linear();return end
   end
  end
  if not ui.circle_sprite(cx,cy,36,C.panel) then linear();return end
  label(cx,cy,caption,12,v and C.white or C.muted,true,nil,0)
 end
 local function supply_bar(x,y,w,h,color)
  if w<=0 then return end
  local r=math.min(h/2,w/2)
  local inset=r*(1-math.sqrt(.75))
  ui.fill(x+inset,y,w-2*inset,h/4,color)
  ui.fill(x,y+h/4,w,h/2,color)
  ui.fill(x+inset,y+h*.75,w-2*inset,h/4,color)
 end
 local function stop_all()
  local failed=0
  if factory_auto then local ok=pcall(factory_auto.stop_all); if not ok then failed=failed+1 end end
  for _,h in pairs(helpers) do if h.shutdown then local ok=pcall(h.shutdown); if not ok then failed=failed+1 end end end
  ui.note(failed==0 and 'Automation stopped; cleanup routines finished' or ('Cleanup failed in '..failed..' helper group(s)'),failed==0 and 'success' or 'error')
 end
 return function(x,y,w)
  local t=now(); local rev=S.business_report_revision or 0
  if rev~=seen_revision or (not snapshot and next_refresh==0) or (t and t>=next_refresh) then seen_revision=rev;refresh() end
  local dw=w-342
  ui.dropdown('overview:filter',x,y,dw,filters,function()
   for i,f in ipairs(filters) do if f==filter then return i end end; return 1
  end,function(i) filter=filters[i] or 'All'; page=1; detail=nil end)
  button('overview:refresh',x+dw+8,y,152,36,'Refresh reports',refresh,true)
  button('overview:stop',x+dw+168,y,174,36,'Stop automation',stop_all)
  local yy=y+48; local cw=(w-14)/2
  if not snapshot then
   detail=nil
   panel(x,yy,w,180,'Reports unavailable',function(px,py,pw)
    label(px,py+15,'Reports could not be read. Check the reason below.',18,C.warn,false,pw)
    label(px,py+48,err or 'No report',15,C.muted,false,pw)
    label(px,py+81,'No stale or estimated stock values are displayed.',16,C.muted,false,pw)
   end)
  else
   local cards={}; local chosen
   for _,d in ipairs(snapshot.cards) do if filter=='All' or filter==d.category or (filter=='Low supplies' and type(d.supplies)=='number' and d.supplies<=30) then cards[#cards+1]=d end; if d.name==detail then chosen=d end end
   local pages=math.max(1,math.ceil(#cards/6)); page=math.min(page,pages)
   if chosen then
    panel(x,yy,w,290,chosen.name,function(px,py,pw)
     local m=metric(chosen); label(px,py+12,m,20,C.white,false,pw)
     local lines={chosen.location and ('Location: '..chosen.location),chosen.supplies and ('Supplies: '..chosen.supplies..'%'),chosen.safe and ('Safe: '..money(chosen.safe)..' / '..money(chosen.safe_cap)),(chosen.value~=nil or chosen.category=='Cargo') and ((chosen.category=='Cargo' and 'Est. base value: ' or 'Stock value: ')..money(chosen.value)),chosen.stock_mismatch and 'Saved stock differs from live stock'}
     local k=0; for i=1,5 do if lines[i] then k=k+1;label(px,py+12+k*30,lines[i],17,C.muted,false,pw) end end
     button('overview:back',px,py+190,pw,32,'Back to reports',function() detail=nil end)
    end)
   elseif #cards==0 then
    panel(x,yy,w,140,filter=='Low supplies' and 'No low supplies' or 'No matching properties',function(px,py,pw) label(px,py+15,filter=='Low supplies' and 'No confirmed supplies at or below 30%.' or ('Unknown ownership reports: '..snapshot.unknown),17,C.muted,false,pw) end)
   else
     
    local by=yy+327; button('overview:prev',x,by,100,32,'Previous',function() page=math.max(1,page-1) end)
    label(x+w/2,by+16,('Page %d/%d | %d matching / %d owned'):format(page,pages,#cards,#snapshot.cards),16,C.muted,true,w-220)
    button('overview:next',x+w-100,by,100,32,'Next',function() page=math.min(pages,page+1) end)
     
     
    local gauges={}
    local partial,partial_count=0,0
    for i=1,math.min(6,#cards-(page-1)*6) do
     local d=cards[(page-1)*6+i]; local xx=x+(i-1)%2*(cw+14); local cy=yy+math.floor((i-1)/2)*109
     local m,v,color=metric(d)
     local id='overview:card:'..d.name
     local hot=ui.hit(id,xx,cy,cw,98,function() detail=d.name end)
     local selected=ui.active(id,hot)
     if ui.overview_card then ui.overview_card(xx,cy,cw,98,selected and C.accent or C.border) else ui.framed(xx,cy,cw,98,10,C.panel,selected and C.accent or C.border) end
     local tx=xx+16; local tw=cw-108
     label(tx,cy+20,d.name,18,C.white,false,tw,0)
     label(tx,cy+42,m,15,C.muted,false,tw,0)
     if type(d.supplies)=='number' then
      local sc=supply_color(d.supplies)
      label(tx,cy+64,'Supplies: '..d.supplies..'%',14,sc,false,tw,0)
      local bw=math.max(0,math.min(tw-4,196)); local p=math.max(0,math.min(1,d.supplies/100))
      supply_bar(tx,cy+79,bw,5,C.field)
      if p>0 then supply_bar(tx,cy+79,bw*p,5,sc) end
     else
      local secondary=d.category=='Cargo' and ('Est. base: '..money(d.value)) or d.safe and d.stock~=nil and ('Safe: '..money(d.safe)) or d.category
      label(tx,cy+67,secondary,15,C.muted,false,tw)
     end
     gauges[#gauges+1]={x=xx+cw-43,y=cy+49,v=v,color=color}
     if v and v>0 and v<1 then partial=partial+math.min(v,1-v); partial_count=partial_count+1 end
    end
    local segments=ui.ring_segments and ui.ring_segments(#gauges,partial,partial_count) or 12
    for _,g in ipairs(gauges) do ring(g.x,g.y,g.v,g.color,segments) end
   end
  end
  return 405
 end
end
