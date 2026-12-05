local R=require('auroraui_enhanced.vehicles.runtime')
local catalog=require('auroraui_enhanced.vehicles.catalog').spawn_catalog
local designs=require('auroraui_enhanced.pages.vehicle_designs')
return function(S,ui,root)
 local r=R.new(ui.note); local Advanced=require('auroraui_enhanced.vehicles.advanced'); r.speed=Advanced.speed; local live=Advanced.new(root); local paints=require('auroraui_enhanced.vehicles.paints'); local design=designs(S,ui,root)
 local panel,dropdown,button,label,toggle,C=ui.panel,ui.dropdown,ui.button,ui.label,ui.toggle,ui.C
 local tabs={'Spawner','Tuning','Personal Vehicle','Information','Speedometer','Presets','Driving','Body controls'}; local main=1; local drive_page=require('auroraui_enhanced.expansion.pages').driving(S,ui,r)
 local tuning_tabs={'Performance','Bodywork & wheels','Paint & glass','Paint library','Lighting','Extras & finish'}; local tuning_pages={10,3,2,7,4,8}; local tuning=1
 local presets={'Live tuning','Saved designs'}; local preset=1
 local performance={{11,'Engine'},{12,'Brakes'},{13,'Transmission'},{15,'Suspension'},{16,'Armour'}}; local perf_cache={}
 local function reset_selection() S.popup=nil; S.scroll=0; S.focus=nil end
 local classes={'Compacts','Sedans','SUVs','Coupes','Muscle','Sports Classics','Sports','Super','Motorcycles','Off-road','Industrial','Utility','Vans','Cycles','Boats','Helicopters','Planes','Service','Emergency','Military','Commercial','Trains','Open Wheel'}
 local groups,category_names={},{}; for _,a in ipairs(catalog) do if a[4]~=21 then local k=a[4]+1; groups[k]=groups[k] or {}; groups[k][#groups[k]+1]=a end end
 local ids={}; for i,name in ipairs(classes) do if groups[i] then ids[#ids+1]=i; category_names[#category_names+1]=name end end
 local category,choice,dist,browse,make=1,1,2,1,1; local makers,maker_names={},{}; for _,a in ipairs(catalog) do if a[4]~=21 then local k=a[3]; if not makers[k] then makers[k]={}; maker_names[#maker_names+1]=k end; makers[k][#makers[k]+1]=a end end; table.sort(maker_names); local distances={8,10,14,20,30}
 local paint_names={'Black','White','Silver','Red','Pink','Purple','Blue','Cyan','Green','Yellow','Orange'}; local colors={{8,8,8},{240,240,240},{155,160,170},{200,15,30},{255,65,145},{125,45,200},{35,85,230},{0,210,230},{30,180,80},{255,205,20},{240,100,15}}
 local paint,tint,wheel,modslot,modindex,xenon,neon=1,1,1,1,1,1,1
 local tints={'None','Pure black','Dark smoke','Light smoke','Stock','Limo','Green'}; local wheels={'Sport','Muscle','Lowrider','SUV','Off-road','Tuner','Bike','High end','Benny original','Benny bespoke','Open wheel','Street','Track'}
 local slots={{23,'Front wheels'},{24,'Rear wheels'},{0,'Spoiler'},{1,'Front bumper'},{2,'Rear bumper'},{3,'Side skirts'},{4,'Exhaust'},{5,'Frame'},{6,'Grille'},{7,'Hood'},{8,'Left fender'},{9,'Right fender'},{10,'Roof'},{11,'Engine'},{12,'Brakes'},{13,'Transmission'},{15,'Suspension'},{16,'Armour'},{14,'Horn'},{25,'Plate holder'},{26,'Vanity plate'},{27,'Trim'},{28,'Ornaments'},{29,'Dashboard'},{30,'Dials'},{31,'Door speakers'},{32,'Seats'},{33,'Steering wheel'},{34,'Shifter'},{35,'Plaques'},{36,'Speakers'},{37,'Trunk'},{38,'Hydraulics'},{39,'Engine block'},{40,'Air filter'},{41,'Struts'},{42,'Arch cover'},{43,'Aerials'},{44,'Trim'},{45,'Tank'},{46,'Windows'},{47,'Door'},{48,'Livery'},{49,'Light bar'}}; local sn={}; local body={}; for _,a in ipairs(slots) do if a[1]~=11 and a[1]~=12 and a[1]~=13 and a[1]~=15 and a[1]~=16 then body[#body+1]=a; sn[#sn+1]=a[2] end end; slots=body
 local xenons={'Stock','White','Blue','Electric blue','Mint green','Lime green','Yellow','Golden shower','Orange','Red','Pony pink','Hot pink','Purple','Blacklight'}
 local snapshot; local count=nil; local modnames; local parts_key; local parts_error; local selected_parts={}; local selected_slot_names={}; local active_part; local parts_loaded=false; local livery_cache; local livery_key
 local manufacturer=1; local shade=1; local paint_choice=1; local paint_group={'All manufacturers'}; local pg={}; local known={}; for _,a in ipairs(paints) do if not known[a[2]] then known[a[2]]=true; paint_group[#paint_group+1]=a[2] end end; table.sort(paint_group,function(a,b) if a=='All manufacturers' then return b~='All manufacturers' elseif b=='All manufacturers' then return false else return a<b end end)
 local shades={'All shades'}; local shade_set={}; for _,a in ipairs(paints) do shade_set[a[3]]=true end; local shade_keys={}; for k in pairs(shade_set) do shade_keys[#shade_keys+1]=k end; table.sort(shade_keys); for _,k in ipairs(shade_keys) do shades[#shades+1]=k end
 local red,green,blue=1,1,1; local extra,pearl,wheelcolour,livery,live_slot,finish,basepaint=1,1,1,1,1,1,1; local finish_names={'Normal','Metallic','Pearlescent','Matte','Metal','Chrome'}; local values={}; for i=0,255 do values[#values+1]=tostring(i) end; local indexed={}; for i=0,159 do indexed[#indexed+1]=tostring(i) end; local live_slots={}; for i=1,8 do live_slots[i]='Tuning slot '..i end

 local function field(id,x,y,w,title,items,get,set) label(x,y+9,title,15,C.muted,false,w); dropdown('vehicle:'..id,x,y+20,w,items,get,set) end
 local function apply(v,name,...) local args={...}; if r.run(function() R.apply(v,name,table.unpack(args)) end) then ui.note('Vehicle option applied') end end
 local Parts=require('auroraui_enhanced.vehicles.parts')
 local function invalidate_parts()
  parts_key=nil; parts_loaded=false; parts_error=nil; count=nil; perf_cache={}; active_part=nil; S.popup=nil
 end
 local function ensure_parts(v)
  local wt=R.get(v,'GET_VEHICLE_WHEEL_TYPE'); local key=tostring(v)..':'..tostring(wt)
  if key==parts_key then return end
  local oldslot=active_part and active_part.slot; invalidate_parts(); parts_key=key
  if math.tointeger(wt) and wt>=0 and wt<#wheels then wheel=wt+1 end
  local ok,data=pcall(Parts.scan,v,slots,performance)
  if not ok then parts_error=tostring(data); return end
  selected_parts=data.body; selected_slot_names={}; modslot=1
  for i,a in ipairs(selected_parts) do selected_slot_names[i]=a.name; if a.slot==oldslot then modslot=i end end
  perf_cache=data.performance; parts_loaded=true
 end
 local function refresh_mod(v)
  local part=selected_parts[modslot]; if not part then count=nil; active_part=nil; return end
  if active_part==part then return end
  active_part=part; local ok,data=pcall(Parts.options,v,part); if not ok then parts_error=tostring(data); count=nil; return end
   count=part.count; modnames=data.items; modindex=data.selected
 end
 local door,window,lights=1,1,1
 local function render(x,y,w)
  if S.route then local d=S.route;if d.group=="vehicle" then main=d.index;S.route=nil;reset_selection();invalidate_parts() elseif d.group=="tuning" then main=2;tuning=d.index;S.route=nil;reset_selection();invalidate_parts() elseif d.group=="drive" then main=7;reset_selection() end end
  local bw=(w-6*(#tabs-1))/#tabs; for i,name in ipairs(tabs) do local k=i; button('vehicle:tab'..i,x+(i-1)*(bw+6),y,bw,36,name,function() main=k; reset_selection(); invalidate_parts() end,main==i) end
  if main==8 then
   local ok,v=pcall(R.current); if not ok then panel(x,y+48,w,180,"Current vehicle required",function(px,py,pw)label(px,py+18,"Enter driver seat",18,C.white,false,pw)end);return 536 end
   local lw=(w-12)/2; local rx=x+lw+12;local yy=y+48
   panel(x,yy,lw,400,"Doors & windows",function(px,py,pw)
    field("door",px,py,pw,"Door",{"Front left","Front right","Rear left","Rear right","Bonnet","Boot"},function()return door end,function(k)door=k end)
    local function door_action(open) r.run(function() assert(R.get(v,"GET_IS_DOOR_VALID",door-1)==true,"Door unavailable"); if open then R.apply(v,"SET_VEHICLE_DOOR_OPEN",door-1,false,false) else R.apply(v,"SET_VEHICLE_DOOR_SHUT",door-1,false) end end)end
    local bw=(pw-8)/2;button("vehicle:dooropen",px,py+66,bw,36,"Open door",function()door_action(true)end);button("vehicle:doorshut",px+bw+8,py+66,bw,36,"Close door",function()door_action(false)end)
    field("window",px,py+114,pw,"Window",{"Front left","Front right","Rear left","Rear right"},function()return window end,function(k)window=k end)
    button("vehicle:windowdown",px,py+180,bw,36,"Lower window",function()apply(v,"ROLL_DOWN_WINDOW",window-1)end);button("vehicle:windowup",px+bw+8,py+180,bw,36,"Raise window",function()apply(v,"ROLL_UP_WINDOW",window-1)end)
    button("vehicle:fixwindow",px,py+222,pw,36,"Repair selected window",function()apply(v,"FIX_VEHICLE_WINDOW",window-1)end)
   end)
   panel(rx,yy,lw,400,"Condition & lights",function(px,py,pw)
    local actions={{"Repair engine","SET_VEHICLE_ENGINE_HEALTH",1000.0},{"Repair body health","SET_VEHICLE_BODY_HEALTH",1000.0},{"Repair fuel tank","SET_VEHICLE_PETROL_TANK_HEALTH",1000.0},{"Repair deformation","SET_VEHICLE_DEFORMATION_FIXED"},{"Set on ground","SET_VEHICLE_ON_GROUND_PROPERLY",5.0}}
    for i,t in ipairs(actions)do local item=t;button("vehicle:condition"..i,px,py+(i-1)*40,pw,34,item[1],function()apply(v,item[2],table.unpack(item,3))end)end
    field("lightsmode",px,py+206,pw,"Lights mode",{"Automatic","Off","On"},function()return lights end,function(k)lights=k end)
    button("vehicle:lightsmodeapply",px,py+270,pw,36,"Apply lights",function()apply(v,"SET_VEHICLE_LIGHTS",lights-1)end)
   end);return 536
  end
  if main==7 then drive_page(x,y+48,w); return 536 end
  local tab=main==1 and 1 or main==2 and tuning_pages[tuning] or main==3 and 11 or main==4 and 6 or main==5 and 12 or (preset==1 and 9 or 5)
  local yy=y+48; local left=(w-12)*.55; local right=w-left-12
  if main==2 then
   local sw=(w-30)/6; for i,name in ipairs(tuning_tabs) do local k=i; button('vehicle:tuningtab'..i,x+(i-1)*(sw+6),yy,sw,34,name,function() tuning=k; reset_selection(); invalidate_parts() end,tuning==i) end
   yy=yy+42
   local h=(w-8)/2
   button('vehicle:initkit',x,yy,h,34,'Initialize Mod Kit',function() if r.run(function() R.init_mod_kit(R.current()) end) then invalidate_parts(); ui.note('Mod kit ready','success') end end)
   button('vehicle:maxupgrades',x+h+8,yy,h,34,'Apply Max Upgrades',function() if r.run(function() Advanced.upgrade(R.current()) end) then invalidate_parts(); ui.note('Performance upgrades applied','success') end end,true)
   yy=yy+42
  elseif main==6 then
   local sw=(w-6)/2; for i,name in ipairs(presets) do local k=i; button('vehicle:presetstab'..i,x+(i-1)*(sw+6),yy,sw,34,name,function() preset=k; reset_selection() end,preset==i) end
   yy=yy+42
  end
  if tab==5 then design(x,yy,w); return 536 end
  if tab==12 then
   local scales={.40,.50,.60,.68,.75,.85,1.0}; local scale_names={'40%','50%','60%','68% (default)','75%','85%','100%'}
   local alphas={100,120,140,160,180,200,220,240}; local alpha_names={'39%','47%','55%','63%','71% (default)','78%','86%','94%'}
   local function index(t,v,default) for i,n in ipairs(t) do if n==v then return i end end; return default end
   panel(x,yy,left,390,'HUD speedometer',function(px,py,pw)
    toggle('vehicle:speedometer',px,py,pw,'HUD speedometer',function() return r.speedometer==true end,function(a) r.speedometer=a end)
    field('gaugeposition',px,py+47,pw,'Gauge position',{'Bottom right','Bottom left','Top right'},function() return r.gauge_position or 1 end,function(a) r.gauge_position=a end)
    field('gaugeunit',px,py+111,pw,'Primary unit',{'MPH','KM/H','M/S'},function() return r.gauge_unit or 1 end,function(a) r.gauge_unit=a end)
    field('gaugesize',px,py+175,pw,'Gauge size',scale_names,function() return index(scales,r.gauge_scale,4) end,function(a) r.gauge_scale=scales[a] end)
    field('gaugeopacity',px,py+239,pw,'Background opacity',alpha_names,function() return index(alphas,r.gauge_alpha,5) end,function(a) r.gauge_alpha=alphas[a] end)
   end)
   panel(x+left+12,yy,right,390,'Display settings',function(px,py,pw)
    label(px,py+15,'Gauge appears while driving with UI closed.',17,C.white,false,pw)
    label(px,py+54,'Position, scale and opacity can be set on foot.',15,C.muted,false,pw)
    label(px,py+94,'Original v3.41 visuals are the defaults.',15,C.dim,false,pw)
    button('vehicle:gaugereset',px,py+126,pw,36,'Reset display defaults',function() r.gauge_position=1;r.gauge_unit=1;r.gauge_scale=.68;r.gauge_alpha=180;ui.note('Speedometer display reset') end)
    label(px,py+197,'Changes are session-local.',15,C.muted,false,pw)
   end)
   return 536
  end
  if tab==11 then
   panel(x,yy,w,220,'Personal vehicle',function(px,py,pw)
    label(px,py+18,'Bring your active personal vehicle nearby.',18,C.white,false,pw)
    button('vehicle:personal',px,py+58,pw,38,'Bring active personal vehicle',function() if r.run(Advanced.personal) then ui.note('Personal vehicle moved nearby','success') end end,true)
    label(px,py+121,'Uses the existing active-vehicle and control checks.',15,C.muted,false,pw)
    label(px,py+154,'Insurance: use Loss/Theft Prevention at Los Santos Customs.',15,C.muted,false,pw)
   end)
   return 536
  end
  if tab==1 then
   local items=browse==1 and groups[ids[category]] or browse==2 and makers[maker_names[make]] or r.recent; local names={}; for i,a in ipairs(items) do names[i]=a[2]..' ('..a[1]..')' end; if #names==0 then names[1]='No recent spawns' end; choice=math.max(1,math.min(choice,#names))
   panel(x,yy,left,390,'Local vehicle spawner',function(px,py,pw)
    dropdown('vehicle:browse',px,py,pw,{'By class','By manufacturer','Recently spawned'},function() return browse end,function(v) browse=v; choice=1 end)
    if browse==1 then dropdown('vehicle:class',px,py+44,pw,category_names,function() return category end,function(v) category=v; choice=1 end) elseif browse==2 then dropdown('vehicle:maker',px,py+44,pw,maker_names,function() return make end,function(v) make=v; choice=1 end) end
    field('model',px,py+92,pw,'Model',names,function() return choice end,function(v) choice=v end)
    field('distance',px,py+158,pw,'Spawn distance',{'8 m','10 m','14 m','20 m','30 m'},function() return dist end,function(v) dist=v; r.distance=distances[v] end)
    toggle('vehicle:enter',px,py+220,pw,'Enter after spawn',function() return r.enter end,function(v) r.enter=v end)
    button('vehicle:spawn',px,py+264,pw,38,'Spawn locally',function() if items[choice] then r.request(items[choice]) end end,true)
   end)
   panel(x+left+12,yy,right,390,'Model details',function(px,py,pw)
    local a=items[choice]; label(px,py+14,a and a[2] or 'None',20,C.white,false,pw); label(px,py+48,a and a[3] or 'Spawn a model first',16,C.muted,false,pw); label(px,py+82,r.status,16,C.pink,false,pw)
    button('vehicle:cancelspawn',px,py+125,pw,38,'Cancel loading',function() r.cancel(false) end)
    label(px,py+190,'Local entity only. Use a clear area.',15,C.muted,false,pw); label(px,py+224,'Trains excluded from local spawning.',15,C.muted,false,pw)

   end)
   return 536
  end
  local ok,v=pcall(R.current)
  if not ok then snapshot=nil; invalidate_parts(); panel(x,yy,w,200,'Current vehicle required',function(px,py,pw) label(px,py+20,'Enter the driver seat to customise a vehicle.',19,C.white,false,pw) end); return 536 end
  if snapshot~=v then snapshot=v; invalidate_parts(); livery_key=nil; modindex=1 end
  if tab==10 or tab==3 then ensure_parts(v) end
  if tab==10 then
   panel(x,yy,left,390,'Individual performance upgrades',function(px,py,pw)
    label(px,py+15,parts_loaded and 'Upgrades loaded automatically' or 'Parts unavailable - retry mod kit',15,C.muted,false,pw)
    for i,pair in ipairs(performance) do
     local slot,name=pair[1],pair[2]; local py2=py+44+(i-1)*54; local d=perf_cache[slot]; label(px,py2+16,name,15,C.muted,false,112)
     if d then
      local bw=math.min(88,pw*.22); dropdown('vehicle:perf'..slot,px+116,py2,pw-116-bw-6,d.items,function() return d.selected end,function(a) d.selected=a end)
      button('vehicle:applyperf'..slot,px+pw-bw,py2,bw,36,'Apply',function() if r.run(function() R.mod(v,slot,d.selected-2) end) then ui.note(name..' applied','success') end end,true)
     else label(px+116,py2+16,'Not available',15,C.muted,false,pw-116) end
    end
   end)
   panel(x+left+12,yy,right,390,'Performance options',function(px,py,pw)
    toggle('vehicle:turbo',px,py,pw,'Turbo',function() return R.get(v,'IS_TOGGLE_MOD_ON',18)==true end,function(a) r.run(function() R.toggle(v,18,a) end) end)
    label(px,py+65,'Max upgrades installs the highest available',15,C.muted,false,pw)
    label(px,py+90,'performance mods and enables turbo.',15,C.muted,false,pw)
    label(px,py+138,'Cosmetic modifications are unchanged.',15,C.muted,false,pw)
   end)
  elseif tab==2 then
   panel(x,yy,left,390,'Paint & glass',function(px,py,pw)
    field('paint',px,py,pw,'Custom RGB colour',paint_names,function() return paint end,function(a) paint=a end)
    if ui.fill then ui.fill(px+pw-40,py+3,36,14,colors[paint]) end
    local half=(pw-8)/2; button('vehicle:primary',px,py+70,half,38,'Apply primary',function() apply(v,'SET_VEHICLE_CUSTOM_PRIMARY_COLOUR',table.unpack(colors[paint])) end,true)
    button('vehicle:secondary',px+half+8,py+70,half,38,'Apply secondary',function() apply(v,'SET_VEHICLE_CUSTOM_SECONDARY_COLOUR',table.unpack(colors[paint])) end)
    field('tint',px,py+128,pw,'Window tint',tints,function() return tint end,function(a) tint=a end)
    button('vehicle:applytint',px,py+198,pw,38,'Apply tint',function() apply(v,'SET_VEHICLE_WINDOW_TINT',tint-1) end,true)
   end)
   panel(x+left+12,yy,right,390,'Current vehicle',function(px,py,pw)
    label(px,py+15,'Window tint: '..tostring(R.get(v,'GET_VEHICLE_WINDOW_TINT') or 'Unavailable'),17,C.white,false,pw)
    button('vehicle:clearprimary',px,py+66,pw,38,'Clear custom primary',function() apply(v,'CLEAR_VEHICLE_CUSTOM_PRIMARY_COLOUR') end)
    button('vehicle:clearsecondary',px,py+114,pw,38,'Clear custom secondary',function() apply(v,'CLEAR_VEHICLE_CUSTOM_SECONDARY_COLOUR') end)
    label(px,py+183,'RGB does not change paint finish.',15,C.muted,false,pw)
   end)
  elseif tab==3 then
   panel(x,yy,left,390,'Wheels & modifications',function(px,py,pw)
    field('wheel',px,py,pw,'Wheel category',wheels,function() return wheel end,function(a) wheel=a end)
    button('vehicle:applywheel',px,py+70,pw,34,'Apply wheel category',function() if r.run(function() R.apply(v,'SET_VEHICLE_WHEEL_TYPE',wheel-1) end) then invalidate_parts(); ui.note('Wheel category applied','success') end end)
    if parts_loaded and #selected_parts>0 then
     field('modslot',px,py+116,pw,'Available modification slots',selected_slot_names,function() return modslot end,function(a) modslot=a; count=nil; active_part=nil; modindex=1 end)
     refresh_mod(v)
     if count and active_part then
      local part=active_part
      field('modindex',px,py+182,pw,'Available parts ('..count..')',modnames,function() return modindex end,function(a) modindex=a end)
      button('vehicle:applymod',px,py+252,pw,38,'Apply selected part',function() if r.run(function() R.mod(v,part.slot,modindex-2) end) then ui.note('Modification applied','success') end end,true)
     else label(px,py+204,'Part labels unavailable',15,C.warn,false,pw) end
    elseif parts_error then label(px,py+146,'Unable to load parts. Initialize Mod Kit to retry.',15,C.warn,false,pw)
    else label(px,py+146,'No supported bodywork modifications',15,C.muted,false,pw) end

   end)
   panel(x+left+12,yy,right,390,'Wheels & tyres',function(px,py,pw)
    label(px,py+65,'Current wheel type: '..(wheels[(math.tointeger(R.get(v,'GET_VEHICLE_WHEEL_TYPE')) or -1)+1] or 'Unavailable'),16,C.white,false,pw)
    toggle('vehicle:tyres',px,py+104,pw,'Bullet-resistant tyres',function() return R.get(v,'GET_VEHICLE_TYRES_CAN_BURST')==false end,function(a) apply(v,'SET_VEHICLE_TYRES_CAN_BURST',not a) end)
    toggle('vehicle:smoke',px,py+154,pw,'Tyre smoke',function() return R.get(v,'IS_TOGGLE_MOD_ON',20)==true end,function(a) r.run(function() R.toggle(v,20,a) end) end)
    label(px,py+218,'Tyre smoke colour is in Paint library.',15,C.muted,false,pw)
   end)
  elseif tab==4 then
   panel(x,yy,left,390,'Headlights',function(px,py,pw)
    toggle('vehicle:xenon',px,py,pw,'Xenon headlights',function() return R.get(v,'IS_TOGGLE_MOD_ON',22)==true end,function(a) r.run(function() R.toggle(v,22,a) end) end)
    field('xenoncolour',px,py+50,pw,'Xenon colour',xenons,function() return xenon end,function(a) xenon=a end)
    button('vehicle:applyxenon',px,py+122,pw,38,'Apply xenon colour',function() apply(v,'SET_VEHICLE_XENON_LIGHT_COLOR_INDEX',xenon-2) end,true)
   end)
   panel(x+left+12,yy,right,390,'Neon lighting',function(px,py,pw)
    for i,n in ipairs({'Left','Right','Front','Rear'}) do local k=i-1; toggle('vehicle:neon'..k,px,py+(i-1)*38,pw,n,function() return R.get(v,'IS_VEHICLE_NEON_LIGHT_ENABLED',k)==true end,function(a) apply(v,'SET_VEHICLE_NEON_LIGHT_ENABLED',k,a) end) end
    field('neoncolour',px,py+164,pw,'Neon colour',paint_names,function() return neon end,function(a) neon=a end)
    button('vehicle:applyneon',px,py+236,pw,38,'Apply neon colour',function() apply(v,'SET_VEHICLE_NEON_LIGHTS_COLOR',table.unpack(colors[neon])) end,true)
   end)
  elseif tab==6 then
   panel(x,yy,left,390,'Current vehicle information',function(px,py,pw)
    local ok,d=pcall(Advanced.report,v); if not ok then label(px,py+15,'Vehicle unavailable',16,C.warn,false,pw); return end
    label(px,py+14,'Model: '..tostring(d.model),17,C.white,false,pw)
    label(px,py+55,type(d.speed)=='number' and string.format('Speed: %.0f km/h / %.0f mph',d.speed*3.6,d.speed*2.23694) or 'Speed unavailable',19,C.white,false,pw)
    label(px,py+100,'Engine: '..tostring(d.engine or 'Unavailable'),17,C.muted,false,pw)
    label(px,py+142,'Body: '..tostring(d.body or 'Unavailable'),17,C.muted,false,pw)
    label(px,py+184,type(d.max)=='number' and string.format('Estimated top speed: %.0f km/h',d.max*3.6) or 'Top speed unavailable',15,C.muted,false,pw)
   end)
   panel(x+left+12,yy,right,390,'Maintenance',function(px,py,pw)
    button('vehicle:repair',px,py,pw,38,'Repair current vehicle',function() apply(v,'SET_VEHICLE_FIXED') end,true)
    button('vehicle:engine',px,py+48,pw,38,'Start engine',function() apply(v,'SET_VEHICLE_ENGINE_ON',true,true,false) end)
    button('vehicle:upgrade',px,py+96,pw,38,'Apply Max Upgrades',function() if r.run(function() Advanced.upgrade(v) end) then ui.note('Performance upgrades applied','success') end end)
    button('vehicle:engineoff',px,py+144,pw,36,'Stop engine',function() apply(v,'SET_VEHICLE_ENGINE_ON',false,true,true) end)
    button('vehicle:clean',px,py+186,pw,36,'Wash vehicle',function() apply(v,'SET_VEHICLE_DIRT_LEVEL',0.0) end)
    button('vehicle:dirty',px,py+228,pw,36,'Dirty vehicle',function() apply(v,'SET_VEHICLE_DIRT_LEVEL',15.0) end)
    button('vehicle:gaugegoto',px,py+270,pw,36,'Speedometer settings',function() main=5;reset_selection() end)
   end)
  elseif tab==7 then
   panel(x,yy,left,390,'Manufacturer paint library',function(px,py,pw)
    local items,names={},{}; for _,a in ipairs(paints) do if (manufacturer==1 or a[2]==paint_group[manufacturer]) and (shade==1 or a[3]==shades[shade]) then items[#items+1]=a; names[#names+1]=a[1] end end; paint_choice=math.max(1,math.min(paint_choice,#items)); if #names==0 then names[1]='No matching colours' end
    field('manufacturer',px,py,pw,'Manufacturer',paint_group,function() return manufacturer end,function(a) manufacturer=a; paint_choice=1 end)
    field('shade',px,py+64,pw,'Shade',shades,function() return shade end,function(a) shade=a; paint_choice=1 end)
    field('librarycolour',px,py+128,pw,'Paint colour',names,function() return paint_choice end,function(a) paint_choice=a end)
    local function use(name) local a=items[paint_choice]; if a then apply(v,name,a[4],a[5],a[6]) else ui.note('No matching paint','warning') end end
    button('vehicle:libraryprimary',px,py+194,pw,36,'Apply primary paint',function() use('SET_VEHICLE_CUSTOM_PRIMARY_COLOUR') end,true)
    button('vehicle:librarysecondary',px,py+236,pw,36,'Apply secondary paint',function() use('SET_VEHICLE_CUSTOM_SECONDARY_COLOUR') end)
    local a=items[paint_choice]; if a then if ui.fill then ui.fill(px,py+286,35,24,{a[4],a[5],a[6]}) end; label(px+45,py+298,string.format('#%02X%02X%02X  /  %s',a[4],a[5],a[6],a[3]),15,C.muted,false,pw-45) end
   end)
   panel(x+left+12,yy,right,390,'Custom RGB',function(px,py,pw)
    field('red',px,py,pw,'Red',values,function() return red end,function(a) red=a end)
    field('green',px,py+64,pw,'Green',values,function() return green end,function(a) green=a end)
    field('blue',px,py+128,pw,'Blue',values,function() return blue end,function(a) blue=a end)
    local function rgb(name) apply(v,name,red-1,green-1,blue-1) end
    if ui.fill then ui.fill(px+pw-40,py+4,36,14,{red-1,green-1,blue-1}) end
    button('vehicle:rgbprimary',px,py+194,pw,30,'Apply primary',function() rgb('SET_VEHICLE_CUSTOM_PRIMARY_COLOUR') end)
    button('vehicle:rgbsecondary',px,py+230,pw,30,'Apply secondary',function() rgb('SET_VEHICLE_CUSTOM_SECONDARY_COLOUR') end)
    button('vehicle:rgbneon',px,py+266,pw,30,'Apply neon',function() rgb('SET_VEHICLE_NEON_LIGHTS_COLOR') end)
    button('vehicle:rgbsmoke',px,py+302,pw,30,'Apply tyre smoke',function() rgb('SET_VEHICLE_TYRE_SMOKE_COLOR') end)
   end)
  elseif tab==8 then
   panel(x,yy,left,390,'Extras & livery',function(px,py,pw)
    local es,enames={},{}; for i=0,20 do if R.get(v,'DOES_EXTRA_EXIST',i)==true then es[#es+1]=i; enames[#enames+1]='Extra '..i end end
    if #es>0 then extra=math.min(extra,#es); field('extra',px,py,pw,'Vehicle extra',enames,function() return extra end,function(a) extra=a end); toggle('vehicle:extraon',px,py+72,pw,'Extra enabled',function() return R.get(v,'IS_VEHICLE_EXTRA_TURNED_ON',es[extra])==true end,function(a) apply(v,'SET_VEHICLE_EXTRA',es[extra],not a) end) else label(px,py+15,'No available extras',16,C.muted,false,pw) end
    local n=R.get(v,'GET_VEHICLE_LIVERY_COUNT'); if math.tointeger(n) and n>0 and n<=512 then local key=tostring(v)..':'..n; if livery_key~=key then livery_cache={'Stock'}; for i=1,n do livery_cache[#livery_cache+1]=Parts.resolve(R.get(v,'GET_LIVERY_NAME',i-1),'Livery '..i) end; livery_key=key; local current=math.tointeger(R.get(v,'GET_VEHICLE_LIVERY')); livery=current and current>=-1 and current<n and current+2 or 1 end; local names=livery_cache; livery=math.min(livery,#names); field('factorylivery',px,py+126,pw,'Factory livery',names,function() return livery end,function(a) livery=a end); button('vehicle:applylivery',px,py+200,pw,36,'Apply livery',function() apply(v,'SET_VEHICLE_LIVERY',livery-2) end) else label(px,py+140,'No factory liveries',16,C.muted,false,pw) end
   end)
   panel(x+left+12,yy,right,390,'Paint finish',function(px,py,pw)
    field('finish',px,py,pw,'Finish',finish_names,function() return finish end,function(a) finish=a end)
    field('basepaint',px,py+64,pw,'Paint index',indexed,function() return basepaint end,function(a) basepaint=a end)
    local h=(pw-6)/2; button('vehicle:finishprimary',px,py+130,h,34,'Primary',function() apply(v,'SET_VEHICLE_MOD_COLOR_1',finish-1,basepaint-1,pearl-1) end); button('vehicle:finishsecondary',px+h+6,py+130,h,34,'Secondary',function() apply(v,'SET_VEHICLE_MOD_COLOR_2',finish-1,basepaint-1) end)
    field('pearl',px,py+172,pw,'Pearlescent index',indexed,function() return pearl end,function(a) pearl=a end)
    field('wheelcolour',px,py+236,pw,'Wheel colour index',indexed,function() return wheelcolour end,function(a) wheelcolour=a end)
    button('vehicle:applyextra',px,py+302,pw,30,'Apply extra colours',function() apply(v,'SET_VEHICLE_EXTRA_COLOURS',pearl-1,wheelcolour-1) end)
   end)
  else
   panel(x,yy,left,280,'Live tuning presets',function(px,py,pw)
    field('liveslot',px,py,pw,'Slot (per model)',live_slots,function() return live_slot end,function(a) live_slot=a end)
    button('vehicle:livesave',px,py+74,pw,38,'Capture / overwrite tuning',function() if r.run(function() live.save(v,live_slot) end) then ui.note('Live tuning saved','success') end end,true)
    button('vehicle:liveload',px,py+122,pw,38,'Apply saved tuning',function() r.run(function() local n=live.load(v,live_slot); ui.note('Tuning applied; '..n..' unavailable mods skipped',n==0 and 'success' or 'warning') end) end)
   end)
   panel(x+left+12,yy,right,280,'Preset contents',function(px,py,pw)
    label(px,py+15,'Mods, wheel type, tint, livery',16,C.white,false,pw)
    label(px,py+54,'Turbo, smoke, xenon and neon toggles',16,C.white,false,pw)
    label(px,py+98,'RGB colours not captured',16,C.muted,false,pw)
    label(px,py+140,'Separate from Saved Designs',15,C.muted,false,pw)
   end)
  end
  return 536
 end
 return render,r
end
