local TextFit=require('auroraui_enhanced.ui_text_fit')
return function(S,ui)
 local sections=require('auroraui_enhanced.credits'); local selected=1
 return function(x,y,w)
  local bw=(w-12)/3
  for i,section in ipairs(sections) do local k=i; ui.button('credits:tab'..i,x+(i-1)*(bw+6),y,bw,36,section.title,function() selected=k; S.scroll=0; S.popup=nil end,selected==i) end
  local section=sections[selected]; local rows={}
  for i,v in ipairs(section.lines) do
   for _,line in ipairs(TextFit.wrap(v,17,w-36,0)) do rows[#rows+1]={line,i==1} end
   if i<#section.lines then rows[#rows+1]={'',false} end
  end
  local height=math.max(360,84+#rows*24)
  ui.panel(x,y+48,w,height,section.title,function(px,py,pw)
   for i,r in ipairs(rows) do if r[1]~='' then ui.label(px,py+12+(i-1)*24,r[1],17,r[2] and ui.C.white or ui.C.muted,false,pw) end end
  end)
  return height+48
 end
end
