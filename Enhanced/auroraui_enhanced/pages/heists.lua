 
 
return function(S, helpers, ui)
local panel,dropdown,button,label,toggle=ui.panel,ui.dropdown,ui.button,ui.label,ui.toggle
local stepper,hit,active,fill,circle,rounded=ui.stepper,ui.hit,ui.active,ui.fill,ui.circle_sprite,ui.rounded
local note,C=ui.note,ui.C
local groups={
 {name='Apartment Heists',ids={'fleeca','prison','humane','series_a','pacific'},index=1},
 {name='Diamond Casino',ids={'casino'},index=1},
 {name='Cayo Perico',ids={'cayo'},index=1},
 {name='Doomsday Heist',ids={'doomsday_i','doomsday_ii','doomsday_iii'},index=1},
 {name='Kortz Center',ids={'kortz'},index=1},
 {name='Dr. Dre Contract',ids={'dre'},index=1},
 {name='Auto Shop',ids={'auto_shop'},index=1},
 {name='Cluckin Bell Farm Raid',ids={'cluck'},index=1},
 {name='Oscar Guzman Flies Again',ids={'guzman'},index=1},
 {name='Salvage Yard',ids={'salvage'},index=1}
}
local group_names={}; for i,g in ipairs(groups) do group_names[i]=g.name end
S.heist_group=1; S.heist_groups=groups; S.heist_helpers=helpers
local layouts={casino=require('auroraui_enhanced.pages.planning.casino'),cayo=require('auroraui_enhanced.pages.planning.cayo')}
local doomsday=require('auroraui_enhanced.pages.planning.doomsday')
local tabs={}; S.heist_tabs=tabs
local distributions={'Equal split','Host only','Custom'}
local diagnostics=require('auroraui_enhanced.heists.diagnostics').new(note)
local tool_categories={'All tools','Diagnostics','Mission & launch','Security & access','Loot & equipment','Other'}
local function category(n)
 n=n:lower()
 if n:find('inspect',1,true) or n:find('diagnostic',1,true) or n:find('read ',1,true) or n:find('status',1,true) then return 2 end
 if n:find('solo',1,true) or n:find('finish',1,true) or n:find('objective',1,true) or n:find('mission',1,true) or n:find('cutscene',1,true) or n:find('lives',1,true) or n:find('ready',1,true) then return 3 end
 if n:find('laser',1,true) or n:find('fingerprint',1,true) or n:find('hack',1,true) or n:find('vault door',1,true) or n:find('code',1,true) or n:find('password',1,true) or n:find('keycard',1,true) or n:find('data crack',1,true) then return 4 end
 if n:find('loot',1,true) or n:find('bag',1,true) or n:find('grab',1,true) or n:find('target',1,true) or n:find('glass',1,true) then return 5 end
 return 6
end
local function select_field(h,f,v)
 h.field_values[f.key]=v
 if h.mark_planning_edit then h.mark_planning_edit(f.key) end
 h.last=f.title..': '..tostring(f.items[v])..' (selected)'
end
local function runtime_fields(h)
 local out={}
 if h.live and h.lives_options then out[#out+1]={key='apartment_lives',title='Team lives',items=h.lives_options,get=function()return h.lives_index end,set=function(v)h.lives_index=v end} end
 for _,f in ipairs(h.fields or {}) do
  if f.key=='team_lives' or f.key=='loot_take' or f.key=='bag_capacity' or f.key=='payout_amount' or f.key=='payout_hold' then
   local key=f.key; out[#out+1]={key=key,title=f.title,items=f.items,get=function()return h.field_values[key] end,set=function(v)select_field(h,f,v) end}
  end
 end
 return out
end
return function(x,y,w)
 if S.route and S.route.group=="heist" then S.heist_group=S.route.index; S.route=nil end
 local group=groups[S.heist_group]; local h=helpers[group.ids[group.index]]
 if S.route and S.route.group=='heist_screen' then tabs[h.id]=S.route.index==2 and 'diagnostics' or 'tools'; S.route=nil; S.heist_confirm=nil; S.scroll=0 end
 local function id(k) return h.id..':'..k end
 local function action(k)
  return function()
   if h.refresh_mission and (k=='Mission Diagnostics' or k=='Refresh Status') then h.refresh_mission()
   elseif h.live_actions and h.live_actions[k] then h.run(h.live_actions[k]) else h.preview(k) end
  end
 end
 local function caption_for(k)
  if (h.refresh_mission and (k=='Mission Diagnostics' or k=='Refresh Status')) or (h.live_actions and h.live_actions[k]) then return k..((h.experimental_actions and h.experimental_actions[k]) and ' (exp.)' or '') end
  return k..' (preview)'
 end
 local redundant={ [h.prep]=true,[h.reset]=true }
 if h.id=='kortz' then redundant['Apply target and difficulty']=true end
 if h.id=='auto_shop' then for _,n in ipairs({'Apply Auto Shop payout','Inspect Auto Shop payouts','Stop payout hold and restore'}) do redundant[n]=true end end
 if h.id=='cayo' then redundant['Instant Finish ($2m target)']=true end
 local planning_actions={}; for _,n in ipairs(h.planning_actions or {}) do if not redundant[n] then planning_actions[#planning_actions+1]=n end end
 local tab=tabs[h.id] or 'planning'
 if tab=='options' and #planning_actions==0 then tab='planning' end
 if tab=='split' and not h.has_cuts then tab='planning' end
 local gap=12; local half=(w-gap)/2
 local function field(f,px,py,pw)
  label(px+2,py+10,f.title,16,C.muted,false,pw-4)
  dropdown(id('field:'..f.key),px,py+23,pw,f.items,function() return h.field_values[f.key] end,function(v) select_field(h,f,v) end)
 end
 local function reset_planning()
  if h.live or h.connected then
   local ok=h.run(h.reset_planning); if not ok then return end
  else h.preview('Reset local planning selections') end
  if not h.reset:lower():find('inspect',1,true) and not h.reset:lower():find('catalogue',1,true) and h.id~='cluck' and h.id~='casino' and not h.id:match('^doomsday_') then h.choice=1; for _,f in ipairs(h.fields) do h.field_values[f.key]=h.field_defaults[f.key] or 1 end end
  h.planning_page=1
 end
  
 label(x+3,y+10,'HEIST CATEGORY',14,C.muted,false,half-8)
 dropdown('heist_group',x,y+22,half,group_names,function() return S.heist_group end,function(v) S.heist_group=v; S.heist_confirm=nil; S.popup=nil; S.scroll=0; note(groups[v].name..' selected'); local selected=helpers[groups[v].ids[groups[v].index]]; if selected.enter_planning then selected.enter_planning() end end)
 local xx=x+half+gap
 label(xx+3,y+10,#group.ids>1 and 'MISSION / ACT' or 'SELECTED HEIST',14,C.muted,false,half-8)
 if #group.ids>1 then
  local names={}; for i,k in ipairs(group.ids) do names[i]=helpers[k].title end
  dropdown('heist_variant',xx,y+22,half,names,function() return group.index end,function(v) group.index=v; S.heist_confirm=nil; S.popup=nil; S.scroll=0; note(helpers[group.ids[v]].title..' selected') end)
 else
  rounded(xx,y+22,half,36,7,C.field); label(xx+12,y+40,h.title,17,C.white,false,half-24)
 end
 local options={{'planning','Planning'},{'tools','Mission tools'}}
 if #planning_actions>0 then options[#options+1]={'options','Planning actions'} end
 if h.locations and #h.locations>0 then options[#options+1]={'locations','Locations'} end
 if h.has_cuts then options[#options+1]={'split','Team split'} end
 options[#options+1]={'presets','Presets'}
 options[#options+1]={'diagnostics','Diagnostics'}
 local tw=(w-(#options-1)*8)/#options
 for i,o in ipairs(options) do
  button(id('tab:'..o[1]),x+(i-1)*(tw+8),y+70,tw,34,o[2],function() tabs[h.id]=o[1]; if o[1]=='planning' and h.enter_planning then h.enter_planning() end; S.heist_confirm=nil; S.popup=nil; S.scroll=0; S.focus=id('tab:'..o[1]) end,tab==o[1])
 end
  
 local by=y+116; local bh=tab=='tools' and ((h.id=='cayo' or h.id=='kortz') and 438 or 354) or (tab=='planning' and (h.id=='auto_shop' or h.id=='kortz') and 448 or 400)
 if tab=='planning' then
  local spec=layouts[h.id] or (h.id:match('^doomsday_') and doomsday)
  local lw=(w-gap)*.34; local rw=w-gap-lw; local rx=x+lw+gap
  panel(x,by,lw,bh,'Planning summary',function(px,py,pw)
   label(px,py+12,h.title,18,C.white,false,pw)
   label(px,py+42,h.has_cuts and (h.player_slots..' player slots') or 'Contract / stage',16,C.muted,false,pw)
   local offset=70
   if h.choices then
    label(px+2,py+70,h.choice_label,16,C.muted,false,pw-4)
    dropdown(id('choice'),px,py+83,pw,h.choices,function() return h.choice end,function(v) h.choice=v; if h.mark_planning_edit then h.mark_planning_edit('choice') end; h.last=h.choice_label..': '..h.choices[v]..' (selected)' end)
    offset=139
   end
   button(id('preps'),px,py+offset,pw,38,caption_for(h.prep),action(h.prep),true)
   button(id('resetplan'),px,py+offset+48,pw,36,h.reset,reset_planning)
   label(px,py+offset+102,h.id=='casino' and 'Planning available outside missions' or (h.live or h.connected) and 'Selections local; actions separate' or 'Local planning preview',15,C.dim,false,pw)
   if #planning_actions>0 then
    button(id('open_planning_actions'),px,py+offset+122,pw,34,'Open planning actions',function() tabs[h.id]='options'; S.popup=nil; S.scroll=0 end)
    if h.id=='casino' then button(id('casino_solo_arm'),px,py+offset+162,pw,34,h.solo_busy and h.solo_busy() and 'Solo armed / restoring' or 'Arm Solo Launch',action('Arm Solo Launch'),true) end
    if h.id=='kortz' then button(id('kortz_apply_target'),px,py+offset+162,pw,34,'Apply target and difficulty',action('Apply target and difficulty'),true) end
    if h.id=='cayo' then button(id('cayo_finish_target'),px,py+offset+162,pw,34,'Instant Finish ($2m target)',action('Instant Finish ($2m target)'),true) end
   end
  end)
  panel(rx,by,rw,bh,spec and spec.title or (h.id=='kortz' and 'Kortz Planning' or 'Mission details'),function(px,py,pw)
   if #h.fields>0 then
    local fw=(pw-14)/2
    local indices={}
    if spec then for _,section in ipairs(spec.sections) do for _,i in ipairs(section.fields) do indices[#indices+1]=i end end end
    local seen={}; for _,i in ipairs(indices) do seen[i]=true end; for i=1,#h.fields do local k=h.fields[i].key; if not seen[i] and not ((h.id=='kortz' or h.id=='cayo') and (k=='bag_capacity' or k=='team_lives' or k=='loot_take')) then indices[#indices+1]=i end end
     
    local count=math.max(1,math.ceil(#indices/6)); h.planning_page=math.max(1,math.min(count,h.planning_page))
    for j=1,6 do
     local k=(h.planning_page-1)*6+j; local f=h.fields[indices[k]]
     if f then
      local row=math.floor((j-1)/2); local yy=py+row*95
      if j%2==1 and spec and spec.sections[math.floor((k-1)/2)+1] then
       label(px,yy+8,spec.sections[math.floor((k-1)/2)+1].title,14,C.accent,false,pw)
      end
      field(f,px+((j-1)%2)*(fw+14),yy+21,fw)
     end
    end
    if count>1 then
     button(id('planning_prev'),px,py+282,44,30,'<',function() h.planning_page=(h.planning_page-2)%count+1 end)
     label(px+pw/2,py+297,'Options '..h.planning_page..' / '..count,16,C.muted,true,pw-100)
     button(id('planning_page'),px+pw-44,py+282,44,30,'>',function() h.planning_page=h.planning_page%count+1 end)
    end
    if h.id=='auto_shop' then
     button(id('inline_payout_apply'),px,py+118,fw,36,'Apply selected take',action('Apply Auto Shop payout'),true)
     button(id('inline_payout_read'),px+fw+14,py+118,fw,36,'Read payouts',action('Inspect Auto Shop payouts'))
     button(id('inline_payout_restore'),px,py+164,pw,36,'Restore payouts / stop hold',action('Stop payout hold and restore'))
     label(px,py+226,'Last action',15,C.dim,false,pw)
     label(px,py+252,h.last,16,C.muted,false,pw)
    elseif count==1 and h.id~='cayo' then label(px,py+305,'Selections are stored in this helper only.',16,C.muted,false,pw) end
    if h.id=='kortz' then
     button(id('last_options_preps'),px,py+320,pw,30,'Apply & Complete Preps',action('Apply & Complete Preps'),true)
    elseif h.id=='cayo' then
     button(id('last_options_preps'),px,py+310,pw,30,caption_for(h.prep),action(h.prep),true)
    elseif h.id=='casino' then
     if h.planning_page==count then
      button(id('last_options_preps'),px,py+310,pw,30,caption_for(h.prep),action(h.prep),true)
     elseif h.solo_status then label(px,py+327,h.solo_status(),14,C.muted,false,pw) end
    end
   elseif h.live then
    label(px,py+14,h.title,20,C.white,false,pw)
    button(id('select_heist'),px,py+48,pw,36,'Select this heist',function() h.run(h.unlock,true) end,true)
    button(id('unlock_heist'),px,py+94,pw,36,'Unlock this heist',function() h.run(h.unlock,false) end)
    button(id('inspect_plan'),px,py+140,pw,36,'Inspect planning stage',function() h.run(h.inspect_planning) end)
    label(px,py+208,'Last action',15,C.dim,false,pw)
    label(px,py+236,h.last,16,C.muted,false,pw)
   else
    label(px,py+16,'Selected: '..h.title,18,C.white,false,pw)
    label(px,py+57,spec and spec.status or 'Independent mission configuration',16,C.muted,false,pw)
    label(px,py+98,h.connected and 'Use the planning controls on the left.' or 'No additional planning fields for this preview.',16,C.dim,false,pw)
    label(px,py+145,(h.connected and 'Last action' or 'Last local action'),15,C.dim,false,pw)
    label(px,py+172,h.last,16,C.muted,false,pw)
   end
  end)
 elseif tab=='locations' then
  panel(x,by,half,bh,'Destinations',function(px,py,pw)
   local count=math.max(1,math.ceil(#h.locations/6)); h.location_page=math.max(1,math.min(count,h.location_page or 1))
   for j=1,6 do local i=(h.location_page-1)*6+j; local n=h.locations[i]; if n then button(id('location'..i),px,py+(j-1)*46,pw,36,caption_for(n),action(n)) end end
   if count>1 then button(id('locprev'),px,py+292,48,32,'<',function() h.location_page=(h.location_page-2)%count+1 end); label(px+pw/2,py+308,h.location_page..' / '..count,16,C.muted,true,pw-110); button(id('locnext'),px+pw-48,py+292,48,32,'>',function() h.location_page=h.location_page%count+1 end) end
  end)
  panel(xx,by,half,bh,'Destination status',function(px,py,pw) label(px,py+16,h.title,20,C.white,false,pw); label(px,py+58,h.last,16,C.muted,false,pw); label(px,py+108,'Choose a destination to request teleport.',16,C.dim,false,pw) end)
 elseif tab=='options' then
  panel(x,by,half,bh,'Planning actions',function(px,py,pw)
   local count=math.max(1,math.ceil(#planning_actions/6)); h.option_page=math.max(1,math.min(count,h.option_page or 1))
   for j=1,6 do local i=(h.option_page-1)*6+j; local n=planning_actions[i]; if n then button(id('option'..i),px,py+(j-1)*46,pw,36,caption_for(n),action(n)) end end
   if count>1 then button(id('optprev'),px,py+292,48,32,'<',function() h.option_page=(h.option_page-2)%count+1 end); label(px+pw/2,py+308,h.option_page..' / '..count,16,C.muted,true,pw-110); button(id('optnext'),px+pw-48,py+292,48,32,'>',function() h.option_page=h.option_page%count+1 end) end
  end)
  panel(xx,by,half,bh,'Action status',function(px,py,pw) label(px,py+16,h.title,20,C.white,false,pw); label(px,py+58,h.last,16,C.muted,false,pw); label(px,py+108,h.loot_hold_status and h.loot_hold_status() or 'Planning changes require explicit Apply.',16,C.dim,false,pw); if h.id=='cayo' and h.cut_hold_status then label(px,py+140,h.cut_hold_status(),15,C.dim,false,pw) end end)
 elseif tab=='tools' then
  local lw=(w-gap)*.34; local rx=x+lw+gap; local rw=w-lw-gap
  local params=runtime_fields(h)
   
  local bag
  if h.id=='cayo' or h.id=='kortz' then
   for i,f in ipairs(params) do if f.key=='bag_capacity' then bag=f; table.remove(params,i); break end end
  end
  h.tool_param=math.max(1,math.min(#params,h.tool_param or 1))
  local entries={}
  local function add(key,n,fn,primary)
   if n=='Read Team Lives' or n=='Mission Diagnostics' or n=='Refresh Status' then return end
   entries[#entries+1]={key=key,name=n,fn=fn,primary=primary,category=category(n)}
  end
  if h.live then
   add('solo','Request Solo Launch',function() h.run(h.solo_launch) end)
   add('apply_lives','Apply Team Lives',function() h.run(h.apply_lives) end)
   add('read_lives','Read Team Lives',function() h.run(h.read_lives) end)
  end
  for i,n in ipairs(h.actions or {}) do
   add('action'..i,caption_for(n),action(n),i==1 and not n:lower():find('diagnostic',1,true))
  end
   
  for _,t in ipairs(h.tool_toggles or {}) do
   entries[#entries+1]={key=t.key,name=t.title,get=t.get,set=function(v) h.run(t.set,v) end,category=t.category or category(t.title)}
  end
   
  if h.id=='cayo' then
   for i,e in ipairs(entries) do
    if e.key=='cayo_solo_keycard_trigger' then
     e.category=4; table.remove(entries,i); table.insert(entries,math.min(3,#entries+1),e); break
    end
   end
   for i,e in ipairs(entries) do
    if e.key=='cayo_trolley_auto_grab' then table.remove(entries,i); table.insert(entries,math.min(4,#entries+1),e); break end
   end
  end
  if h.id=='kortz' then
   for i,e in ipairs(entries) do if e.key=='kortz_auto_hack' then table.remove(entries,i);table.insert(entries,3,e);break end end
  end
  if h.id=='casino' then
   local pos=math.min(3,#entries+1)
   for _,key in ipairs({'casino_vault_freeze','casino_fast_pickup'}) do
    for i,e in ipairs(entries) do if e.key==key then table.remove(entries,i);table.insert(entries,pos,e);pos=pos+1;break end end
   end
  end
  h.tool_category=math.max(1,math.min(#tool_categories,h.tool_category or 1))
  local visible={}; for _,e in ipairs(entries) do if h.tool_category==1 or e.category==h.tool_category then visible[#visible+1]=e end end
  local count=math.max(1,math.ceil(#visible/10)); h.tools_page=math.max(1,math.min(count,h.tools_page or 1))
  panel(x,by,lw,bh,'Mission status',function(px,py,pw)
   label(px,py+12,h.title,18,C.white,false,pw)
   local ms=h.mission_status
   if ms then
    local summary=not ms.checked and 'Not scanned' or (ms.error and 'Unavailable' or (tostring(ms.threads or '?')..' running thread(s)'))
    label(px,py+39,(ms.controller_label or 'Controller')..': '..summary,15,(type(ms.threads)=='number' and ms.threads>0 and not ms.error) and C.green or C.warn,false,pw)
    label(px,py+63,ms.error and 'Controller query failed' or ms.owned==true and 'Host verified; mission ID separate' or ms.owned==false and ('Host player: '..tostring(ms.host)) or ms.reason or 'Mission identity not verified',14,C.muted,false,pw)
   else label(px,py+39,'Current state: Preview',15,C.warn,false,pw) end

   local param_y=0
   if bag then
    label(px,py+123,'Bag capacity',15,C.white,false,pw)
    dropdown(id('tool_value:bag_capacity'),px,py+135,pw,bag.items,bag.get,bag.set)
    button(id('bag_apply'),px,py+179,pw,32,'Apply & hold capacity',action('Apply Bag Capacity'),true)
    param_y=96
   end
   if #params>0 then
    local f=params[h.tool_param]; local names={}; for i,v in ipairs(params) do names[i]=v.title end
    label(px,py+125+param_y,'Mission parameter (staged)',14,C.muted,false,pw)
    if #params>1 then
     dropdown(id('tool_param'),px,py+137+param_y,pw,names,function() return h.tool_param end,function(v) h.tool_param=v; S.popup=nil end)
     dropdown(id('tool_value:'..f.key),px,py+181+param_y,pw,f.items,f.get,f.set)
    else
     label(px,py+147+param_y,f.title,15,C.white,false,pw)
     dropdown(id('tool_value:'..f.key),px,py+161+param_y,pw,f.items,f.get,f.set)
    end
   else label(px,py+133+param_y,'No adjustable mission parameters.',14,C.dim,false,pw) end
   label(px,py+240+param_y,'Last action',14,C.dim,false,pw)
   label(px,py+262+param_y,h.last,15,C.muted,false,pw)
  end)
  panel(rx,by,rw,bh,'Mission tools',function(px,py,pw)
   local fw=(pw-10)/2
   dropdown(id('tool_filter'),px,py,pw,tool_categories,function()return h.tool_category end,function(v) h.tool_category=v; h.tools_page=1; S.popup=nil end)
   for j=1,10 do
    local e=visible[(h.tools_page-1)*10+j]
    if e then local bx=px+((j-1)%2)*(fw+10); local yy=py+45+math.floor((j-1)/2)*39
     if e.get then toggle(id(e.key),bx,yy,fw,e.name,e.get,e.set) else button(id(e.key),bx,yy,fw,32,e.name,e.fn,e.primary) end
    end
   end
   if #visible==0 then label(px,py+75,'No tools in this category.',16,C.muted,false,pw) end
   local footer=py+246
   if count>1 then
    button(id('toolprev'),px,footer,48,30,'<',function() h.tools_page=(h.tools_page-2)%count+1 end)
    button(id('toolnext'),px+pw-48,footer,48,30,'>',function() h.tools_page=h.tools_page%count+1 end)
   end
   label(px+pw/2,footer+15,#visible..' tools | '..h.tools_page..' / '..count,15,C.muted,true,pw-110)
  end)
 elseif tab=='diagnostics' then
  panel(x,by,half,bh,'Mission references',function(px,py,pw)
   button(id('diag:scan'),px,py,pw,36,'Inspect mission scripts',diagnostics.scan,true)
   local rows=diagnostics.rows; local count=math.max(1,math.ceil(#rows/7)); diagnostics.page=math.min(count,diagnostics.page)
   if #rows==0 then label(px,py+61,'Run a manual scan to inspect active scripts.',15,C.muted,false,pw) end
   for j=1,7 do local r=rows[(diagnostics.page-1)*7+j]; if r then
    label(px,py+49+(j-1)*32,r.name,14,C.muted,false,pw*.78)
    label(px+pw*.79,py+49+(j-1)*32,r.threads==nil and '?' or tostring(r.threads),15,(r.threads or 0)>0 and C.green or C.white,false,pw*.21)
   end end
   if count>1 then
    button(id('diag:prev'),px,py+282,48,30,'<',function()diagnostics.page=(diagnostics.page-2)%count+1 end)
    label(px+pw/2,py+297,diagnostics.page..' / '..count,15,C.muted,true,pw-110)
    button(id('diag:next'),px+pw-48,py+282,48,30,'>',function()diagnostics.page=diagnostics.page%count+1 end)
   end
  end)
  panel(xx,by,half,bh,'Additional mission reference',function(px,py,pw)
   button(id('diag:current'),px,py,pw,36,'Inspect selected heist',action('Mission Diagnostics'))
   button(id('diag:yacht'),px,py+46,pw,36,'Inspect yacht mission progress',diagnostics.yacht)
   button(id('diag:lsa'),px,py+92,pw,36,'Inspect LSA Operations status',diagnostics.lsa)
   label(px,py+156,'Selected heist result',15,C.dim,false,pw)
   label(px,py+179,h.last,16,C.muted,false,pw)
   label(px,py+224,'Reference result',15,C.dim,false,pw)
   label(px,py+247,diagnostics.result,16,C.muted,false,pw)
   button(id('diag:restore'),px,py+290,pw,32,'Restore heist temporary values',function() local failures=0;for _,other in pairs(helpers)do if other.shutdown then local ok,e=pcall(other.shutdown);if not ok then failures=failures+1 end end end;note(failures==0 and 'Heist cleanup completed' or ('Cleanup failures: '..failures)) end)
  end)
 elseif tab=='split' then
  local lw=(w-gap)*.34; local rx=x+lw+gap; local rw=w-lw-gap
  panel(x,by,lw,bh,'Distribution',function(px,py,pw)
   label(px,py+10,'Distribution preset',16,C.muted,false,pw)
   dropdown(id('cutpreset'),px,py+23,pw,distributions,function() return h.preset end,function(v) h.preset=v; h.load() end)
   if h.apply_cuts then
    button(id('readcuts'),px,py+78,pw,36,'Read board cuts',function() h.run(h.read_cuts) end)
    button(id('resetcuts'),px,py+124,pw,36,'Reset board cuts',function() h.run(h.reset_cuts) end)
    label(px,py+185,h.cut_hold_status and h.cut_hold_status() or 'Apply only on matching board.',15,C.dim,false,pw)
    if h.stop_cut_hold then button(id('stopcuts'),px,py+205,pw,32,'Stop cut hold',function() h.run(h.stop_cut_hold) end) end
   else
   local g,s=h.flag('Bonus preview'); toggle(id('bonus'),px,py+78,pw,'Bonus preview',g,s)
   g,s=h.flag('Payout preview'); toggle(id('payout'),px,py+118,pw,'Payout preview',g,s)
   g,s=h.flag('Auto'); toggle(id('auto'),px,py+158,pw,'Auto (preview)',g,s)
   label(px,py+220,'Local percentages only.',15,C.dim,false,pw)
   end
  end)
  panel(rx,by,rw,bh,'Player allocation',function(px,py,pw)
   local fw=(pw-14)/2
   for i=1,h.player_slots do
    local bx=px+((i-1)%2)*(fw+14); local yy=py+math.floor((i-1)/2)*99
    local hot=hit(id('player'..i),bx,yy,fw,25,function() h.selected[i]=not h.selected[i] end)
    if active(id('player'..i),hot) then fill(bx,yy,fw,25,C.hover) end
    local col=h.selected[i] and C.accent or C.dim
    if not circle(bx+8,yy+13,12,col) then rounded(bx+2,yy+7,12,12,5,col) end
    label(bx+25,yy+13,'Player '..i,17,C.white,false,fw-25)
    stepper(id('cut'..i),bx,yy+30,fw,function() return h.cuts[i] end,function(v) h.cuts[i]=v; h.preset=3; h.preview('Preview cut changed') end,5,h.cut_hold_status and 0 or h.cut_min or 0,h.cut_max or 100)
   end
   local total=h.total(); local ay=py+211
   fill(px,ay-12,pw,1,C.border)
   label(px,ay+8,'Configured total: '..total..'%',20,total==100 and C.green or C.warn,false,pw)
   label(px,ay+39,h.apply_cuts and ('Active players: '..(h.cut_min or 5)..'-'..(h.cut_max or 500)..'% in 5% steps.') or (total==100 and 'Distribution totals 100%' or 'Distribution must total 100%'),16,C.muted,false,pw)
   button(id('applycuts'),px,ay+64,pw,40,h.cut_hold_status and 'Apply cut / hold solo' or h.apply_cuts and 'Apply board cuts' or 'Validate local split',function() if h.apply_cuts then h.run(h.apply_cuts) else h.preview(h.total()==100 and 'Local split validated' or 'Local split must total 100%') end end,true)
  end)
 else
  panel(x,by,half,bh,'Saved presets',function(px,py,pw)
   local names=h.slot_names(); local fw=(pw-10)/2
   for i=1,8 do
    local bx=px+((i-1)%2)*(fw+10); local yy=py+math.floor((i-1)/2)*57
    button(id('slot:'..i),bx,yy,fw,43,names[i],function() h.slot_index=i; S.heist_confirm=nil end,i==h.slot_index)
   end
   label(px,py+252,'Select a slot to manage its saved settings.',16,C.muted,false,pw)
   button(id('refresh'),px,py+281,pw,36,'Refresh from disk',function() S.heist_confirm=nil; h.refresh() end)
  end)
  panel(xx,by,half,bh,'Preset actions',function(px,py,pw)
   local saved=h.saved_slots[h.slot_index]
   label(px,py+13,'Slot '..h.slot_index..' / 8',20,C.white,false,pw)
   label(px,py+45,saved and (saved.name or 'Saved preset') or 'Empty slot',17,saved and C.green or C.muted,false,pw)
   local pending=S.heist_confirm
   if pending and (pending.helper~=h.id or pending.slot~=h.slot_index) then S.heist_confirm=nil; pending=nil end
   local function request(kind)
    S.heist_confirm={helper=h.id,slot=h.slot_index,kind=kind}
   end
   if pending then
    label(px,py+90,pending.kind=='delete' and 'Delete this saved preset?' or 'Overwrite this saved preset?',18,C.warn,false,pw)
    label(px,py+126,'This affects only the selected slot.',15,C.muted,false,pw)
    local bw=(pw-10)/2
    button(id('confirm'),px,py+160,bw,40,pending.kind=='delete' and 'Confirm delete' or 'Confirm overwrite',function()
     S.heist_confirm=nil
     if pending.helper~=h.id or pending.slot~=h.slot_index then return end
     if pending.kind=='delete' then h.remove(pending.slot) else h.save(pending.slot) end
    end,true)
    button(id('cancel'),px+bw+10,py+160,bw,40,'Cancel',function() S.heist_confirm=nil end)
   else
    button(id('save'),px,py+76,pw,40,'Save current settings',function() if h.saved_slots[h.slot_index] then request('overwrite') else h.save() end end,true)
    local bw=(pw-10)/2
    if saved then
     button(id('load'),px,py+126,bw,38,'Load',function() h.restore() end)
     button(id('restore'),px+bw+10,py+126,bw,38,'Rename',function()
      S.name_editor={helper=h,slot=h.slot_index,text=saved.name or '',primed=false}; S.popup=nil
     end)
     button(id('remove'),px,py+174,pw,38,'Delete selected preset',function() request('delete') end)
    else
     label(px,py+145,'Save this slot to enable more actions.',16,C.muted,false,pw)
    end
   end
   fill(px,py+230,pw,1,C.border)
   label(px,py+249,'Saved settings',17,C.white,false,pw)
   if saved then
    local detail=h.choices and (h.choice_label..': '..(h.choices[saved.choice] or '-')) or h.title
    label(px,py+276,detail,15,C.muted,false,pw)
    local n=0; for _,v in pairs(saved.flags) do if v then n=n+1 end end
    label(px,py+300,#h.fields..' planning fields  /  '..n..' enabled options',15,C.muted,false,pw)
    if h.has_cuts then local values={}; for _,v in ipairs(saved.cuts) do values[#values+1]=tostring(v)..'%' end; label(px,py+322,'Team: '..table.concat(values,' / '),15,C.muted,false,pw) end
   else
    label(px,py+278,'No saved settings in this slot.',15,C.dim,false,pw)
   end
  end)
 end
 return 116+bh
end
end
