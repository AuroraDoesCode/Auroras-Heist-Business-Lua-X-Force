 
local TextFit=require('auroraui_enhanced.ui_text_fit')
local Online=require('auroraui_enhanced.online.runtime')
return function(S,ui,helpers)
 local C,panel,button,label,dropdown=ui.C,ui.panel,ui.button,ui.label,ui.dropdown
 local rt=Online.new(ui.note)
 local tab=1; local tabs={'Session','Mission tools','Timers','Stat reader'}
 local stat,group,timer=1,1,1; local stat_filter=''; local timer_page=1; local confirmed=nil
 local script_names={'fmmc_launcher','fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3','gb_casino_heist_planning','heist_island_planning','gb_gang_ops_planning','kortz_planning','blackjack','three_card_poker'}
 local scripts=nil; local mission_page=1
 local timer_groups={'All'}; local seen={}; for _,v in ipairs(Online.timers) do if not seen[v.group] then seen[v.group]=true; timer_groups[#timer_groups+1]=v.group end end
 local function fmt(v) return v==nil and 'Unavailable' or type(v)=='boolean' and (v and 'Yes' or 'No') or tostring(v) end
 local function field(px,py,pw,key,value) label(px,py,key,15,C.muted,false,pw*.54); label(px+pw*.55,py,fmt(value),17,C.white,false,pw*.45) end
 local function wrapped(px,py,pw,value,size,color,maxlines) for i,line in ipairs(TextFit.wrap(value,size,pw,0)) do if i>maxlines then break end; label(px,py+(i-1)*21,line,size,color,false,pw) end end
 local function actions_status(px,py,pw) label(px,py,'Latest result',15,C.muted,false,pw); wrapped(px,py+28,pw,rt.status,16,C.white,5) end
 local function choose_tab(k) tab=k; confirmed=nil; S.popup=nil; S.scroll=0 end
 local function goto_heist()
  S.heist_confirm=nil; S.scroll=0; ui.change_page(6)
 end
 local function stop_all()
  local errors={}
  local function stop(name,fn) if type(fn)=='function' then local ok,e=pcall(fn); if not ok then errors[#errors+1]=name..': '..tostring(e) end end end
  stop('Business automation',require('auroraui_enhanced.businesses.automation').stop_all)
  for id,h in pairs(helpers) do stop(id,h.shutdown) end
  stop('Online tunables',rt.shutdown)
  if #errors>0 then ui.note('Restore incomplete: '..errors[1],'error') else ui.note('Automation stopped; temporary values restored','success') end
 end
 local page_epoch; local last_refresh=nil
 local function refresh_clock()
  if g_os and type(g_os.time_ms)=='function' then local ok,v=pcall(g_os.time_ms); if ok and type(v)=='number' then return v/1000 end end
  return os.time()
 end
 local function render(x,y,w)
  if S.route and S.route.group=="online" then choose_tab(S.route.index);S.route=nil end
  if page_epoch~=S.page_epoch then page_epoch=S.page_epoch; confirmed=nil end
  local tw=(w-24)/4
  for i,name in ipairs(tabs) do local k=i; button('online:tab:'..i,x+(i-1)*(tw+8),y,tw,36,name,function() choose_tab(k) end,tab==i) end
  local top=y+48; local left=(w-12)*.5; local rx=x+left+12; local right=w-left-12
  if tab==1 then
   local now=refresh_clock()
   if not last_refresh or now<last_refresh or now-last_refresh>=2 then
    rt.refresh(); last_refresh=now
   end
   panel(x,top,left,478,'Session status',function(px,py,pw)
    field(px,py+16,pw,'Online session',rt.session.online); field(px,py+52,pw,'In transition',rt.session.transition); field(px,py+88,pw,'Activity session',rt.session.activity); field(px,py+124,pw,'Character slot',rt.session.slot); field(px,py+160,pw,'Connected players',rt.session.players)
    button('online:refresh',px,py+193,pw,36,'Refresh session',function() rt.refresh(); last_refresh=refresh_clock(); ui.note('Session snapshot refreshed') end,true)
    ui.toggle('online:player_magnet',px,py+239,pw,'Lobby Magnet',function() return rt.magnet.enabled end,rt.magnet.set)
    wrapped(px,py+283,pw,rt.magnet.status,15,rt.magnet.enabled and C.white or C.muted,3)
    local d=rt.magnet.diagnostics or {};label(px,py+350,'Host: '..fmt(d.host)..' | Visible: '..fmt(d.visible),14,C.dim,false,pw)
    label(px,py+373,'Free public slots: '..fmt(d.group0)..' | Group 4: '..fmt(d.group4),14,C.dim,false,pw)
    label(px,py+396,'Visibility only; does not guarantee joins.',14,C.dim,false,pw)
   end)
   panel(rx,top,right,478,'Quick actions & restoration',function(px,py,pw)
    button('online:heist',px,py,pw,34,'Open heist manager',goto_heist)
    button('online:business',px,py+42,pw,34,'Open business manager',function() ui.change_page(4) end)
    button('online:casino',px,py+84,pw,34,'Open casino',function() ui.change_page(7) end)
    button('online:restore',px,py+126,pw,34,'Restore online tunables ('..rt.count()..')',rt.restore_action)
    button('online:stopall',px,py+168,pw,34,confirmed=='stop' and 'Confirm stop and restore all' or 'Stop and restore automation',function() if confirmed~='stop' then confirmed='stop';ui.note('Press again to confirm','warning');return end;confirmed=nil;stop_all() end,confirmed=='stop')
    actions_status(px,py+245,pw)
   end)
  elseif tab==2 then
   panel(x,top,left,400,'Mission utilities',function(px,py,pw)
    label(px,py+12,'Mission actions remain with their heist helpers.',16,C.white,false,pw)
    label(px,py+43,'Select the matching mission before applying.',15,C.muted,false,pw)
    button('online:missionroute',px,py+80,pw,36,'Open selected heist mission tools',function()
      local g=S.heist_groups and S.heist_groups[S.heist_group or 1]; if g and S.heist_tabs then S.heist_tabs[g.ids[g.index]]='tools' end; goto_heist()
    end,true)
    button('online:planningroute',px,py+126,pw,36,'Open selected heist planning',function()
      local g=S.heist_groups and S.heist_groups[S.heist_group or 1]; if g and S.heist_tabs then S.heist_tabs[g.ids[g.index]]='planning' end; goto_heist()
    end)
    label(px,py+192,'Minigame / solo launch: use mission-specific controls.',15,C.dim,false,pw)
    label(px,py+223,'No duplicate generic mission writer is registered.',15,C.dim,false,pw)
   end)
   panel(rx,top,right,400,'Active script diagnostics',function(px,py,pw)
    button('online:scriptrefresh',px,py,pw,36,'Inspect scripts',function() scripts=rt.inspect_scripts(script_names); mission_page=1 end,true)
    if not scripts then label(px,py+64,'No inspection yet',16,C.muted,false,pw); return end
    local first=(mission_page-1)*7+1
    for i=first,math.min(first+6,#scripts) do local v=scripts[i]; label(px,py+56+(i-first)*32,v.name,15,C.muted,false,pw*.77); label(px+pw*.79,py+56+(i-first)*32,fmt(v.threads),16,type(v.threads)=='number' and v.threads>0 and C.green or C.white,false,pw*.21) end
    button('online:scriptprev',px,py+292,76,30,'Previous',function() mission_page=math.max(1,mission_page-1) end)
    button('online:scriptnext',px+pw-76,py+292,76,30,'Next',function() mission_page=math.min(math.ceil(#scripts/7),mission_page+1) end)
    label(px+pw/2,py+307,mission_page..' / '..math.ceil(#scripts/7),15,C.muted,true,pw-160)
   end)
  elseif tab==3 then
   local ids,names={},{}
   for i,v in ipairs(Online.timers) do if group==1 or v.group==timer_groups[group] then ids[#ids+1]=i; names[#names+1]=v.name end end
   timer=math.min(math.max(1,timer),#ids); local idx=ids[timer]; local def=Online.timers[idx]
   panel(x,top,left,400,'Named timer controls',function(px,py,pw)
    label(px,py+10,'Category',15,C.muted,false,pw)
    dropdown('online:timergroup',px,py+22,pw,timer_groups,function() return group end,function(v) group=v;timer=1;rt.timer_values=nil;confirmed=nil;timer_page=1 end)
    label(px,py+78,'Select timer',15,C.muted,false,pw)
    dropdown('online:timer',px,py+90,pw,names,function() return timer end,function(v) timer=v;rt.timer_values=nil;confirmed=nil;timer_page=1 end)
    button('online:timerread',px,py+140,pw,34,'Read selected values',function() confirmed=nil;timer_page=1;rt.inspect_timer(idx) end)
    button('online:timerapply',px,py+182,pw,34,confirmed==idx and 'Confirm apply' or 'Apply selected timer',function() if confirmed~=idx then confirmed=idx;ui.note('Press again to apply selected timer','warning');return end;confirmed=nil;timer_page=1;rt.apply_timer(idx) end,confirmed==idx)
    button('online:timerrestore',px,py+224,pw,34,'Restore saved tunables ('..rt.count()..')',function() confirmed=nil;rt.restore_action();rt.timer_values=nil end)
    label(px,py+284,'Stat changes persist; tunable snapshots are restorable.',14,C.warn,false,pw)
   end)
   panel(rx,top,right,400,'Timer details',function(px,py,pw)
    label(px,py+12,def.group,19,C.white,false,pw)
    label(px,py+43,#def.defs..' field(s) | '..(def.ownership and 'Ownership required' or 'Legacy named reference'),15,C.muted,false,pw)
    local rows=rt.timer_values or {}; local first=(timer_page-1)*5+1
    if #rows==0 then label(px,py+85,'Read selected values for a snapshot.',16,C.muted,false,pw) end
    for i=first,math.min(first+4,#rows) do local r=rows[i]; local yy=py+82+(i-first)*42; label(px,yy,r.name,14,C.white,false,pw); label(px,yy+19,fmt(r.value)..' -> '..fmt(r.target)..' ('..r.kind..')',14,C.muted,false,pw) end
    if #rows>5 then button('online:timerprev',px,py+292,75,30,'Previous',function() timer_page=math.max(1,timer_page-1) end);button('online:timernext',px+pw-75,py+292,75,30,'Next',function() timer_page=math.min(math.ceil(#rows/5),timer_page+1) end);label(px+pw/2,py+307,timer_page..' / '..math.ceil(#rows/5),15,C.muted,true,pw-160) end
   end)
  else
   local ids,names={},{}; local q=stat_filter:lower(); for i,v in ipairs(Online.stats) do if q=='' or v.name:lower():find(q,1,true) then ids[#ids+1]=i;names[#names+1]=v.name end end
   if #names==0 then names[1]='No matching stats' end;stat=math.min(math.max(1,stat),#names)
   panel(x,top,left,400,'Online stat reader',function(px,py,pw)
    label(px,py+12,#ids..' matching self-account stat(s)',16,C.muted,false,pw)
    button('online:statsearch',px,py+37,pw,36,stat_filter=='' and 'Search stats' or 'Search: '..stat_filter,function() ui.search(stat_filter,function(v) stat_filter=v;stat=1;rt.stat_value=nil end) end)
    dropdown('online:stat',px,py+89,pw,names,function() return stat end,function(v) stat=v;rt.stat_value=nil end)
    button('online:statread',px,py+143,pw,38,'Read selected stat',function() if ids[stat] then rt.read_stat(ids[stat]) else ui.note('No matching stats','warning') end end,true)
    button('online:statclear',px,py+191,pw,34,'Clear search',function() stat_filter='';stat=1;rt.stat_value=nil end)
    label(px,py+253,'Read-only | automatic character selection.',15,C.dim,false,pw)
   end)
   panel(rx,top,right,400,'Stat result',function(px,py,pw)
    local v=rt.stat_value
    label(px,py+14,v and v.name or 'No stat read',17,C.muted,false,pw)
    label(px,py+61,v and fmt(v.value) or '--',30,C.white,false,pw)
    label(px,py+102,v and ('Type: '..v.kind) or 'Select a statistic and read it.',15,C.muted,false,pw)
    actions_status(px,py+170,pw)
    label(px,py+315,'Raw values; time and units are not assumed.',15,C.dim,false,pw)
   end)
  end
  return tab==1 and 526 or 448
 end
 return render,rt
end
