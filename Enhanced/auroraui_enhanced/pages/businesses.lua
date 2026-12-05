 
local Reports=require('auroraui_enhanced.business_reports')
local Auto=require('auroraui_enhanced.businesses.automation')
local Cargo=require('auroraui_enhanced.businesses.cargo')
local Sales=require('auroraui_enhanced.businesses.sales')
local Coverage=require('auroraui_enhanced.businesses.sale_coverage.init')
local Heat=require('auroraui_enhanced.businesses.heat')
local Safes=require('auroraui_enhanced.businesses.safes')
local Terminal=require('auroraui_enhanced.businesses.terminal')
local mods={}
for name,file in pairs({['Document Forgery']='documents',['Weed Farm']='weed',['Counterfeit Cash']='cash',['Meth Lab']='meth',['Cocaine Lockup']='cocaine',Bunker='bunker',['Acid Lab']='acid',Nightclub='nightclub'}) do
 mods[name]=require('auroraui_enhanced.businesses.'..file)
end
return function(S,ui,prefs)
 local panel,button,label,dropdown,C=ui.panel,ui.button,ui.label,ui.dropdown,ui.C
 local snapshot,err,next_refresh=nil,'Waiting for report',0
 local fast_until=0
 local function report_changed()
  S.business_report_revision=(S.business_report_revision or 0)+1
 end
 local category,selected,tab,hub_index=1,nil,1,1
 local group_errors={}
 local previous_page
 local sale_index=1; local sale_names={"Biker","Bunker","CEO","Hangar","Nightclub","Acid Lab","Vehicle Cargo"};local sale_scripts={"gb_biker_contraband_sell","gb_gunrunning","gb_contraband_sell","gb_smuggler","business_battles_sell","fm_content_acid_lab_sell","gb_vehicle_export"}
 local diagnostic=nil
 local club_baseline,club_compare,club_status=nil,nil,"No baseline captured"
 local coverage_mode=false;local coverage_index=1;local variant_index=1;local sampled=nil;local coverage_rows=Coverage.list();local coverage_names={}
 for i,d in ipairs(coverage_rows) do coverage_names[i]=d.label end
 local thresholds={10,20,30,50}
 local function now() if g_os and type(g_os.time_ms)=='function' then local ok,v=pcall(g_os.time_ms); if ok and type(v)=='number' then return v end end end
 local function refresh()
  local t=now(); next_refresh=t and t+(t<fast_until and 1000 or 5000) or math.huge
  local ok,r,e=pcall(Reports.snapshot); snapshot=ok and r or nil
  err=snapshot and nil or tostring(ok and e or r):gsub('^.-:%d+: ','')
  S.business_report_ok=snapshot~=nil
 end
 local function value(v) return v==nil and '--' or tostring(v) end
 local function money(v)
  if type(v)~='number' then return '--' end
  local str=string.format('%.0f',v); return '$'..str:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,','')
 end
 local function pct(v) return type(v)=='number' and (v..'%') or '--' end
 local function yes(v) if v==nil then return 'Unavailable' end; return v and 'Yes' or 'No' end
 local function supply_refresh()
  local t=now(); if t then fast_until=t+15000;S.business_report_fast_until=fast_until end
  report_changed(); refresh()
 end
 local function run(fn, supplies)
  return function()
   local ok,r=pcall(fn)
   if not ok and S.trace then S.trace.event('BUSINESS ACTION REJECTED',tostring(r)) end
   ui.note(ok and tostring(r or 'Action requested') or tostring(r):gsub('^.-:%d+: ',''),ok and 'info' or 'error')
   if ok and supplies then supply_refresh() else refresh() end
  end
 end
 local function rows(px,py,pw,items)
  for i,item in ipairs(items) do
   local y=py+(i-1)*35
   label(px,y+12,item[1],16,C.muted,false,pw*.52)
   label(px+pw*.52,y+12,item[2],16,item[3] or C.white,false,pw*.48)
   ui.fill(px,y+29,pw,1,C.field)
  end
 end
 local function bar(px,py,pw,name,v,max,supply)
  label(px,py+10,name,16,C.muted,false,pw*.55)
  local valid=type(v)=='number' and type(max)=='number' and max>0 and v>=0
  local col=supply and valid and (v<=15 and {244,112,136} or v<=30 and C.warn or C.green) or C.accent
  label(px+pw*.60,py+10,valid and (supply and pct(v) or value(v)..' / '..value(max)) or '--',17,col,false,pw*.4)
  ui.rounded(px,py+25,pw,8,4,C.field)
  if valid and v>0 then ui.rounded(px,py+25,pw*math.min(v/max,1),8,4,col) end
 end
 return function(x,y,w)
  local t=now()
  if S.page~=previous_page then previous_page=S.page;category=1;selected=nil;tab=1 end
  if S.route and S.route.group=="business" then category=S.route.index==7 and 6 or math.min(5,S.route.index);coverage_mode=S.route.index==6;selected=nil;tab=1;S.route=nil end
  if S.business_open_cargo then S.business_open_cargo=nil;category=3;selected=nil;tab=1 end
  if category<=3 and (next_refresh==0 or t and t>=next_refresh) then refresh() end
  local bw=(w-50)/6
  for i,name in ipairs({'Production','Properties','Cargo','Terminal','Sales','Automation'}) do button('business:group:'..i,x+(i-1)*(bw+10),y,bw,35,name,function() category=i; selected=nil;tab=1;ui.note(name..' reports selected') end,category==i) end
  local top=y+46
  if category==6 then
   local left=(w-12)/2;local rx=x+left+12;local right=w-left-12
   local function group_status(kind)local n,total=Auto.group_state(kind);return n..' / '..total..' enabled' end
   local function explain(errors) group_errors=errors or {};for _,why in ipairs(group_errors) do ui.note(why,'warning',true) end end
   local function group(kind,v)return function() local n,bad,errors=Auto.set_group(kind,v);explain(errors);ui.note(n..' updated | '..bad..' unavailable')end end
   local function batch(fn,supplies)return function()local n,bad,errors=fn();explain(errors);ui.note(n..' accepted | '..bad..' unavailable / full');if supplies and n>0 then local t=now();if t then fast_until=t+15000;S.business_report_fast_until=fast_until end;report_changed() end;next_refresh=0 end end
   local function dropdown_interval(id,px,py,pw,title,items,values,get,set)
    label(px,py+9,title,15,C.muted,false,pw);dropdown(id,px,py+20,pw,items,function()for i,v in ipairs(values)do if v==get()then return i end end;return 1 end,function(i)set(values[i])end)
   end
   panel(x,top,left,400,'Automation groups',function(px,py,pw)
    label(px,py+10,'Auto resupply: '..group_status('supply'),15,C.muted,false,pw)
    local half=(pw-8)/2;button('business:all:supply:on',px,py+22,half,32,'Enable all',group('supply',true));button('business:all:supply:off',px+half+8,py+22,half,32,'Disable all',group('supply',false))
    label(px,py+72,'Fast production: '..group_status('production'),15,C.muted,false,pw)
    button('business:all:prod:on',px,py+84,half,32,'Enable all',group('production',true));button('business:all:prod:off',px+half+8,py+84,half,32,'Disable all',group('production',false))
    label(px,py+134,'Warehouse auto restock: '..Cargo.group_count()..' / 5',15,C.muted,false,pw)
    button('business:all:cargo:on',px,py+146,half,32,'Enable all',batch(function()return Cargo.set_group(true)end));button('business:all:cargo:off',px+half+8,py+146,half,32,'Disable all',batch(function()return Cargo.set_group(false)end))
    button('business:all:resupply',px,py+192,pw,32,'Resupply all businesses',batch(Auto.resupply_all,true));button('business:all:fill',px,py+232,pw,32,'Fill all owned warehouses',batch(Cargo.enqueue_all))
    button('business:all:stop',px,py+272,pw,32,'Stop all business automation',run(function()Auto.stop_all();return 'Business automation stopped' end))
    for i=1,math.min(2,#group_errors) do label(px,py+309+(i-1)*17,group_errors[i],13,C.warn,false,pw) end
   end)
   panel(rx,top,right,400,'Automation preferences',function(px,py,pw)
    dropdown_interval('business:interval:production',px,py,pw,'Production interval',{'5s','10s','15s','30s'},{5000,10000,15000,30000},function()return Auto.interval('production')end,function(v)Auto.set_interval('production',v)end)
    dropdown_interval('business:interval:supply',px,py+65,pw,'Resupply interval',{'60s','120s','300s'},{60000,120000,300000},function()return Auto.interval('supply')end,function(v)Auto.set_interval('supply',v)end)
    dropdown_interval('business:interval:cargo',px,py+130,pw,'Cargo interval',{'5 min','10 min','15 min'},{300000,600000,900000},Cargo.interval,Cargo.set_interval)
    if prefs then ui.toggle('business:notify_full',px,py+195,pw,'Notify when stock full',function()return prefs.notice end,function(v)prefs.notice=v;prefs.full={}end)
     local half=(pw-8)/2;button('business:prefs:save',px,py+244,half,32,'Save settings',run(prefs.save));button('business:prefs:load',px+half+8,py+244,half,32,'Load settings',run(prefs.load));label(px,py+302,prefs.last,14,C.muted,false,pw)
    end
   end)
   return 446
  end
  if category==5 then
   panel(x,top,w,108,'Sale mission selection',function(px,py,pw)
    local list=coverage_mode and coverage_names or sale_names
    dropdown('business:sale:select',px,py,pw-150,list,function() return coverage_mode and coverage_index or sale_index end,function(i) if coverage_mode then coverage_index=i;variant_index=1;sampled=nil else sale_index=i end;diagnostic=nil end)
    button('business:sale:coverage',px+pw-140,py,140,36,coverage_mode and 'Sale tools' or 'Coverage',function() coverage_mode=not coverage_mode;diagnostic=nil;sampled=nil end,coverage_mode)
   end)
   if coverage_mode then
    local d=coverage_rows[coverage_index];local r=Coverage.inspect(d.id)
    if r.count~=1 then sampled=nil end
    local catalog=Coverage.catalog(d.id);local names={}
    for i,v in ipairs(catalog) do names[i]=(v.id~=nil and (v.id..' | ') or '')..v.name end
    local left=(w-12)*.5
    panel(x,top+119,left,350,'Live mission diagnostics',function(px,py,pw)
     rows(px,py,pw,{{'Controller',d.label},{'Type',d.kind},{'State',r.state,r.count==1 and C.green or C.muted},{'Instances',value(r.count)}})
     button('business:coverage:probe',px,py+147,pw,34,'Sample active variant',function()
      sampled=Coverage.sample_state(d.id);ui.note(sampled.field_error or sampled.variant_state)
     end,true)
     local sr=sampled or r
     label(px,py+194,sr.variant_state,15,C.muted,false,pw)
     if sr.variant_name then label(px,py+214,sr.variant_name,15,C.white,false,pw) end
     if sr.variant_id~=nil then label(px,py+235,'Configuration ID: '..sr.variant_id,15,C.white,false,pw) end
     if sr.raw_subtype~=nil then label(px,py+235,'Raw subtype: '..sr.raw_subtype,15,C.white,false,pw) end
     button('business:coverage:scan',px,py+252,pw,32,'Scan all controllers',function()
      local a,u=Coverage.scan();local lines={#a..' active; '..#u..' unknown'}
      for _,v in ipairs(a) do lines[#lines+1]=v.descriptor.label..': '..v.count end
      diagnostic=table.concat(lines,'; ');ui.note(lines[1])
     end)
    end)
    panel(x+left+12,top+119,w-left-12,350,'Experimental completion',function(px,py,pw)
     local available=Sales.experimental_available(d.id)
     label(px,py+9,d.script,14,C.muted,false,pw)
     if #names>0 then
      dropdown('business:coverage:variant:'..d.id,px,py+22,pw,names,function() return variant_index end,function(i) variant_index=i end)
     else label(px,py+35,'No named configuration catalogue',14,C.muted,false,pw) end
     button('business:coverage:experimental:'..d.id,px,py+66,pw,34,available and (d.id=='vehicle_export' and 'Deliver current export car' or 'Experimental finish selected mission') or 'Completion unavailable',run(function()
      assert(available,Sales.experimental_status(d.id));assert(r.count==1,'Start a single matching sale first')
      local message=Sales.experimental(d.id);sampled=nil;return message
     end),available and r.count==1)
     local sr=sampled or r;local fields=sr.fields or {};local half=pw*.5
     if #fields>0 then
      for i,f in ipairs(fields) do
       local col=(i-1)%2;local yy=py+120+math.floor((i-1)/2)*23
       label(px+col*half,yy,f[1]..': '..value(f[2]),14,C.white,false,half-6)
      end
     else label(px,py+124,sr.field_error and 'Sample unstable; try again' or 'Sample active variant for live fields',14,C.muted,false,pw) end
     local yy=py+221;local line=''
     for word in Sales.experimental_status(d.id):gmatch('%S+') do
      if #line+#word>43 then label(px,yy,line,14,C.warn,false,pw);yy=yy+18;line=word else line=line=='' and word or line..' '..word end
     end
     if line~='' then label(px,yy,line,14,C.warn,false,pw) end
     label(px,py+275,'Configuration selection is reference only.',13,C.muted,false,pw)
    end);return 516
   end
   local left=(w-12)*.5;local n=sale_names[sale_index]
   panel(x,top+119,left,350,'Sale tools',function(px,py,pw)
    local ok,status=pcall(Sales.summary);label(px,py+12,ok and status or 'Mission query unavailable',16,C.muted,false,pw)
    if sale_index<=5 then
     ui.toggle('business:sale:easy',px,py+34,pw,sale_index==4 and 'Prefer Seabreeze (solo)' or 'Easy sell missions',function() return Sales.enabled(n) end,function(v) local good,e=pcall(Sales.set,n,v);ui.note(good and Sales.status(n) or tostring(e)) end)
     label(px,py+80,Sales.status(n),15,C.muted,false,pw)
     button('business:sale:restore',px,py+96,pw,34,'Restore sale weights',run(function() Sales.set(n,false);return Sales.status(n) end))
    end
    button('business:sale:finish',px,py+145,pw,36,(ok and status:find('gb_vehicle_export',1,true)) and 'Deliver current export car (auto)' or 'Finish active sale (auto)',run(Sales.finish_auto),true)
    if sale_index==4 then
     button('business:sale:seabreeze',px,py+190,pw,36,'Finish Seabreeze (all drops)',run(Sales.finish_seabreeze),true)
     label(px,py+245,'Air/land auto-detected; land experimental.',14,C.warn,false,pw)
     label(px,py+268,'Mission history may exclude Seabreeze.',14,C.muted,false,pw)
    elseif sale_index==3 then
     label(px,py+209,'Warehouse sale auto-detected; experimental.',14,C.warn,false,pw)
     label(px,py+232,'Original cargo amount is preserved.',14,C.muted,false,pw)
    elseif sale_index==7 then
     label(px,py+209,'Drive your assigned export car first.',14,C.warn,false,pw)
     label(px,py+232,'Buyer assist; normal game payout required.',14,C.muted,false,pw)
    else label(px,py+209,'Auto selects mapped sale; Vehicle Cargo uses buyer assist.',14,C.muted,false,pw) end
   end)
   panel(x+left+12,top+119,w-left-12,350,'Source & diagnostics',function(px,py,pw)
    if sale_index==3 then button('business:sale:source',px,py,pw,36,'Finish Special Cargo source',run(Sales.finish_source),true)
    elseif sale_index==6 then
     local function inspect(source) local ok,v=pcall(Sales.acid_inspect,source);diagnostic=tostring(v);ui.note(ok and 'Diagnostics refreshed' or diagnostic) end
     button('business:sale:acid_source',px,py,pw,36,'Read source diagnostics',function() inspect(true) end,true)
     button('business:sale:acid_sale',px,py+44,pw,36,'Read sale diagnostics',function() inspect(false) end)
     local dy=py+98
     if diagnostic then for part in diagnostic:gmatch('[^;]+') do if dy<=py+275 then label(px,dy,part,14,C.white,false,pw);dy=dy+16 end end end
    else label(px,py+12,'No separate source helper in the reference.',15,C.muted,false,pw) end
    if sale_index==4 then label(px,py+60,'Land sale completion is not verified.',15,C.warn,false,pw) end
   end);return 516
  end
  if category==4 then
   panel(x,top,w,290,'Master Control Terminal',function(px,py,pw)
    label(px,py+12,Terminal.status(),19,C.white,false,pw)
    button('business:terminal:open',px,py+42,pw,36,'Open Master Control Terminal',run(Terminal.open),true)
    button('business:terminal:cancel',px,py+86,pw,36,'Cancel request / stop tracking',function() Terminal.cancel();ui.note(Terminal.status()) end)
    label(px,py+146,'Hide AuroraUI with F7 to interact with the game terminal.',16,C.muted,false,pw)
    label(px,py+174,'Requires a stable Freemode session with no other app or sale active.',15,C.muted,false,pw)
   end);return 516
  end
  if not snapshot then panel(x,top,w,165,'Reports unavailable',function(px,py,pw)
   label(px,py+12,err or 'No report',17,C.warn,false,pw)
   button('business:retry',px,py+43,pw,34,'Refresh reports',refresh,true)
  end); return 516 end
  local cards,names={},{}
  local cat=({'Business','Property','Cargo'})[category]
  for _,d in ipairs(snapshot.cards) do if d.category==cat then cards[#cards+1]=d; names[#names+1]=d.name end end
  if #cards==0 then panel(x,top,w,165,'No confirmed owned properties',function(px,py,pw) label(px,py+12,'Unknown ownership reports: '..snapshot.unknown,16,C.muted,false,pw);button('business:emptyrefresh',px,py+43,pw,34,'Refresh reports',refresh,true) end);return 516 end
  local idx=1; for i,d in ipairs(cards) do if d.name==selected then idx=i end end
  selected=cards[idx].name; local d=cards[idx]; local m=mods[d.name]
  local left=(w-12)*.42; local right=w-12-left; local rx=x+left+12
  panel(x,top,w,108,'Select business or property',function(px,py,pw)
   dropdown('business:select',px,py,pw-154,names,function() return idx end,function(i) selected=names[i];tab=1;ui.note(selected..' selected') end)
   button('business:refresh',px+pw-144,py,144,36,'Refresh reports',refresh,true)
  end)
  local yy=top+119
  local has_heat=Heat.supported(d.name)
  local detail_h=has_heat and 440 or 350
  panel(x,yy,left,detail_h,'Live status',function(px,py,pw)
   label(px,py+10,d.name,19,C.white,false,pw)
   local at=py+32
   if d.stock~=nil or d.cap~=nil then bar(px,at,pw,'Stock',d.stock,d.cap);at=at+48 end
   if d.supplies~=nil then bar(px,at,pw,'Supplies',d.supplies,100,true);at=at+48 end
   if d.safe~=nil then bar(px,at,pw,'Safe balance',d.safe,d.safe_cap);at=at+48 end
   local fields={}
   if d.location then label(px,at+10,'Location',15,C.muted,false,pw);label(px,at+30,d.location,15,C.white,false,pw);at=at+52 end
   if d.stock~=nil then fields[#fields+1]={d.category=='Cargo' and 'Est. base value' or 'Base value',money(d.value)} end
   if d.setup~=nil then fields[#fields+1]={'Set up',yes(d.setup)} end
   if d.heat~=nil then fields[#fields+1]={'Heat',pct(d.heat)} end
   if d.income~=nil then fields[#fields+1]={'Income',pct(d.income)} end
   if #fields==0 then fields[1]={'Ownership','Confirmed'} end
   local room=math.max(0,math.floor((py+(has_heat and 310 or 280)-at)/35)); while #fields>room do table.remove(fields) end
   rows(px,at,pw,fields)
   if has_heat then button('business:clear_heat',px,py+332,pw,34,'Remove property heat',run(function() return Heat.clear(d.name) end,true),true) end
  end)
  panel(rx,yy,right,d.name=='Nightclub' and (tab==1 and 440 or 390) or detail_h,d.name=='Nightclub' and 'Nightclub management' or 'Management & details',function(px,py,pw)
   if d.name=='Nightclub' then
    local fourth=(pw-24)/4
    button('business:clubinfo',px,py,fourth,32,'Management',function() tab=1 end,tab==1)
    button('business:clubgoods',px+fourth+8,py,fourth,32,'Warehouse',function() tab=2 end,tab==2)
    button('business:clubauto',px+2*(fourth+8),py,fourth,32,'Production',function() tab=3 end,tab==3)
    button('business:clubdiag',px+3*(fourth+8),py,fourth,32,'Diagnostics',function() tab=4 end,tab==4)
    if tab==2 then
     for i,h in ipairs(d.hubs or {}) do
      local by=py+40+(i-1)*32
      label(px,by+10,h.name,16,C.white,false,pw*.38)
      label(px+pw*.40,by+10,value(h.stock)..' / '..value(h.cap),15,C.muted,false,pw*.32)
      label(px+pw*.75,by+10,'Live '..value(h.live),14,h.live~=nil and h.live~=h.stock and C.warn or C.muted,false,pw*.25)
     end
     if #(d.hubs or {})==0 then label(px,py+60,'Warehouse data unavailable',16,C.warn,false,pw) end
    elseif tab==3 then
     local names={'Cargo','Weapons','Cocaine','Meth','Weed','Documents','Cash'}
     dropdown('business:club:goods',px,py+42,pw,names,function() return hub_index end,function(i) hub_index=i end)
     button('business:club:produce',px,py+86,pw,34,'Accelerate selected category',run(function() return m.produce(hub_index) end),true)
     button('business:club:next',px,py+126,pw,34,'Accelerate next eligible category',run(function() return m.produce() end))
     ui.toggle('business:club:autoprod',px,py+170,pw,'Fast warehouse production',m.enabled,function(v) local ok,e=pcall(m.set,v);ui.note(ok and m.status() or tostring(e)) end)
     label(px,py+225,m.status(),15,C.muted,false,pw)
    elseif tab==4 then
     local bw=(pw-8)/2
     button('business:club:baseline',px,py+42,bw,32,'Capture baseline',run(function()
      local n=Reports.nightclub_snapshot(); assert(n.owned==true and type(n.hubs)=='table' and #n.hubs==7,'Nightclub stock unavailable'); club_baseline=n; club_compare=nil;club_status='Baseline captured';return club_status end))
     button('business:club:compare',px+bw+8,py+42,bw,32,'Compare stock',run(function()
      assert(club_baseline,'Capture baseline first'); local n=Reports.nightclub_snapshot()
      assert(n.slot==club_baseline.slot and n.property==club_baseline.property and n.player==club_baseline.player,'Nightclub context changed; capture again')
      local out={};for i,h in ipairs(n.hubs or {}) do local b=club_baseline.hubs[i];out[i]={h.name,type(h.stock)=='number' and b and type(b.stock)=='number' and h.stock-b.stock or nil,h.stock,h.live} end
      club_compare=out;club_status='Stock compared';return club_status end))
     local items=club_compare or (club_baseline and club_baseline.hubs)
     if items then for i,h in ipairs(items) do
      local yy=py+88+(i-1)*25;local n=club_compare and h[1] or h.name;local v=club_compare and h[2] or h.stock;local stock=club_compare and h[3] or h.stock;local live=club_compare and h[4] or h.live
      label(px,yy,n,15,C.white,false,pw*.38)
      label(px+pw*.40,yy,club_compare and (type(v)=='number' and string.format('%+d',v) or '--') or value(v),15,C.muted,false,pw*.23)
      label(px+pw*.67,yy,'Live '..value(live),14,stock~=nil and live~=nil and stock~=live and C.warn or C.muted,false,pw*.33)
     end else label(px,py+101,'Capture or compare the seven warehouse categories.',15,C.muted,false,pw) end
     label(px,py+273,club_status,14,C.dim,false,pw)
    else
     rows(px,py+42,pw,{{'Popularity',d.popularity and pct(d.popularity/10) or '--'},{'Safe balance',money(d.safe)},{'Base warehouse value',money(d.value)},{'Stock sync',d.stock_mismatch and 'Mismatch' or (d.live~=nil and d.stock~=nil and 'Equal' or 'Unavailable')}})
     button('business:popularity',px,py+185,pw,32,'Set max popularity',run(m.popularity),true)
     button('business:clubsafe',px,py+223,(pw-8)/2,32,Safes.nightclub_filling() and 'Cancel fill' or 'Fill safe',run(function() if Safes.nightclub_filling() then return Safes.cancel_nightclub_fill() end;return Safes.fill(d.name) end))
     button('business:clubclaim',px+(pw+8)/2,py+223,(pw-8)/2,32,'Collect safe',run(Safes.claim_nightclub))
     button('business:clubrepair',px,py+263,pw,32,'Repair empty safe ($1 cycle)',run(Safes.repair_nightclub))
     ui.toggle('business:clubafk',px,py+301,pw,'AFK safe loop',Safes.nightclub_afk_enabled,function(v) run(function() return Safes.set_nightclub_afk(v) end)() end)
     label(px,py+353,Safes.claim_status(),14,C.muted,false,pw)
    end
   elseif m then
    local half=(pw-8)/2
    button('business:manual',px,py,half,32,'Manual',function() tab=1 end,tab==1)
    button('business:auto',px+half+8,py,half,32,'Automation',function() tab=2 end,tab==2)
    if tab==1 then
     rows(px,py+40,pw,{{'Factory slot',value(d.slot)},{'Equipment installed',yes(d.equipment)},{d.name=='Acid Lab' and 'Fooligan jobs' or 'Staff installed',d.name=='Acid Lab' and (value(d.jobs)..' / '..value(d.required)) or yes(d.staff)}})
     button('business:supply',px,py+151,pw,34,'Request supplies',run(m.supply,true),true)
     button('business:produce',px,py+191,pw,34,'Accelerate production (+1 bar)',run(function() return Auto.produce_bar(d.name) end,true))
     label(px,py+253,Auto.bar_status(d.name),14,C.muted,false,pw)
    else
     local function setjob(kind,v)
      local ok,e=pcall(Auto.set,d.name,kind,v)
      ui.note(ok and (v and 'Automation enabled' or 'Automation stopped') or tostring(e):gsub('^.-:%d+: ',''))
     end
     ui.toggle('business:auto:supply',px,py+40,pw,'Auto resupply ('..math.floor(Auto.interval('supply')/1000)..'s)',function() return Auto.enabled(d.name,'supply') end,function(v) setjob('supply',v) end)
     label(px,py+86,Auto.status(d.name,'supply'),14,C.muted,false,pw)
     ui.toggle('business:auto:production',px,py+100,pw,'Fast production ('..math.floor(Auto.interval('production')/1000)..'s)',function() return Auto.enabled(d.name,'production') end,function(v) setjob('production',v) end)
     label(px,py+146,Auto.status(d.name,'production'),14,C.muted,false,pw)
     label(px,py+169,'Resupply threshold',15,C.muted,false,pw)
     dropdown('business:auto:threshold',px,py+182,pw,{'10%','20%','30%','50%'},function() for i,v in ipairs(thresholds) do if v==Auto.threshold(d.name) then return i end end return 2 end,function(i) Auto.set_threshold(d.name,thresholds[i]) end)
     button('business:auto:stop',px,py+228,pw,34,'Stop all factory jobs ('..Auto.count()..')',run(function() Auto.stop_all();return 'Factory automation stopped' end))
    end
   else
    local info={{'Property ID',value(d.property)}}
    if d.category=='Cargo' then
     if d.stock~=nil and d.cap~=nil then info[#info+1]={'Cargo space remaining',value(math.max(0,d.cap-d.stock))} end
     if d.stock~=nil and d.cap~=nil then info[#info+1]={'Warehouse status',d.stock>=d.cap and 'Full' or 'Space available'} end
    else
     info[#info+1]={'Safe balance',money(d.safe)};info[#info+1]={'Safe capacity',money(d.safe_cap)}
    end
    if d.paytime~=nil then info[#info+1]={'Payout timer (raw)',value(d.paytime)} end
    if d.duffle~=nil then info[#info+1]={'Work earnings',money(d.duffle)};info[#info+1]={'Clean earnings',money(d.clean)} end
    if d.contract~=nil then info[#info+1]={'Contract ID',value(d.contract)} end
    if Safes.supported(d.name) then while #info>4 do table.remove(info) end end
    rows(px,py,pw,info)
    local at=py+#info*35+8
    if d.category=='Cargo' and (d.slot or d.hangar) then
     local slot=d.hangar and 5 or d.slot-1
     local has_types=type(Cargo.choices)=='function' and type(Cargo.get_type)=='function' and type(Cargo.set_type)=='function'
     local ok,choices=false,nil
     if has_types then ok,choices=pcall(Cargo.choices,slot) end
     if ok and type(choices)=='table' and #choices>0 then
      dropdown('business:cargo:type',px,at,pw,choices,function() return Cargo.get_type(slot) end,function(i) Cargo.set_type(slot,i) end)
     else
      label(px,at+12,'Cargo type selector unavailable; check module version.',14,C.warn,false,pw)
     end
     local half=(pw-8)/2
     if d.stock and d.cap and d.stock<d.cap then button('business:cargo:fill',px,at+42,half,34,slot==5 and 'Request cargo' or 'Request restock',run(function() return Cargo.enqueue(slot) end),true)
     else label(px,at+59,'Storage full',16,C.green,false,half) end
     button('business:cargo:cancel',px+half+8,at+42,half,34,'Cancel request',function() Cargo.cancel(slot);ui.note(Cargo.status(slot)) end)
     if type(Cargo.enabled)=='function' and type(Cargo.set_auto)=='function' then
      ui.toggle('business:cargo:auto',px,at+82,pw,'Auto restock (5 min)',function() return Cargo.enabled(slot) end,function(v) local ok,e=pcall(Cargo.set_auto,slot,v);ui.note(ok and (v and 'Auto restock enabled' or 'Auto restock stopped') or tostring(e)) end)
     else
      label(px,at+100,'Auto restock unavailable; check module version.',14,C.warn,false,pw)
     end
     label(px,at+127,Cargo.status(slot),15,C.muted,false,pw)
    elseif Safes.supported(d.name) then
     if d.name=='Arcade' then
      button('business:safe:fill',px,at,pw,34,Safes.arcade_filling() and 'Cancel full safe request' or 'Fill Arcade safe (income cycles)',run(function() if Safes.arcade_filling() then return Safes.cancel_arcade_fill() end;return Safes.fill_arcade() end),true)
     elseif d.name=='Bail Office' then
      button('business:safe:fill',px,at,pw,34,Safes.bail_filling() and 'Cancel full safe request' or 'Fill Bail safe (income cycles)',run(function() if Safes.bail_filling() then return Safes.cancel_bail_fill() end;return Safes.fill_bail() end),true)
     elseif Safes.income_safe(d.name) then
      button('business:safe:fill',px,at,pw,34,Safes.income_filling(d.name) and 'Cancel full safe request' or 'Fill property safe (income cycles)',run(function() if Safes.income_filling(d.name) then return Safes.cancel_income_fill(d.name) end;return Safes.fill(d.name) end),true)
     else button('business:safe:fill',px,at,pw,34,d.name=='MC Clubhouse' and 'Fill Clubhouse bar earnings' or 'Fill property safe',run(function() return Safes.fill(d.name) end),true) end
     ui.toggle('business:safe:auto',px,at+40,pw,'Auto keep safe full',function() return Safes.enabled(d.name) end,function(v) local ok,e=pcall(Safes.set,d.name,v);ui.note(ok and Safes.status(d.name) or tostring(e)) end)
     if at+95<=py+282 then label(px,at+95,Safes.status(d.name),14,C.muted,false,pw) end
    else label(px,py+259,'Read-only report; additional actions pending.',15,C.muted,false,pw) end
   end
  end)
  return d.name=='Nightclub' and (tab==1 and 606 or 556) or (has_heat and 606 or 516)
 end
end
