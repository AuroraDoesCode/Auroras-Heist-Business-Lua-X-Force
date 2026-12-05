local R=require('auroraui_enhanced.player.runtime')
local catalog=require('auroraui_enhanced.player.catalog')
local AC=require('auroraui_enhanced.player.appearance_catalog')
local AP=require('auroraui_enhanced.player.appearance_presets')
return function(S,ui,root)
 local r=R.new(ui.note); local basic=require('auroraui_enhanced.player.basic').new(ui.note); local character=require('auroraui_enhanced.player.character').new(r,basic,root,ui.note); local utilities=require('auroraui_enhanced.player.utilities').new(r,character,ui.note); r.utilities=utilities; local transaction_errors=require('auroraui_enhanced.player.transaction_errors').new(ui.note); r.transaction_errors=transaction_errors; local oldtick,oldshutdown=r.tick,r.shutdown; r.tick=function(now) transaction_errors.tick(now); oldtick(now); basic.tick(now); utilities.tick(now); character.tick(now) end; r.shutdown=function() local errors={}; for _,f in ipairs({transaction_errors.stop,character.cancel,character.revert_preview,utilities.stop,basic.stop,oldshutdown}) do local ok,e=pcall(f); if not ok then errors[#errors+1]=tostring(e) end end; assert(#errors==0,table.concat(errors,'; ')) end; r.character=character; r.basic=basic; local panel,button,dropdown,label,C=ui.panel,ui.button,ui.dropdown,ui.label,ui.C
 local appearance=AP.new(character,root,ui.note)
 local tick_before_appearance,shutdown_before_appearance,request_before_appearance=r.tick,r.shutdown,character.request
 r.tick=function(now) tick_before_appearance(now); appearance.tick(now) end
 r.shutdown=function() appearance.cancel(); shutdown_before_appearance() end
 character.request=function(h) assert(not appearance.pending,'Face preset loading'); request_before_appearance(h) end
 local tabs={'Status','Animations','Scenarios','Walking styles','Clothing','Basic','Weapons','Model','Face editor','Outfits','Utilities','Tattoos','Face presets','Preferences','Playlist','Roleplay'}; local categories={{'General',{1,6,11,14}},{'Cosmetics',{5,9,8,12}},{'Activities',{2,3,4,15,16}},{'Weapons',{7}},{'Presets',{10,13}}}; local category=1; local tab=1; local last_tabs={1,5,2,7,10}; local activity_query={'','',''}; local report_cache,report_at=nil,nil
 local expansion=require('auroraui_enhanced.expansion.pages').player(S,ui,r)
 local role=require('auroraui_enhanced.player.roleplay').new(r,ui.note)
 local before_role_tick,before_role_shutdown=r.tick,r.shutdown
 r.tick=function(now) before_role_tick(now); local ok,e=pcall(role.tick,now);if not ok then pcall(role.stop);role.status=tostring(e);ui.note('Roleplay stopped: '..tostring(e),'warning') end end
 r.shutdown=function() local ok,e=pcall(role.stop);before_role_shutdown();if not ok then error(e) end end
 local entries={catalog.player_anims,catalog.player_scenarios,catalog.player_walks}
 local kinds={'A','S','W'}; local picks={1,1,1}; local groups={'All'}; local seen={}; for _,a in ipairs(entries[1]) do if not seen[a[4]] then seen[a[4]]=true; groups[#groups+1]=a[4] end end
 local IO=require('auroraui_enhanced.profile_io'); local favepath=root..'/player/favourites.txt'; local faves={}; do local ok,data=pcall(function() local raw=IO.read(favepath); return raw and IO.decode(raw,'AURORA_FAVES_2') or {} end); if ok then faves=data end end; local filters={1,1,1}; local recent={}; local function fkey(k,a) for i,item in ipairs(entries[k]) do if item==a then return kinds[k]..i end end end; local group=1; local weapon,model,slot,facepage,feature,overlay=1,1,1,1,1,1; local d={1,22,1,22,51,51}; local feat,hair,highlight,eyes,style,opacity,colour=101,1,1,1,1,101,1; local secondary=1; local palette=1; local gender=nil; local models={'mp_m_freemode_01','mp_f_freemode_01','player_zero','player_one','player_two'}; local modelnames={'Male freemode','Female freemode','Michael','Franklin','Trevor'}; local wn={}; for i,n in ipairs(basic.weapons) do wn[i]=n:gsub('WEAPON_','') end; local features={'Nose width','Nose height','Nose length','Nose bridge','Nose tip','Nose twist','Brow height','Brow depth','Cheekbone height','Cheekbone width','Cheek width','Eye opening','Lip thickness','Jaw width','Jaw shape','Chin height','Chin length','Chin width','Chin shape','Neck width'}; local overlays={'Blemishes','Facial hair','Eyebrows','Ageing','Makeup','Blush','Complexion','Sun damage','Lipstick','Moles / freckles','Chest hair','Body blemishes','Additional blemishes'}; local comp=1; local prop=false; local draft; local draw=1; local texture=1; local clothing_query=''; local tattoo_query=''; local tattoo_zone=1; local tattoo_pick=1; local tattoo_model=nil; local tattoo_ped=nil; local tattoo_slot=1; local face_slot=1; local name_cache=nil; local tattoo_cache=nil
 local components={'Face','Mask','Hair','Torso / arms','Legs','Bags','Shoes','Accessories','Undershirt','Body armour','Decals','Tops'}
 local props={'Hats','Glasses','Ears','Watches','Bracelets'}; local propids={0,1,2,6,7}
 local function id() return prop and propids[comp] or comp-1 end
 local function refresh() draft=nil; name_cache=nil; r.run(function() draft=R.inspect(id(),prop); draw=draft.d+(prop and 2 or 1); texture=math.max(1,draft.t+1); palette=draft.pal+1 end) end
 local function numbers(n,start) local a={}; for i=start,n-1 do a[#a+1]=i==-1 and 'None' or tostring(i) end; if #a==0 then a[1]='Unavailable' end; return a end
 local playlist=require("auroraui_enhanced.workspace.playlist").new(root,catalog.player_anims);local playlist_pick,playlist_source=1,1;local playlist_names={};for i,a in ipairs(catalog.player_anims)do playlist_names[i]=a[1]end
 local function select_tab(target)
  for i,c in ipairs(categories) do for _,v in ipairs(c[2]) do if v==target then category=i; tab=v; last_tabs[i]=v; S.popup=nil; S.scroll=0; S.focus=nil; return end end end
 end
 local wanted_level=1
 local function render(x,y,w)
  if S.route and S.route.group=="player" then local target=S.route.index; S.route=nil; for i,c in ipairs(categories)do for _,v in ipairs(c[2])do if v==target then category=i;tab=v;last_tabs[i]=v end end end end
  local bw=(w-24)/5; for i,c in ipairs(categories) do local k=i; button('player:category'..i,x+(i-1)*(bw+6),y,bw,36,c[1],function() select_tab(last_tabs[k]) end,category==i) end
  local children=categories[category][2]; local sw=(w-(#children-1)*6)/#children; for i,k in ipairs(children) do local t=k; button('player:tab'..k,x+(i-1)*(sw+6),y+40,sw,36,tabs[k],function() select_tab(t) end,tab==k) end
  local yy=y+88; local left=(w-12)*.55; local right=w-left-12
  if tab==16 then
   panel(x,yy,left,370,'Roleplay actions',function(px,py,pw)
    label(px,py+10,'Story mode only',15,C.muted,false,pw)
    button('player:role:phone',px,py+35,pw,36,'Phone gesture preview',function() r.run(role.start_phone) end,true)
    button('player:role:phoneStop',px,py+80,pw,36,'Stop phone gesture',function() r.run(role.stop_phone) end)
    button('player:role:ragdoll',px,py+125,pw,36,'Ragdoll (1.5 seconds)',function() r.run(role.ragdoll) end)
    ui.toggle('player:role:roof',px,py+174,pw,'Stand on vehicle roofs',function() return role.roof~=nil end,function(v) r.run(function() role.set_roof(v) end) end)
    button('player:role:stop',px,py+222,pw,36,'Stop roleplay options',function() r.run(role.stop) end)
    label(px,py+280,role.status,15,C.muted,false,pw)
   end)
   panel(x+left+12,yy,right,370,'Related character tools',function(px,py,pw)
    for i,a in ipairs({{14,'Movement preferences'},{4,'Walking styles'},{2,'Animation library'},{11,'Local utilities'},{10,'Saved outfits'}}) do local target=a[1];button('player:role:link'..i,px,py+(i-1)*43,pw,36,a[2],function()select_tab(target)end) end
    label(px,py+235,'No automatic hotkeys or shared entities.',15,C.muted,false,pw)
   end)
   return 488
  end
  if tab==15 then
   local names={};for i,v in ipairs(playlist.items)do names[i]=i..'. '..playlist_names[v]end;playlist_pick=math.max(1,math.min(playlist_pick,#names))
   panel(x,yy,left,390,'Build an activity playlist',function(px,py,pw)
    dropdown('playlist:source',px,py,pw,playlist_names,function()return playlist_source end,function(v)playlist_source=v end)
    button('playlist:add',px,py+48,pw,34,'Add animation',function()r.run(function()playlist.add(playlist_source);playlist_pick=#playlist.items end)end,true)
    dropdown('playlist:pick',px,py+104,pw,#names>0 and names or {'Empty playlist'},function()return playlist_pick end,function(v)playlist_pick=v end)
    button('playlist:remove',px,py+152,pw,34,'Remove selected',function()r.run(function()playlist.remove(playlist_pick)end)end)
    button('playlist:up',px,py+194,(pw-8)/2,34,'Move up',function()r.run(function()playlist_pick=playlist.move(playlist_pick,-1)end)end)
    button('playlist:down',px+(pw+8)/2,py+194,(pw-8)/2,34,'Move down',function()r.run(function()playlist_pick=playlist.move(playlist_pick,1)end)end)
    label(px,py+260,#names..' / 40 entries | saved automatically',16,C.muted,false,pw)
   end)
   panel(x+left+12,yy,right,390,'Playback',function(px,py,pw)
    label(px,py+20,names[playlist_pick] or 'No selection',17,C.white,false,pw)
    button('playlist:play',px,py+54,pw,34,'Play selected',function()if not character.pending and playlist.items[playlist_pick]then r.start('A',catalog.player_anims[playlist.items[playlist_pick]])end end,true)
    button('playlist:next',px,py+96,pw,34,'Play next',function()if not character.pending and playlist.items[playlist_pick+1] and r.start('A',catalog.player_anims[playlist.items[playlist_pick+1]])then playlist_pick=playlist_pick+1 end end)
    button('playlist:stop',px,py+138,pw,34,'Stop activity',r.stop)
    label(px,py+210,r.status,16,C.muted,false,pw);label(px,py+245,'Manual advance; no overlapping animation queue.',15,C.muted,false,pw)
   end)
   return 488
  end
  if tab==14 then expansion(x,yy,w); return 488 end
  if tab==1 then
   panel(x,yy,left,350,'Character dashboard',function(px,py,pw)
    local now=g_os.time_ms()
    if not report_at or now<report_at or now-report_at>=500 then
     local ok,d=pcall(R.report); report_cache=ok and d or nil; report_at=now
    end
    local d=report_cache
    if not d then label(px,py+14,'Character unavailable',17,C.warn,false,pw); return end
    local function value(v) return v==nil and 'Unavailable' or tostring(v) end
    label(px,py+12,'Health',15,C.muted,false,pw)
    label(px,py+38,value(d.health),25,C.white,false,pw)
    label(px+pw/2,py+12,'Armour',15,C.muted,false,pw/2)
    label(px+pw/2,py+38,value(d.armour),25,C.white,false,pw/2)
    label(px,py+88,'Vehicle: '..(d.vehicle==nil and 'Unavailable' or d.vehicle==0 and 'On foot' or 'In vehicle'),17,C.white,false,pw)
    label(px,py+124,'Model: '..value(d.model),15,C.muted,false,pw)
    label(px,py+151,'Character ID: '..value(d.ped),15,C.muted,false,pw)
    if d.position then label(px,py+181,'Position: '..d.position,15,C.muted,false,pw) end
    if d.heading then label(px,py+207,string.format('Heading: %.1f degrees',d.heading),15,C.muted,false,pw) end
    button('player:status:refresh',px,py+238,pw,34,'Refresh character',function() report_at=nil end)
   end)
   panel(x+left+12,yy,right,350,'Quick access',function(px,py,pw)
    label(px,py+12,r.status,16,C.white,false,pw)
    local links={{5,'Clothing & accessories'},{9,'Face editor'},{10,'Saved outfits'},{2,'Animations'}}
    for i,a in ipairs(links) do local target=a[1]; button('player:quick:'..target,px,py+30+(i-1)*39,pw,34,a[2],function() select_tab(target) end) end
    button('player:stop',px,py+194,pw,34,'Stop animation / scenario',r.stop)
    button('player:resetwalk',px,py+233,pw,34,'Reset walking style',r.reset_walk)
   end)
  elseif tab<=4 then
   local k=tab-1; local list={}; local names={}; local source=filters[k]==3 and (recent[k] or {}) or entries[k]; for _,a in ipairs(source) do if (k~=1 or group==1 or a[4]==groups[group]) and (filters[k]~=2 or faves[fkey(k,a)]==1) and (activity_query[k]=='' or a[1]:lower():find(activity_query[k]:lower(),1,true)) then list[#list+1]=a; names[#names+1]=a[1] end end; if #names==0 then names[1]='No matching activities' end
   picks[k]=math.max(1,math.min(picks[k],#names)); local item=list[picks[k]]
   panel(x,yy,left,350,tabs[tab],function(px,py,pw)
    local offset=0
    if k==1 then label(px,py+9,'Category',15,C.muted,false,pw); dropdown('player:group',px,py+20,pw,groups,function() return group end,function(v) group=v; picks[k]=1 end); offset=76 end
    label(px,py+offset+9,'Select activity',15,C.muted,false,pw)
    dropdown('player:entry'..k,px,py+offset+20,pw,names,function() return picks[k] end,function(v) picks[k]=v end)
    button('player:play'..k,px,py+offset+74,pw,38,k==3 and 'Apply walking style' or 'Play selected',function() if character.pending then ui.note('Cancel model loading first','warning') elseif list[picks[k]] then local a=list[picks[k]]; if not r.start(kinds[k],a) then return end; recent[k]=recent[k] or {}; local q=recent[k]; for j=#q,1,-1 do if q[j]==a then table.remove(q,j) end end; table.insert(q,1,a); if #q>12 then table.remove(q) end end end,true)
    button('player:cancel'..k,px,py+offset+120,pw,38,k==3 and 'Reset walking style' or 'Stop animation / scenario',k==3 and r.reset_walk or r.stop)
   end)
   panel(x+left+12,yy,right,350,'Selection',function(px,py,pw)
    label(px,py+14,item and item[1] or 'None',19,C.white,false,pw)
    label(px,py+48,tostring(#list)..' entries available',16,C.muted,false,pw)
    label(px,py+87,r.status,16,C.pink,false,pw)
    button('player:activity:search'..k,px,py+114,pw,34,activity_query[k]=='' and 'Search activities' or ('Search: '..activity_query[k]),function() ui.search(activity_query[k],function(q) activity_query[k]=q or ''; picks[k]=1 end) end)
    dropdown('player:filter'..k,px,py+158,pw,{'All activities','Favourites','Recent selections'},function() return filters[k] end,function(v) filters[k]=v; picks[k]=1 end)
    if activity_query[k]~='' then button('player:activity:clear'..k,px,py+250,pw,30,'Clear search',function() activity_query[k]=''; picks[k]=1 end) end
    if item then ui.toggle('player:fave'..k,px,py+210,pw,'Favourite',function() return faves[fkey(k,item)]==1 end,function(v) r.run(function() local nextf={}; for a,b in pairs(faves) do nextf[a]=b end; nextf[fkey(k,item)]=v and 1 or nil; IO.write(favepath,IO.encode('AURORA_FAVES_2',nextf)); faves=nextf end) end) end
   end)
  elseif tab==5 then
   panel(x,yy,left,400,'Clothing & props',function(px,py,pw)
    dropdown('player:appearancekind',px,py,pw,{'Clothing components','Accessories / props'},function() return prop and 2 or 1 end,function(v) prop=v==2; comp=1; clothing_query=''; refresh() end)
    dropdown('player:component',px,py+48,pw,prop and props or components,function() return comp end,function(v) comp=v; clothing_query=''; refresh() end)
    button('player:readclothes',px,py+96,pw,34,'Read current appearance',refresh)
    if draft then
     local key=tostring(draft.model)..':'..id()..':'..tostring(prop)..':'..draft.n..':'..clothing_query
     if not name_cache or name_cache.key~=key then local ids,labels=AC.drawables(draft.model,id(),prop,draft.n,clothing_query); name_cache={key=key,ids=ids,labels=labels} end
     local ids,ds=name_cache.ids,name_cache.labels
     local selected=1; local raw=draw-(prop and 2 or 1)
     for i,v in ipairs(ids) do if v==raw then selected=i; break end end
     if #ids>0 and ids[selected]~=raw then draw=ids[selected]+(prop and 2 or 1); texture=1; draft.texture_count=nil end
     label(px,py+147,'Drawable (catalogue hint)',15,C.muted,false,pw)
     if #ids>0 then
      dropdown('player:drawable',px,py+160,pw,ds,function() return selected end,function(v) draw=ids[v]+(prop and 2 or 1); texture=1; draft.texture_count=nil end)
      local d=draw-(prop and 2 or 1); local nt=draft.texture_count
      if not nt then local ok,v=pcall(R.texture_count,draft.ped,id(),prop,d); if ok and math.tointeger(v) and v>=0 and v<=2048 then nt=v end; draft.texture_count=nt or 0 end
      local ts=AC.textures(draft.model,id(),prop,d,nt or 0); texture=math.max(1,math.min(texture,#ts))
      label(px,py+207,'Texture',15,C.muted,false,pw)
      if #ts>0 then dropdown('player:texture',px,py+220,pw,ts,function() return texture end,function(v) texture=v end) end
      if not prop then dropdown('player:palette',px,py+261,pw,{'Palette 0','Palette 1','Palette 2','Palette 3'},function() return palette end,function(v) palette=v end) end
      if #ts>0 then button('player:applyclothes',px,py+305,pw,34,'Apply selection',function() if r.run(function() assert(not character.pending,'Model loading'); assert(not character.preview,'Finish outfit preview first'); if not prop then local A=require('auroraui_enhanced.native_compat'); assert(R.ped(false)==draft.ped and A.call('ENTITY','GET_ENTITY_MODEL',draft.ped)==draft.model,'Character changed; refresh'); assert(A.call('PED','IS_PED_COMPONENT_VARIATION_VALID',draft.ped,id(),d,texture-1)==true,'Invalid component / texture combination') end; R.apply(id(),prop,d,texture-1,draft,palette-1) end) then refresh(); ui.note('Appearance applied') end end,true) end
     else label(px,py+180,'No matching drawables',16,C.muted,false,pw) end
    end
   end)
   panel(x+left+12,yy,right,390,'Appearance status',function(px,py,pw)
    label(px,py+14,clothing_query=='' and 'Catalogue names are historical hints.' or ('Search: '..clothing_query),16,C.muted,false,pw)
    label(px,py+48,draft and ('Current: '..draft.d..' / '..draft.t) or 'No appearance snapshot',17,C.white,false,pw)
    button('player:clothes:search',px,py+80,pw,34,'Search names / IDs',function() ui.search(clothing_query,function(q) clothing_query=q; name_cache=nil; if draft then draft.texture_count=nil end end) end)
    label(px,py+116,r.status,15,C.pink,false,pw)
    button('player:randomclothing',px,py+150,pw,34,'Randomise clothing (preview)',function() r.run(function() character.random_outfit(false); draft=nil end) end)
    button('player:randomprops',px,py+190,pw,34,'Randomise accessories (preview)',function() r.run(function() character.random_outfit(true); draft=nil end) end)
    if character.preview then
     button('player:keepclothes',px,py+230,pw,34,'Keep preview',function() r.run(character.keep_preview); draft=nil end,true)
     button('player:revertclothes',px,py+270,pw,34,'Revert preview',function() r.run(character.revert_preview); draft=nil end)
    end
   end)
  elseif tab==6 then
   panel(x,yy,left,390,'Basic controls',function(px,py,pw)
    for i,a in ipairs({{'god','God mode'},{'wanted','Never wanted'},{'stamina','Infinite stamina'},{'ragdoll','Prevent ragdoll'}}) do local k=a[1]; ui.toggle('player:basic:'..k,px,py+(i-1)*42,pw,a[2],function() return basic.enabled[k]==true end,function(v) r.run(function() assert(not character.pending,'Model loading'); basic.set(k,v) end) end) end
    for i,a in ipairs({{'Restore health',basic.health},{'Restore armour',basic.armour},{'Clear wanted level',basic.clear_wanted},{'Disable player toggles',basic.stop}}) do button('player:basic:action'..i,px,py+172+(i-1)*40,pw,34,a[1],function() r.run(a[2]) end) end
   end)
   panel(x+left+12,yy,right,390,'Character quick actions',function(px,py,pw)
    label(px,py+10,'Wanted level',15,C.muted,false,pw)
    dropdown('player:basic:wantedlevel',px,py+22,pw,{'0 stars','1 star','2 stars','3 stars','4 stars','5 stars'},function()return wanted_level end,function(v)wanted_level=v end)
    button('player:basic:applywanted',px,py+66,pw,36,'Apply wanted level',function() r.run(function()basic.wanted_level(wanted_level-1)end)end)
    for i,item in ipairs({{'Refill stamina',basic.stamina},{'Clean character',basic.clean},{'Wet appearance',function()basic.wet(true)end},{'Dry appearance',function()basic.wet(false)end}}) do local fn=item[2];button('player:basic:extra'..i,px,py+112+(i-1)*42,pw,36,item[1],function()r.run(fn)end)end
   end)
  elseif tab==7 then
   panel(x,yy,left,330,'Weapons & ammo',function(px,py,pw)
    ui.toggle('player:ammo',px,py,pw,'Unlimited ammo / no reload',function() return basic.enabled.ammo==true end,function(v) r.run(function() assert(not character.pending,'Model loading'); basic.set('ammo',v) end) end)
    dropdown('player:weapon',px,py+46,pw,wn,function() return weapon end,function(v) weapon=v end)
    for i,a in ipairs({{'Give selected',function() basic.inventory(true,basic.weapons[weapon]) end},{'Refill selected',function() basic.inventory(false,basic.weapons[weapon]) end},{'Give all weapons',function() basic.inventory(true) end},{'Refill owned weapons',function() basic.inventory(false) end}}) do button('player:weapon:action'..i,px,py+90+(i-1)*40,pw,34,a[1],function() r.run(function() assert(not character.pending,'Model loading'); a[2]() end) end) end
   end)
  elseif tab==8 then
   panel(x,yy,left,340,'Character model',function(px,py,pw)
    dropdown('player:model',px,py,pw,modelnames,function() return model end,function(v) model=v end)
    for i,a in ipairs({{'Apply model',function() character.request(models[model]) end},{'Save current model',character.save_model},{'Load saved model',character.load_model},{'Cancel loading',character.cancel}}) do button('player:model:action'..i,px,py+48+(i-1)*42,pw,36,a[1],function() r.run(a[2]) end) end
    label(px,py+240,character.pending and 'Loading model...' or 'Exit vehicle and stop activities first.',15,C.muted,false,pw)
   end)
   panel(x+left+12,yy,right,340,'Character appearance permission',function(px,py,pw)
    button('player:genderread',px,py,pw,38,'Read saved character flag',function() gender=nil; r.run(function() gender=character.gender_read() end) end)
    label(px,py+65,gender==nil and 'Flag not read' or gender==52 and 'Permission enabled' or 'Permission disabled',16,C.white,false,pw)
    if gender~=nil then ui.toggle('player:gender',px,py+100,pw,'Allow gender change',function() return gender==52 end,function(v) gender=nil; r.run(function() character.gender_set(v); gender=character.gender_read() end) end) end
    label(px,py+164,'Changes the permission flag only.',15,C.muted,false,pw)
   end)
  elseif tab==9 then
   local A=require('auroraui_enhanced.native_compat')
   local function nums(n,start) return numbers(n+start,start) end
   local function field(key,px,py,pw,name,values,get,set) label(px,py+8,name,15,C.muted,false,pw); dropdown('player:face:'..key,px,py+18,pw,values,get,set) end
   local function apply(fn) r.run(function() assert(not character.pending,'Model loading'); assert(not character.preview,'Finish outfit preview first'); fn(); ui.note('Face option applied','success') end) end
   panel(x,yy,w,400,'Face editor - staged values',function(px,py,pw)
    dropdown('player:face:page',px,py,pw,{'Heritage','Facial features','Hair & eyes','Makeup & overlays'},function() return facepage end,function(v) facepage=v end)
    local half=(pw-12)/2
    if facepage==1 then
     for i,name in ipairs({'Shape parent 1','Shape parent 2','Skin parent 1','Skin parent 2','Shape mix %','Skin mix %'}) do local k=i; field('heritage'..k,px+((k-1)%2)*(half+12),py+50+((k-1)//2)*62,half,name,nums(k<=4 and 46 or 101,0),function() return d[k] end,function(v) d[k]=v end) end
     button('player:face:applyheritage',px,py+249,pw,36,'Apply heritage',function() apply(function() appearance.apply_face('heritage',{d[1]-1,d[2]-1,d[3]-1,d[4]-1,d[5]-1,d[6]-1}) end) end)
    elseif facepage==2 then
     field('feature',px,py+50,pw,'Feature',features,function() return feature end,function(v) feature=v; feat=101 end)
     field('amount',px,py+116,pw,'Amount (-100 to 100)',nums(201,-100),function() return feat end,function(v) feat=v end)
     button('player:face:applyfeature',px,py+190,pw,36,'Apply feature',function() apply(function() appearance.apply_face('feature'..(feature-1),{feat-101}) end) end)
    elseif facepage==3 then
     local n=A.read('PED','GET_NUM_HAIR_COLORS'); n=math.tointeger(n) and math.max(1,math.min(256,n)) or 1; hair=math.min(hair,n); highlight=math.min(highlight,n)
     field('hair',px,py+50,half,'Hair colour',nums(n,0),function() return hair end,function(v) hair=v end)
     field('highlight',px+half+12,py+50,half,'Highlights',nums(n,0),function() return highlight end,function(v) highlight=v end)
     button('player:face:applyhair',px,py+119,pw,36,'Apply hair colours',function() apply(function() assert(n>1,'Hair palette unavailable'); appearance.apply_face('hair',{hair-1,highlight-1}) end) end)
     field('eyes',px,py+170,pw,'Eye colour',nums(32,0),function() return eyes end,function(v) eyes=v end)
     button('player:face:applyeyes',px,py+238,pw,36,'Apply eye colour',function() apply(function() appearance.apply_face('eyes',{eyes-1}) end) end)
    else
     field('overlay',px,py+50,half,'Overlay',overlays,function() return overlay end,function(v) overlay=v; style=1; colour=1; secondary=1 end)
     local n=A.read('PED','GET_PED_HEAD_OVERLAY_NUM',overlay-1); n=math.tointeger(n) and math.max(0,math.min(255,n)) or 0; local choices={'None'}; for i=0,n-1 do choices[#choices+1]=tostring(i) end; style=math.min(style,#choices)
     field('style',px+half+12,py+50,half,'Style',choices,function() return style end,function(v) style=v end)
     field('opacity',px,py+116,half,'Opacity %',nums(101,0),function() return opacity end,function(v) opacity=v end)
     local tint=overlay==2 or overlay==3 or overlay==5 or overlay==6 or overlay==9 or overlay==11; local makeup=overlay==5 or overlay==6 or overlay==9; local count=A.read('PED',makeup and 'GET_NUM_MAKEUP_COLORS' or 'GET_NUM_HAIR_COLORS'); count=math.tointeger(count) and math.max(1,math.min(256,count)) or 1; colour=math.min(colour,count); secondary=math.min(secondary,count)
     if tint then field('colour',px+half+12,py+116,half,'Colour',nums(count,0),function() return colour end,function(v) colour=v end) end
     if tint then field('secondary',px+half+12,py+180,half,'Secondary colour',nums(count,0),function() return secondary end,function(v) secondary=v end) end
     button('player:face:applyoverlay',px,py+252,pw,36,'Apply overlay',function() apply(function() appearance.apply_face('overlay'..(overlay-1),{style==1 and 255 or style-2,opacity-1,tint and colour-1 or -1,tint and secondary-1 or -1}) end) end)
    end
   end)
  elseif tab==11 then
   panel(x,yy,left,320,'Local utilities',function(px,py,pw)
    for i,a in ipairs({{'seat','Prevent automatic seat shuffle'},{'ragdoll','Quick ragdoll recovery'},{'radar','Hide radar'}}) do local k=a[1]; ui.toggle('player:utility:'..k,px,py+(i-1)*42,pw,a[2],function() return utilities.enabled[k]==true end,function(v) r.run(function() utilities.set(k,v) end) end) end
    button('player:utility:clear',px,py+138,pw,36,'Clear character tasks',function() r.run(utilities.clear_tasks) end)
    button('player:utility:stop',px,py+184,pw,36,'Restore utility settings',function() r.run(function() transaction_errors.stop(); utilities.stop() end) end)
   end)
   panel(x+left+12,yy,right,320,'Utility status',function(px,py,pw)
    label(px,py+14,'Self only; no historical offsets.',15,C.muted,false,pw)
    label(px,py+50,'Settings restore on disable / unload.',15,C.muted,false,pw)
    label(px,py+86,'Exit the vehicle before clearing tasks.',15,C.muted,false,pw)
    ui.toggle('player:utility:transaction_errors',px,py+126,pw,'Block transaction errors',function() return transaction_errors.enabled end,function(v) r.run(function() if not S.stopping and not S.unload_requested then transaction_errors.set(v) end end) end)
    label(px,py+174,transaction_errors.status,15,C.muted,false,pw)
    label(px,py+207,'Local error flags only; no payout guarantee.',14,C.warn,false,pw)
   end)
  elseif tab==12 then
   local zones={'All regions','Torso','Head','Left arm','Right arm','Left leg','Right leg'}
   local zone=nil; if tattoo_zone>1 then zone=tattoo_zone-2 end
   local key=tostring(tattoo_model)..':'..tattoo_zone..':'..tattoo_query
   if not tattoo_cache or tattoo_cache.key~=key then local ids,labels=AC.tattoos(tattoo_model,zone,tattoo_query); tattoo_cache={key=key,ids=ids,labels=labels} end
   local ids,labels=tattoo_cache.ids,tattoo_cache.labels
   tattoo_pick=math.max(1,math.min(tattoo_pick,#ids))
   panel(x,yy,left,400,'Tattoo catalogue',function(px,py,pw)
    button('player:tattoo:read',px,py,pw,34,'Read current character',function() r.run(function() tattoo_ped,tattoo_model=appearance.context(); tattoo_pick=1 end) end)
    dropdown('player:tattoo:zone',px,py+46,pw,zones,function() return tattoo_zone end,function(v) tattoo_zone=v; tattoo_pick=1 end)
    button('player:tattoo:search',px,py+92,pw,34,tattoo_query=='' and 'Search tattoos' or ('Search: '..tattoo_query),function() ui.search(tattoo_query,function(q) tattoo_query=q; tattoo_pick=1 end) end)
    label(px,py+142,tostring(#ids)..' catalogue entries',15,C.muted,false,pw)
    if #ids>0 then
     dropdown('player:tattoo:entry',px,py+154,pw,labels,function() return tattoo_pick end,function(v) tattoo_pick=v end)
     button('player:tattoo:add',px,py+205,pw,36,'Add selected tattoo',function() r.run(function() local p,m=appearance.context(); assert(p==tattoo_ped and m==tattoo_model,'Character changed; refresh'); appearance.apply_tattoo(ids[tattoo_pick]) end) end,true)
    else label(px,py+176,'Read character or change filter.',15,C.muted,false,pw) end
    label(px,py+273,'Additive only; existing tattoos are not cleared.',15,C.muted,false,pw)
   end)
   panel(x+left+12,yy,right,400,'Tattoo selections',function(px,py,pw)
    local slots={}; for i=1,10 do slots[i]='Tattoo set '..i end
    dropdown('player:tattoo:slot',px,py,pw,slots,function() return tattoo_slot end,function(v) tattoo_slot=v end)
    button('player:tattoo:save',px,py+50,pw,36,'Save Aurora tattoo set',function() r.run(function() appearance.save_tattoos(tattoo_slot) end) end)
    button('player:tattoo:load',px,py+98,pw,36,'Add saved tattoo set',function() r.run(function() appearance.load_tattoos(tattoo_slot) end) end)
    label(px,py+160,'Stores tattoos applied by this module only.',15,C.muted,false,pw)
    label(px,py+195,'Game-owned tattoos are not captured.',15,C.muted,false,pw)
    label(px,py+230,'No permanent account tattoo writes.',15,C.muted,false,pw)
   end)
  elseif tab==13 then
   panel(x,yy,left,340,'Face settings presets',function(px,py,pw)
    local slots={}; for i=1,10 do slots[i]='Face settings '..i end
    dropdown('player:facepreset:slot',px,py,pw,slots,function() return face_slot end,function(v) face_slot=v end)
    button('player:facepreset:save',px,py+50,pw,36,'Save applied face settings',function() r.run(function() appearance.save_face(face_slot) end) end)
    button('player:facepreset:load',px,py+98,pw,36,'Apply saved face settings',function() r.run(function() appearance.load_face(face_slot) end) end,true)
    label(px,py+158,'Includes current eye colour when readable.',15,C.muted,false,pw)
    label(px,py+192,appearance.pending and 'Waiting for head blend...' or 'Model-specific, partial snapshots.',15,C.muted,false,pw)
    if appearance.pending then button('player:facepreset:cancel',px,py+222,pw,34,'Cancel remaining changes',appearance.cancel) end
   end)
   panel(x+left+12,yy,right,340,'Preset scope',function(px,py,pw)
    label(px,py+12,'Records face edits made in Aurora.',16,C.white,false,pw)
    label(px,py+48,'Use Outfits for clothes and hair style.',15,C.muted,false,pw)
    label(px,py+84,'Existing head blend and overlay opacity',15,C.muted,false,pw)
    label(px,py+105,'cannot be read reliably by current API.',15,C.muted,false,pw)
    label(px,py+151,'Use separate outfit and tattoo slots.',15,C.muted,false,pw)
   end)
  else
   panel(x,yy,left,340,'Persistent outfits',function(px,py,pw)
    local slots={}; for i=1,10 do slots[i]='Outfit '..i end
    dropdown('player:outfit:slot',px,py,pw,slots,function() return slot end,function(v) slot=v end)
    button('player:outfit:save',px,py+52,pw,38,'Save / overwrite current outfit',function() r.run(function() assert(not character.pending,'Model loading'); character.save_outfit(slot) end) end)
    button('player:outfit:load',px,py+102,pw,38,'Load outfit',function() r.run(function() assert(not character.pending,'Model loading'); character.load_outfit(slot); draft=nil end) end,true)
    button('player:outfit:preview',px,py+150,pw,38,'Preview saved outfit',function() r.run(function() assert(not character.pending,'Model loading'); character.load_outfit(slot,true); draft=nil end) end)
    label(px,py+208,'Saved separately for each model.',15,C.muted,false,pw)
   end)
   panel(x+left+12,yy,right,340,'Outfit preview',function(px,py,pw)
    label(px,py+12,character.preview and 'Preview active' or 'No active preview',17,C.white,false,pw)
    if character.preview then
     button('player:outfit:keep',px,py+55,pw,38,'Keep preview',function() r.run(character.keep_preview); draft=nil end,true)
     button('player:outfit:revert',px,py+105,pw,38,'Revert preview',function() r.run(character.revert_preview); draft=nil end)
    end
    label(px,py+175,'Clothing and accessories only.',15,C.muted,false,pw)
   end)
  end
  return 488
 end
 return render,r
end
