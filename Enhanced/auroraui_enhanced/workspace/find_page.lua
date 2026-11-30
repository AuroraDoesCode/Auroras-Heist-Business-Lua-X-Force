return function(S,ui,root,go)
 local index=require('auroraui_enhanced.workspace.navigation').new(root);local query,mode,pick='',1,1;local list=index.find('',1);local names={}
 local function refresh() list=index.find(query,mode);names={};for i,d in ipairs(list)do names[i]=(index.faves[d.id] and '* ' or '')..d.label end;pick=math.max(1,math.min(pick,#list))end;refresh()
 local function guarded(fn)return function()local ok,e=pcall(fn);if not ok then ui.note(tostring(e),'warning')end end end
 return function(x,y,w)
  local a=(w-12)/2;local C=ui.C;local function text(px,py,pw,t,col)ui.label(px,py,t,16,col or C.muted,false,pw)end
  ui.panel(x,y,a,440,'Find a feature',function(px,py,pw)
   ui.dropdown('find:mode',px,py,pw,{'All features','Favourites','Recent destinations'},function()return mode end,function(v)mode=v;pick=1;refresh()end)
   ui.button('find:query',px,py+48,pw,36,query=='' and 'Search all destinations' or 'Search: '..query,function()ui.search(query,function(q)query=q;pick=1;refresh()end)end)
   ui.button('find:clear',px,py+90,pw,34,'Clear search',function()query='';pick=1;refresh()end)
   text(px,py+144,pw,#list..' matching destinations')
   ui.dropdown('find:result',px,py+158,pw,#names>0 and names or {'No matches'},function()return pick end,function(v)pick=v end)
   if list[pick] then
    ui.button('find:open',px,py+206,pw,36,'Open selected destination',guarded(function()go(index.visit(list[pick].id))end),true)
    ui.button('find:fave',px,py+250,pw,36,index.faves[list[pick].id] and 'Remove favourite' or 'Add favourite',guarded(function()index.mark(list[pick].id);refresh()end))
   end
  end)
  ui.panel(x+a+12,y,a,440,'Navigation details',function(px,py,pw)
   local d=list[pick];text(px,py+18,pw,d and d.label or 'No matching destination',C.white)
   text(px,py+60,pw,d and ('Keywords: '..d.keywords) or 'Try a shorter search.')
   text(px,py+116,pw,'Opening a result navigates only; no action runs.')
   text(px,py+154,pw,'Favourites are saved automatically.');text(px,py+190,pw,'Recent destinations are saved automatically.')
   text(px,py+226,pw,'F10: open Find from anywhere in the menu.')
   if index.status then text(px,py+270,pw,'Saved favourites could not be read.',C.warn)end
  end)
  return 440
 end
end
