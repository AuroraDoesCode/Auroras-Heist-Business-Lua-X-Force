-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
state.ui.routes={};state.ui.route_selected=1;state.ui.favorites={};state.ui.recent_routes={}
for i=1,11 do state.ui.routes[#state.ui.routes+1]={page=i,label=pages[i]} end
for _,r in ipairs({{2,'Player Basics'},{2,'Weapons & Ammo'},{2,'Character Customisation'},{2,'Appearance'},{2,'Saved outfits'},{2,'Player Animations'},{3,'Speedometer settings'},{3,'Vehicle information'},{3,'Vehicle Spawner'},{3,'Vehicle Tuning'},{3,'Vehicle tools'},{6,'Cayo Perico'},{6,'Diamond Casino'},{6,'Doomsday'},{6,'Apartment Heists'},{6,'Kortz Center'},{6,'Dr. Dre Contract'},{6,'Auto Shop'},{6,'Mission diagnostics'},{7,'Casino diagnostics'},{7,'Table script status'},{7,'Table controls and diagnostics'},{8,'Mission utilities'},{8,'Teleport locations'},{8,'Timer restoration'},{8,'Online stat reader'},{10,'Casino & Arcade'},{10,'Classic Robberies'},{10,'Agency / Dre'},{10,'New Robberies'},{11,'Mission diagnostics'},{11,'Visual profiles'}}) do
 state.ui.routes[#state.ui.routes+1]={page=r[1],child=r[2],label=pages[r[1]]..' / '..r[2]}
end
function state.ui.goto_route(i)
 local u=state.ui;local r=u.routes[i];if not r then return end
 page(r.page);state.focus='content';state.selection=1
 if r.child then
  local list=feature_rows();for j,row in ipairs(list) do if row.label==r.child and row.kind=='submenu' then state.selection=j;row.action();break end end
 end
 for j=#u.recent_routes,1,-1 do if u.recent_routes[j]==i then table.remove(u.recent_routes,j) end end
 table.insert(u.recent_routes,1,i);if #u.recent_routes>5 then table.remove(u.recent_routes) end
end
function state.ui.find_rows()
 local u=state.ui;local i=u.route_selected;local out={feature.named('Find destination',i,1,#u.routes,function(v) u.route_selected=v end,function(v) return u.routes[v].label end),
 {label='Open selected destination',action=function() u.goto_route(u.route_selected) end},
 {label=u.favorites[i] and 'Remove selected favourite' or 'Favourite selected destination',action=function() u.favorites[i]=not u.favorites[i] end}}
 for j,r in ipairs(u.routes) do if u.favorites[j] then out[#out+1]={label='* '..r.label,action=function() u.goto_route(j) end} end end
 for _,j in ipairs(u.recent_routes) do local r=u.routes[j];out[#out+1]={label='Recent: '..r.label,action=function() u.goto_route(j) end} end
 return out
end
end
