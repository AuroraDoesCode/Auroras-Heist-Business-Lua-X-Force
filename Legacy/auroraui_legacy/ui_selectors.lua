-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
-- Popup stores presentation values only; resolves the current row on commit.
function state.ui.filter_popup(p)
 p.matches={};local q=p.query:lower()
 for _,item in ipairs(p.items) do if q=='' or item.label:lower():find(q,1,true) then p.matches[#p.matches+1]=item end end
 p.index=1;p.first=1
end
function state.ui.open_popup(r)
 local sl=r and r.slider
 if not r or not r.named or not sl or type(sl.format)~='function' then return false end
 local step=sl.step or 1;local n=math.floor((sl.max-sl.min)/step)+1
 if n<2 or n>1024 or step<=0 then return false end
 local p={label=r.label,row=state.selection,page=state.page,items={},query='',keys={},index=1,first=1,lo=sl.min,hi=sl.max,step=step,value=sl.value,char=1}
 for i=0,n-1 do local v=sl.min+i*step;local ok,label=pcall(sl.format,v);if ok then p.items[#p.items+1]={value=v,label=tostring(label or v)} end end
 if #p.items==0 then return false end
 state.ui.filter_popup(p)
 for i,item in ipairs(p.matches) do if item.value==sl.value then p.index=i;break end end
 p.first=math.max(1,p.index-5);state.ui.popup=p;state.ui.trace.event('POPUP OPEN',p.label);return true
end
function state.ui.commit_popup()
 local p=state.ui.popup;if not p then return end
 local item=p.matches[p.index];if not item then return end
 local r=rows()[p.row];local sl=r and r.slider
 if state.page~=p.page or not r or r.label~=p.label or not sl or sl.min~=p.lo or sl.max~=p.hi or (sl.step or 1)~=p.step then state.ui.popup=nil;notice('Selector changed; reopen it','error');return end
 state.ui.popup=nil;state.ui.trace.action('selector:'..p.label,function() set_slider(sl,item.value) end)
end
function state.ui.render_popup()
 local u=state.ui;local p=u.popup;local theme=u.themes[state.accent];local r,g,b=table.unpack(accents[state.accent]);local x,y,w,h=.338,.307,.482,.452
 round(x,y,w,h,theme.border[1],theme.border[2],theme.border[3],255,.008)
 round(x+.002,y+.003,w-.004,h-.006,theme.panel[1],theme.panel[2],theme.panel[3],255,.007)
 centered(x+.015,y+.025,short(p.label,55),.34,245,242,255,true)
 round(x+.012,y+.048,w-.024,.047,theme.field[1],theme.field[2],theme.field[3],255,.004)
 centered(x+.023,y+.071,short(p.query=='' and 'Type to filter / X: controller search' or ('Search: '..p.query),65),.26,230,218,250,true)
 if p.edit then centered(x+w-.09,y+.071,'Char: '..p.alphabet:sub(p.char,p.char),.27,r,g,b) end
 for i=p.first,math.min(#p.matches,p.first+5) do
  local item=p.matches[i];local ry=y+.104+(i-p.first)*.046;local selected=i==p.index;local c=selected and theme.button or theme.field
  if selected then u.gradient(x+.012,ry,w-.024,.041,c[1],c[2],c[3]);u.focus(x+.012,ry,w-.024,.041,r,g,b) else round(x+.012,ry,w-.024,.041,c[1],c[2],c[3]) end
  centered(x+.023,ry+.020,short(item.label,66),.29,245,242,255,true)
  if item.value==p.value then centered(x+w-.035,ry+.020,'*',.29,r,g,b) end
 end
 if #p.matches==0 then centered(x+w/2,y+.20,'No matching options',.30,190,177,216) end
 centered(x+.025,y+.407,('%d / %d'):format(#p.matches>0 and p.index or 0,#p.matches),.25,183,170,207,true)
 centered(x+w-.14,y+.407,p.edit and 'A: done / B: cancel' or 'A: select / B: back',.25,183,170,207)
end
end
