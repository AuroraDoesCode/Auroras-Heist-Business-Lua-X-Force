 
 
local N=require('auroraui_enhanced.expansion.native')
local M={}
local function safe(ui,fn) return function() local ok,e=pcall(fn);if not ok then ui.note(tostring(e):gsub('^.-:%d+: ',''),'warning') end end end
local field=function(ui,id,x,y,w,name,items,get,set)
 ui.label(x,y+9,name,15,ui.C.muted,false,w);ui.dropdown(id,x,y+20,w,items,get,function(v) safe(ui,function() set(v) end)() end)
end
local function btn(ui,id,x,y,w,name,fn,primary) ui.button(id,x,y,w,34,name,safe(ui,fn),primary) end
local function tog(ui,id,x,y,w,name,get,set) ui.toggle(id,x,y,w,name,get,function(v) safe(ui,function() set(v) end)() end) end
local function text(ui,x,y,w,s,color) ui.label(x,y,tostring(s),16,color or ui.C.muted,false,w) end
local function split(w) local l=(w-12)/2;return l,w-l-12 end
local function tabs(S,ui,id,x,y,w,names,selected,change)
 local tw=(w-6*(#names-1))/#names
 for i,n in ipairs(names) do local k=i;btn(ui,id..i,x+(i-1)*(tw+6),y,tw,n,function() change(k);S.popup=nil;S.scroll=0;S.focus=nil end,selected==i) end
end
function M.driving(S,ui,r)
 local d=require('auroraui_enhanced.expansion.driving').new(ui.note);local t,station=1,1;local plate,plate_text,plate_style=nil,"AURORA",1;local VR=require("auroraui_enhanced.vehicles.runtime")
 local radio={{station='OFF',name='Off'}};for _,a in ipairs(require('auroraui_enhanced.expansion.radio')) do if not a.station:find('^HIDDEN') then radio[#radio+1]=a end end
 local names={};for i,a in ipairs(radio) do names[i]=a.name end
 local oldtick,oldshutdown=r.tick,r.shutdown
 r.tick=function(now) oldtick(now);d.refresh(now,S.visible and S.page==3 and d.telemetry_visible~=nil and d.telemetry_visible==S.render_serial);local ok,e=pcall(d.tick,now,S.visible);if not ok then pcall(d.stop);ui.note('Driving tools stopped: '..tostring(e),'warning') end end
 r.shutdown=function() local ok,e=pcall(d.stop);oldshutdown();if not ok then error(e) end end
 return function(x,y,w)
  if S.route and S.route.group=="drive" then t=S.route.index;S.route=nil end
  d.telemetry_visible=t==3 and S.render_serial or nil
  tabs(S,ui,'driving:tab',x,y,w,{'Preferences','Practice','Telemetry','Plates'},t,function(v)t=v end);local top=y+42;local a,b=split(w);local rx=x+a+12
  if t==1 then
   ui.panel(x,top,a,360,'Driving preferences',function(px,py,pw)
    text(ui,px,py+10,pw,'Story / Online',ui.C.green)
    tog(ui,'drive:lock',px,py+28,pw,'Lock doors on entry',function()return d.enabled.lock==true end,function(v)d.set('lock',v)end)
    tog(ui,'drive:radio',px,py+72,pw,'Default radio station',function()return d.enabled.radio==true end,function(v)d.set('radio',v)end)
    field(ui,'drive:station',px,py+120,pw,'Station',names,function()return station end,function(v)station=v;d.radio=radio[v].station end)
    btn(ui,'drive:restore',px,py+188,pw,'Disable and restore preferences',d.stop)
    text(ui,px,py+251,pw,'Radio restores only while same vehicle is occupied.')
   end)
   ui.panel(rx,top,b,360,'Compatibility',function(px,py,pw)
    text(ui,px,py+14,pw,'Native-backed; no handling memory writes.')
    text(ui,px,py+48,pw,'Manual gearbox / stance: not ported.',ui.C.warn)
    text(ui,px,py+80,pw,'Engine swaps / steering retention: unverified.',ui.C.warn)
    text(ui,px,py+112,pw,'Brake / beam restoration requires verified getters.')
    text(ui,px,py+144,pw,'Use Tuning for existing lights and suspension.')
    text(ui,px,py+200,pw,d.status,ui.C.white)
   end)
  elseif t==2 then
   ui.panel(x,top,a,360,'Drift practice',function(px,py,pw)
    tog(ui,'drive:drift',px,py,pw,'Enable drift scoring',function()return d.drift==true end,function(v)d.drift=v end)
    text(ui,px,py+65,pw,string.format('Score %.0f  |  Best %.0f',d.score,d.best),ui.C.white)
    text(ui,px,py+100,pw,string.format('Angle %.1f degrees | %.1f km/h',d.angle or 0,d.drift_speed or 0))
    btn(ui,'drive:score_reset',px,py+125,pw,'Reset score',function()d.score=0 end)
    text(ui,px,py+190,pw,'Scores lateral slip on wheels; no grip changes.')
   end)
   ui.panel(rx,top,b,360,'Acceleration practice',function(px,py,pw)
    btn(ui,'drive:launch',px,py,pw,'Arm 0-100 km/h timer',function()d.arm_launch(g_os.time_ms())end,true)
    btn(ui,'drive:cancel',px,py+42,pw,'Cancel timer',function()d.launch=nil end)
    text(ui,px,py+112,pw,d.launch and 'Armed / timing' or (d.launch_result or 'Not timed'),ui.C.white)
    text(ui,px,py+158,pw,'Measures acceleration; does not alter vehicle power.')
   end)
  elseif t==4 then
   ui.panel(x,top,a,360,'Number plate editor',function(px,py,pw)
    btn(ui,'plate:read',px,py,pw,'Read current vehicle plate',function()plate=VR.read_plate();plate_text=plate.text;plate_style=math.min(6,plate.style+1)end,true)
    btn(ui,'plate:text',px,py+48,pw,'Plate text: '..plate_text,function()ui.search(plate_text,function(q)q=q:upper();if #q>=1 and #q<=8 and q:match('^[A-Z0-9 ]+$')then plate_text=q else ui.note('Use 1-8 letters or numbers','warning')end end)end)
    field(ui,'plate:style',px,py+104,pw,'Standard plate style',{'Style 0','Style 1','Style 2','Style 3','Style 4','Style 5'},function()return plate_style end,function(v)plate_style=v end)
    btn(ui,'plate:apply',px,py+176,pw,'Apply to sampled vehicle',function()VR.write_plate(plate,plate_text,plate_style-1);ui.note('Plate applied; read again to verify')end,true)
    btn(ui,'plate:restore',px,py+218,pw,'Restore sampled plate',function()assert(plate,'Read plate first');VR.write_plate(plate,plate.text,plate.style);ui.note('Original plate restored')end)
   end)
   ui.panel(rx,top,b,360,'Plate snapshot',function(px,py,pw)
    text(ui,px,py+20,pw,plate and ('Original: '..plate.text..' | style '..plate.style)or 'No plate sampled',ui.C.white)
    text(ui,px,py+65,pw,'Driver seat and vehicle identity checked before applying.')
    text(ui,px,py+104,pw,'Standard styles only. No ownership or account changes.')
    text(ui,px,py+145,pw,'Restoration requires the same vehicle and a supported style.')
   end)
  else
   ui.panel(x,top,a,360,'Vehicle telemetry',function(px,py,pw)
    btn(ui,'drive:sample',px,py,pw,'Sample current vehicle',d.sample,true)
    tog(ui,'drive:live',px,py+40,pw,'Live refresh (2 Hz)',function()return d.live end,function(v)d.live=v;d.telemetry_at=0 end)
    local v=d.telemetry;for i,k in ipairs({'vehicle','model','class','speed','engine','body','tank','dirt'}) do local n=v[k];if k=='speed' and type(n)=='number' then n=string.format('%.1f km/h',n*3.6) elseif type(n)=='number' then n=string.format('%.1f',n) end;text(ui,px,py+86+(i-1)*27,pw,k..': '..tostring(n or '--')) end
   end)
   ui.panel(rx,top,b,360,'Aircraft attitude',function(px,py,pw)
    local v=d.telemetry;local q=v.rotation
    for i,k in ipairs({'x','y','z'}) do text(ui,px,py+22+(i-1)*36,pw,({'Pitch','Roll','Yaw'})[i]..': '..(q and string.format('%.1f',q[k]) or '--')) end
    local function val(v,fmt) if type(v)=='number' then return string.format(fmt or '%.1f',v) elseif type(v)=='boolean' then return v and 'Yes' or 'No' end;return '--' end
    text(ui,px,py+132,pw,'Altitude AGL: '..val(v.altitude,'%.1f m'))
    text(ui,px,py+161,pw,'Vertical speed: '..val(v.vertical,'%.1f m/s'))
    text(ui,px,py+190,pw,'Heading: '..val(v.heading,'%.0f deg')..' | Airborne: '..val(v.airborne))
    text(ui,px,py+219,pw,'Engine running: '..val(v.running))
    text(ui,px,py+248,pw,'Passengers: '..val(v.passengers,'%d')..' / '..val(v.seats,'%d'))
    text(ui,px,py+277,pw,'Plate: '..tostring(v.plate or '--')..' | '..d.telemetry_status)
   end)
  end
 end,d
end
function M.player(S,ui,r)
 local p=require('auroraui_enhanced.expansion.player_tools').new(r,ui.note);local rates={'1 HP/s','2 HP/s','5 HP/s','10 HP/s'};local values={1,2,5,10};local rate=3
 local oldtick,oldshutdown=r.tick,r.shutdown
 r.tick=function(now)oldtick(now);local ok,e=pcall(p.tick,now);if not ok then pcall(p.stop);ui.note('Character extras stopped: '..tostring(e),'warning')end end
 r.shutdown=function()local ok,e=pcall(p.stop);oldshutdown();if not ok then error(e)end end
 return function(x,y,w)
  local a,b=split(w);ui.panel(x,y,a,380,'Character preferences',function(px,py,pw)
   text(ui,px,py+10,pw,'Story / Online',ui.C.green)
   tog(ui,'selfextra:heal',px,py+28,pw,'Health regeneration',function()return p.heal end,p.set_heal)
   field(ui,'selfextra:healrate',px,py+76,pw,'Regeneration rate',rates,function()return rate end,function(v)rate=v;p.heal_rate=values[v]end)
   tog(ui,'selfextra:interior',px,py+144,pw,'Sprint in interiors',function()return p.flags.interior==true end,function(v)p.set('interior',v)end)
   tog(ui,'selfextra:bike',px,py+188,pw,'Alternative motorcycle animations',function()return p.flags.bike==true end,function(v)p.set('bike',v)end)
   tog(ui,'selfextra:lockpick',px,py+231,pw,'Lockpick entry animation',function()return p.flags.lockpick==true end,function(v)p.set('lockpick',v)end)
   btn(ui,'selfextra:restore',px,py+274,pw,'Disable and restore preferences',p.stop)
  end)
  ui.panel(x+a+12,y,b,380,'Quick activities',function(px,py,pw)
   btn(ui,'selfextra:hands',px,py,pw,'Hands up',p.hands)
   btn(ui,'selfextra:crouch',px,py+42,pw,'Crouched walking style',p.crouch)
   btn(ui,'selfextra:walk',px,py+84,pw,'Reset walking style',r.reset_walk)
   btn(ui,'selfextra:stop',px,py+126,pw,'Stop activity',r.stop)
   tog(ui,'selfextra:headprops',px,py+168,pw,'Keep head accessories in vehicles',function()return p.reset.headprops~=nil end,function(v)p.set_reset('headprops',v)end)
   tog(ui,'selfextra:actionmode',px,py+210,pw,'Disable action-mode pose',function()return p.reset.action_mode~=nil end,function(v)p.set_reset('action_mode',v)end)
   text(ui,px,py+265,pw,r.status,ui.C.white)
  end)
 end
end
function M.world(S,ui,root)
 local objects=require('auroraui_enhanced.expansion.objects');local peds=require('auroraui_enhanced.expansion.peds');local scenes=require('auroraui_enhanced.expansion.scene_names')
 local bp=require('auroraui_enhanced.expansion.blueprint').new(root,objects);local t=1;local query='prop_chair';local matches={};local selected=1;local slot=1;local offset={0,0,0,0};local parent=1;local sample=nil;local current_page=1;local kind=1;local edit_pick=1;local edit={0,0,0,0,0}
 local nums={};for i=-100,100 do nums[#nums+1]=tostring(i/10) end;local angles={};for i=0,360,15 do angles[#angles+1]=tostring(i)end;local yaw=1
 local function filter()
  matches={};local data=kind==1 and objects or kind==2 and peds or scenes;local q=query:lower();local total=0
  for _,v in ipairs(data) do if v:lower():find(q,1,true) then total=total+1;if #matches<250 then matches[#matches+1]=v end end end
  selected=1;current_page=1;return total
 end
 local count=filter();local function refresh(q)query=q;count=filter()end
 local studio=require("auroraui_enhanced.expansion.object_studio").new(ui.note)
 local live_ref=nil;local live_query="";local live_info=nil;local live_mode=1;local move_step=1;local increments={0.1,0.5,1.0}
 local function render(x,y,w)
  if S.route and S.route.group=="world" then t=S.route.index;S.route=nil end
  tabs(S,ui,'world:tab',x,y,w,{'Catalogue','Blueprints','Location','Editor','Spawned'},t,function(v)t=v end);local top=y+42;local a,b=split(w);local rx=x+a+12
  if t==1 then
   ui.panel(x,top,a,444,'Model catalogue',function(px,py,pw)
    field(ui,'world:kind',px,py,pw,'Catalogue',{'Objects','Peds','Scene labels'},function()return kind end,function(v)kind=v;refresh('')end)
    btn(ui,'world:search',px,py+65,pw,query=='' and 'Search model names' or 'Search: '..query,function()ui.search(query,refresh)end)
    text(ui,px,py+119,pw,count..' matches (first 250 displayed)')
    field(ui,'world:model',px,py+132,pw,'Model',#matches>0 and matches or {'No matches'},function()return selected end,function(v)selected=v end)
    btn(ui,'world:validate',px,py+203,pw,'Validate model availability',function()assert(kind~=3,'Scene label is not a model');local model=assert(matches[selected],'No model');local h=N.call('MISC.GET_HASH_KEY',model);local valid=N.call('STREAMING.IS_MODEL_VALID',h) and N.call('STREAMING.IS_MODEL_IN_CDIMAGE',h);ui.note(model..(valid and ': model available' or ': unavailable'),valid and 'success' or 'warning')end)
    btn(ui,'world:preview',px,py+253,pw,'Spawn / preview object',function()assert(kind==1,'Select object');studio.start({{name=matches[selected],x=offset[1],y=offset[2],z=offset[3],heading=(yaw-1)*15,parent=0}},live_mode==1)end,true)
    btn(ui,'world:hidepreview',px,py+295,pw,'Cancel preview',studio.cancel)
    btn(ui,'world:confirm1',px,py+337,pw,'Confirm solid placement',studio.confirm,true)
   end)
   ui.panel(rx,top,b,444,'Placement draft',function(px,py,pw)
    local hw=(pw-8)/2;for i,k in ipairs({'X offset (m)','Y offset (m)','Z offset (m)'}) do local j=i;field(ui,'world:offset'..i,px+((i-1)%2)*(hw+8),py+((i-1)//2)*64,hw,k,nums,function()return offset[j]+101 end,function(v)offset[j]=v-101 end)end
    field(ui,'world:yaw',px+hw+8,py+64,hw,'Heading (degrees)',angles,function()return yaw end,function(v)yaw=v end)
    local parents={'None'};for i=1,#bp.items do parents[#parents+1]='Placement '..i end;parent=math.min(parent,#parents)
    field(ui,'world:parent',px,py+128,pw,'Attachment parent (draft)',parents,function()return parent end,function(v)parent=v end)
    btn(ui,'world:add',px,py+196,pw,'Add selected object to blueprint',function()assert(kind==1,'Select an object model');bp.add(matches[selected],offset[1],offset[2],offset[3],(yaw-1)*15,parent-1);ui.note('Blueprint placement added')end,true)
    btn(ui,'world:snapmode',px,py+242,pw,studio.snap and 'Ground snap: ON' or 'Ground snap: OFF',function()studio.snap=not studio.snap end)
    field(ui,'world:live_mode',px,py+285,pw,'Spawn mode',{'Local preview','Local solid placement'},function()return live_mode end,function(v)live_mode=v end)
   end)
  elseif t==2 then
   ui.panel(x,top,a,400,'Saved blueprints',function(px,py,pw)
    field(ui,'world:slot',px,py,pw,'Blueprint slot',{'Slot 1','Slot 2','Slot 3','Slot 4','Slot 5'},function()return slot end,function(v)slot=v end)
    btn(ui,'world:save',px,py+72,pw,'Save / overwrite slot',function()bp.save(slot);ui.note('Blueprint saved')end)
    btn(ui,'world:load',px,py+114,pw,'Load slot',function()bp.load(slot);current_page=1;ui.note('Blueprint loaded')end,true)
    btn(ui,'world:remove',px,py+156,pw,'Remove last placement',function()bp.remove();current_page=1 end)
    btn(ui,'world:spawnblueprint',px,py+198,pw,'Spawn / preview blueprint',function()studio.start(bp.items,live_mode==1)end,true)
    btn(ui,'world:clearblueprint',px,py+240,pw,'Cancel preview',studio.cancel)
    btn(ui,'world:confirm2',px,py+282,pw,'Confirm solid placement',studio.confirm,true)
    text(ui,px,py+332,pw,studio.status)
   end)
   ui.panel(rx,top,b,400,'Placement list',function(px,py,pw)
    local pages=math.max(1,math.ceil(#bp.items/5));current_page=math.min(current_page,pages)
    for i=(current_page-1)*5+1,math.min(current_page*5,#bp.items) do local q=bp.items[i];local yy=py+((i-1)%5)*47;text(ui,px,yy+9,pw,i..'. '..q.name,ui.C.white);text(ui,px,yy+27,pw,('%.1f, %.1f, %.1f | yaw %d | parent %d'):format(q.x/10,q.y/10,q.z/10,q.heading,q.parent))end
    btn(ui,'world:prev',px,py+251,95,'Previous',function()current_page=math.max(1,current_page-1)end);btn(ui,'world:next',px+pw-95,py+251,95,'Next',function()current_page=math.min(pages,current_page+1)end);text(ui,px,py+302,pw,#bp.items..' placements | page '..current_page..'/'..pages)
   end)
  elseif t==4 then
   local entries={};for i,v in ipairs(bp.items)do entries[i]=i..'. '..v.name end;edit_pick=math.max(1,math.min(edit_pick,#entries))
   local function load_edit()local q=assert(bp.items[edit_pick],'No placement');edit={q.x,q.y,q.z,q.heading,q.parent}end
   ui.panel(x,top,a,400,'Edit placement',function(px,py,pw)
    field(ui,'world:editpick',px,py,pw,'Placement',#entries>0 and entries or {'Empty'},function()return edit_pick end,function(v)edit_pick=v;if bp.items[v]then load_edit()end end)
    btn(ui,'world:readedit',px,py+66,pw,'Read selected transform',load_edit)
    local hw=(pw-8)/2
    local function edit_field(i,name,xx,yy,scale)
     btn(ui,'world:editval'..i,xx,yy,hw,name..': '..tostring(edit[i]/scale),function()ui.search(tostring(edit[i]/scale),function(q)local n=tonumber(q);if n and math.tointeger(n*scale) and math.abs(n*scale)<=10000 then edit[i]=math.tointeger(n*scale)else ui.note('Invalid transform','warning')end end)end)
    end
    for i,n in ipairs({'X','Y','Z','Yaw'})do edit_field(i,n,px+((i-1)%2)*(hw+8),py+110+((i-1)//2)*42,i==4 and 1 or 10)end
    local parents={'None'};for i=1,edit_pick-1 do parents[#parents+1]='Placement '..i end
    field(ui,'world:editparent',px,py+200,pw,'Parent',parents,function()return math.min(#parents,edit[5]+1)end,function(v)edit[5]=v-1 end)
    btn(ui,'world:applyedit',px,py+270,pw,'Apply transform draft',function()bp.update(edit_pick,table.unpack(edit));ui.note('Placement updated')end,true)
   end)
   ui.panel(rx,top,b,400,'Edit history and exchange',function(px,py,pw)
    btn(ui,'world:duplicate',px,py,pw,'Duplicate selected placement',function()bp.duplicate(edit_pick);edit_pick=#bp.items;load_edit()end)
    btn(ui,'world:delete',px,py+42,pw,'Delete selected placement',function()bp.remove(edit_pick);edit_pick=math.max(1,math.min(edit_pick,#bp.items));if bp.items[edit_pick]then load_edit()end end)
    btn(ui,'world:undo',px,py+84,(pw-8)/2,'Undo',function()bp.undo();if bp.items[edit_pick]then load_edit()end end)
    btn(ui,'world:redo',px+(pw+8)/2,py+84,(pw-8)/2,'Redo',function()bp.redo();if bp.items[edit_pick]then load_edit()end end)
    btn(ui,'world:export',px,py+126,pw,'Export exchange file',function()bp.export();ui.note('Blueprint exchange exported')end)
    btn(ui,'world:import',px,py+168,pw,'Import exchange file',function()bp.import();edit_pick=1;if bp.items[1]then load_edit()end end)
    text(ui,px,py+228,pw,#bp.items..' placements | '..#bp.undo_stack..' undo | '..#bp.redo_stack..' redo')
    btn(ui,'world:previewedit',px,py+262,pw,'Preview updated blueprint',function()studio.start(bp.items,live_mode==1)end,true)
    btn(ui,'world:hideedit',px,py+304,pw,'Cancel preview',studio.cancel)
   end)
  elseif t==5 then
   local entries,refs=studio.entries(live_query);local live_pick=1
   for i,ref in ipairs(refs) do if ref==live_ref then live_pick=i;break end end
   local selected_ref=refs[live_pick];if selected_ref~=live_ref then live_ref=selected_ref;live_info=nil end
   ui.panel(x,top,a,456,'Spawned objects',function(px,py,pw)
    field(ui,'world:livepick',px,py,pw,'Object',#entries>0 and entries or {'Empty'},function()return live_pick end,function(v)live_ref=refs[v];live_info=nil end)
    btn(ui,'world:livedel',px,py+72,pw,'Delete selected object',function()studio.delete(selected_ref)end)
    btn(ui,'world:liveclear',px,py+114,pw,'Delete all / cancel',studio.clear)
    btn(ui,'world:livefreeze',px,py+156,(pw-8)/2,'Freeze',function()studio.edit(selected_ref,'freeze',true)end)
    btn(ui,'world:liveunfreeze',px+(pw+8)/2,py+156,(pw-8)/2,'Unfreeze',function()studio.edit(selected_ref,'freeze',false)end)
    btn(ui,'world:liveopaque',px,py+198,(pw-8)/2,'Opaque',function()studio.edit(selected_ref,'alpha',255)end)
    btn(ui,'world:livetrans',px+(pw+8)/2,py+198,(pw-8)/2,'Translucent',function()studio.edit(selected_ref,'alpha',160)end)
    btn(ui,'world:groupdel',px,py+240,pw,'Delete selected construction',function()studio.delete_group(selected_ref)end)
    btn(ui,'world:confirm5',px,py+282,pw,'Confirm solid placement',studio.confirm,true)
    btn(ui,'world:livesearch',px,py+326,pw,live_query=='' and 'Search ref / model / group' or 'Filter: '..live_query,function()ui.search(live_query,function(v)live_query=v;live_info=nil end)end)
    text(ui,px,py+370,pw,studio.status)
   end)
   ui.panel(rx,top,b,456,'Live transform',function(px,py,pw)
    local hw=(pw-8)/2
    for i,k in ipairs({'x','y','z'})do local axis=k;local yy=py+(i-1)*44;btn(ui,'world:minus'..k,px,yy,hw,k:upper()..' -'..increments[move_step]..'m',function()studio.edit(selected_ref,axis,-increments[move_step])end);btn(ui,'world:plus'..k,px+hw+8,yy,hw,k:upper()..' +'..increments[move_step]..'m',function()studio.edit(selected_ref,axis,increments[move_step])end)end
    btn(ui,'world:liveyaw',px,py+140,pw,'Set heading',function()ui.search('0',function(v)local n=assert(tonumber(v),'Invalid heading');assert(n==n and math.abs(n)<=360,'Heading out of range');studio.edit(selected_ref,'yaw',n)end)end)
    for i,k in ipairs({'pitch','roll'}) do local axis=k;btn(ui,'world:rot'..k,px+(i-1)*(hw+8),py+182,hw,'Set '..k,function()ui.search('0',function(v)local n=assert(tonumber(v),'Invalid rotation');assert(n==n and math.abs(n)<=360,'Rotation out of range');studio.edit(selected_ref,axis,n)end)end)end
    btn(ui,'world:snaplive',px,py+224,hw,'Snap to ground',function()studio.edit(selected_ref,'snap')end)
    local entity=selected_ref and studio.lookup(selected_ref)
    btn(ui,'world:collision',px+hw+8,py+224,hw,entity and entity.solid and 'Collision: ON' or 'Collision: OFF',function()local e=studio.lookup(selected_ref);studio.edit(selected_ref,'collision',not e.solid)end)
    field(ui,'world:movestep',px,py+270,pw,'Movement increment',{'0.1 m','0.5 m','1.0 m'},function()return move_step end,function(v)move_step=v end)
    btn(ui,'world:liveinspect',px,py+338,pw,'Read selected live transform',function()live_info=studio.inspect(selected_ref)end)
   end)
   if live_info and live_info.ref==selected_ref then
    local q,r=live_info.position,live_info.rotation
    text(ui,x,top+472,w,('%s | handle %d | XYZ %.2f %.2f %.2f | rotation %.1f %.1f %.1f'):format(live_info.ref,live_info.h,q.x,q.y,q.z,r.x,r.y,r.z))
   end
  else
   ui.panel(x,top,a,400,'Location snapshot',function(px,py,pw)
    btn(ui,'world:position',px,py,pw,'Read current coordinates',function()local p=N.ped();sample=N.call('ENTITY.GET_ENTITY_COORDS',p,true)end,true)
    if sample then for i,k in ipairs({'x','y','z'})do text(ui,px,py+70+(i-1)*40,pw,k..': '..string.format('%.3f',sample[k]),ui.C.white)end end
   end)
   ui.panel(rx,top,b,400,'World tools',function(px,py,pw)text(ui,px,py+15,pw,'Local previews / solid placements | no networked entities');text(ui,px,py+55,pw,'Parent transforms resolved at spawn; no live attachments.');text(ui,px,py+100,pw,'Deletion verified by entity existence.',ui.C.warn);text(ui,px,py+145,pw,studio.status)end)
  end
  return t==5 and 540 or t==1 and 494 or 448
 end
 return render,studio
end
function M.extras(S,ui,root)
 local t=1;local ledger=require('auroraui_enhanced.workspace.ledger').new(root);local ledger_names=require('auroraui_enhanced.workspace.ledger').names;local ledger_b,ledger_k,ledger_amount,ledger_page=1,1,'0',1;local reports;local err;local page=1;local report_pick=1;local van;local tracked={};local group=1;local count=1;local IO=require('auroraui_enhanced.profile_io');local A=require('auroraui_enhanced.heists.runtime_api')
 local names={'Playing cards','Action figures','Signal jammers','Movie props','LD Organics','Other'};local totals={54,100,50,10,100,100};local nums={};for i=0,100 do nums[#nums+1]=tostring(i)end
 return function(x,y,w)
  if S.route and S.route.group=="extras" then t=S.route.index;S.route=nil end
  tabs(S,ui,'extras:tab',x,y,w,{'Business records','Gun Van','Collectibles','Ledger'},t,function(v)t=v end);local top=y+42;local a,b=split(w);local rx=x+a+12
  if t==1 then
   ui.panel(x,top,a,400,'Owned business snapshot',function(px,py,pw)
    btn(ui,'extras:report',px,py,pw,'Refresh owned properties',function() reports,err=require('auroraui_enhanced.business_reports').snapshot();page=1;report_pick=1;assert(reports,err or 'Report unavailable')end,true)
    local cards=reports and reports.cards or {};local names={};for i,d in ipairs(cards)do names[i]=tostring(d.name or d.title or 'Property')..' | '..tostring(d.category or '')end
    report_pick=math.max(1,math.min(report_pick,#cards));field(ui,'extras:property',px,py+48,pw,'Owned property',#names>0 and names or {'No snapshot'},function()return report_pick end,function(v)report_pick=v end)
    local d=cards[report_pick];local function value(v)return v==nil and '--' or tostring(v)end
    if d then
      text(ui,px,py+130,pw,'Stock: '..value(d.stock)..' / '..value(d.cap),ui.C.white)
      text(ui,px,py+162,pw,'Supplies: '..value(d.supplies));text(ui,px,py+194,pw,'Estimated value: '..(type(d.value)=='number' and ('$'..math.floor(d.value)) or '--'))
      text(ui,px,py+226,pw,'Setup: '..value(d.setup));text(ui,px,py+258,pw,'Capacity and value reflect available report fields.')
    end
    text(ui,px,py+305,pw,#cards..' owned records | '..(reports and reports.unknown or 0)..' unknown')
   end)
   ui.panel(rx,top,b,400,'Money Fronts heat',function(px,py,pw)
    local heat=S.expansion_heat or {};for i,n in ipairs({'Hands On Car Wash','Smoke on the Water','Higgins Helitours'})do text(ui,px,py+20+(i-1)*48,pw,n..': '..(heat[i] and heat[i]..'%' or '--'))end
    btn(ui,'extras:heat',px,py+168,pw,'Read heat values',function()A.ready(false);local slot=A.getstat('MPPLY_LAST_MP_CHAR');assert(slot==0 or slot==1,'Character unavailable');local out={};for i=1,3 do local v=STATS.GET_PACKED_STAT_INT(24923+i,slot);assert(math.tointeger(v) and v>=0 and v<=100,'Heat unavailable');out[i]=v end;assert(A.getstat('MPPLY_LAST_MP_CHAR')==slot,'Character changed');S.expansion_heat=out end,true)
    text(ui,px,py+232,pw,'Read-only. Values do not establish property ownership.')
   end)
  elseif t==2 then
   ui.panel(x,top,a,400,'Gun Van',function(px,py,pw)
    btn(ui,'extras:van',px,py,pw,'Read visible Gun Van blip',function()van=nil;local b=N.call('HUD.GET_FIRST_BLIP_INFO_ID',844);assert(N.call('HUD.DOES_BLIP_EXIST',b)==true,'Gun Van blip not visible');van=N.call('HUD.GET_BLIP_COORDS',b)end,true)
    if van then for i,k in ipairs({'x','y','z'})do text(ui,px,py+60+(i-1)*35,pw,k..': '..string.format('%.2f',van[k]))end;btn(ui,'extras:waypoint',px,py+178,pw,'Set waypoint to sampled position',function()N.call('HUD.SET_NEW_WAYPOINT',van.x,van.y)end) end
   end)
   ui.panel(rx,top,b,400,'Map information',function(px,py,pw)text(ui,px,py+20,pw,'Uses the existing visible game map marker.');text(ui,px,py+60,pw,'Does not unlock, move or expose hidden entities.');text(ui,px,py+100,pw,'Refresh the snapshot before setting a waypoint.')end)
  elseif t==4 then
   ui.panel(x,top,a,400,'Business income and expenses',function(px,py,pw)
    field(ui,'ledger:business',px,py,pw,'Business',ledger_names,function()return ledger_b end,function(v)ledger_b=v;ledger_page=1 end)
    field(ui,'ledger:kind',px,py+64,pw,'Record type',{'Income','Expense'},function()return ledger_k end,function(v)ledger_k=v end)
    btn(ui,'ledger:amount',px,py+130,pw,'Amount: $'..ledger_amount,function()ui.search(ledger_amount,function(q)if q:match('^%d+$')and tonumber(q)<=100000000 then ledger_amount=q else ui.note('Invalid amount','warning')end end)end)
    btn(ui,'ledger:add',px,py+172,pw,'Record transaction',function()ledger.record(ledger_b,tonumber(ledger_amount),ledger_k);ui.note('Record saved')end,true)
    btn(ui,'ledger:estimate',px,py+214,pw,'Set manual production ETA (minutes)',function()ui.search(tostring(ledger.estimates[ledger_b] or 0),function(q)safe(ui,function()ledger.estimate(ledger_b,tonumber(q))end)()end)end)
    text(ui,px,py+271,pw,'Manual estimate: '..tostring(ledger.estimates[ledger_b] or '--')..' minutes')
    text(ui,px,py+304,pw,'Manual records only; no account stat changes.')
   end)
   ui.panel(rx,top,b,400,'Earnings summary',function(px,py,pw)
    local income,cost,count=ledger.total(ledger_b);text(ui,px,py+10,pw,ledger_names[ledger_b],ui.C.white)
    text(ui,px,py+42,pw,'Income: $'..income);text(ui,px,py+76,pw,'Expenses: $'..cost);text(ui,px,py+110,pw,'Net: $'..(income-cost),ui.C.white)
    text(ui,px,py+146,pw,count..' selected | '..#ledger.items..' total records')
    local i,c=ledger.total();text(ui,px,py+180,pw,'All businesses net: $'..(i-c))
    btn(ui,'ledger:export',px,py+210,pw,'Export CSV',function()ledger.export();ui.note('Ledger exported')end)
    local history={};for j=#ledger.items,1,-1 do local v=ledger.items[j];if v.business==ledger_b then history[#history+1]=(v.kind==1 and 'Income $' or 'Expense $')..v.amount end end
    ledger_page=math.max(1,math.min(ledger_page,#history));field(ui,'ledger:history',px,py+255,pw,'Transaction history (newest first)',#history>0 and history or {'No records'},function()return ledger_page end,function(v)ledger_page=v end)
    if ledger.error then text(ui,px,py+325,pw,'Ledger load error; check saved file.',ui.C.warn)end
   end)
  else
   ui.panel(x,top,a,400,'Manual collectible tracker',function(px,py,pw)
    field(ui,'extras:group',px,py,pw,'Category',names,function()return group end,function(v)group=v;count=(tracked[v] or 0)+1 end)
    local options={};for i=0,totals[group]do options[#options+1]=tostring(i)end
    field(ui,'extras:count',px,py+66,pw,'Collected',options,function()return count end,function(v)count=v;tracked[group]=v-1 end)
    btn(ui,'extras:save',px,py+141,pw,'Save tracker',function()local d={};for i=1,#names do d['c'..i]=tracked[i] or 0 end;IO.write(root..'/collectible_tracker.txt',IO.encode('AURORA_COLLECTIBLES_1',d));ui.note('Tracker saved')end)
    btn(ui,'extras:load',px,py+183,pw,'Load tracker',function()local d=IO.decode(IO.read(root..'/collectible_tracker.txt'),'AURORA_COLLECTIBLES_1');local temp={};for i=1,#names do local n=d['c'..i];assert(math.tointeger(n) and n>=0 and n<=totals[i],'Invalid tracker');temp[i]=n end;tracked=temp;count=tracked[group]+1 end)
    text(ui,px,py+245,pw,'Manual entries only; does not change account progress.')
   end)
   ui.panel(rx,top,b,400,'Collection progress',function(px,py,pw)for i,n in ipairs(names)do text(ui,px,py+20+(i-1)*46,pw,n..': '..(tracked[i] or 0)..' / '..totals[i],ui.C.white)end end)
  end
  return 448
 end
end
return M
