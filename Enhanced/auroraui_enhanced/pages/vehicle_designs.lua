 
local new_preview=require('auroraui_enhanced.heists.preview_state')
return function(S,ui,root)
 local panel,dropdown,button,label,C=ui.panel,ui.dropdown,ui.button,ui.label,ui.C
 local h=new_preview(ui.note,'vehicle','Vehicle appearance','Preview','Reset',{},nil,nil,false)
 h.add_field('paint','Paint colour',{'Black','White','Purple','Blue','Pink','Silver'})
 h.add_field('finish','Paint finish',{'Gloss','Matte','Metallic','Pearlescent'})
 h.add_field('wheels','Wheel style',{'Stock','Sport','Classic','Off-road'})
 h.add_field('tint','Window tint',{'None','Light','Dark'})
 h.attach_storage(root)
 S.vehicle_preview=h
 local function field(i,x,y,w)
  local f=h.fields[i]
  label(x,y+9,f.title,15,C.muted,false,w)
  dropdown('vehicle:'..f.key,x,y+20,w,f.items,function() return h.field_values[f.key] end,function(v) h.field_values[f.key]=v; h.preview(f.title..': '..f.items[v]) end)
 end
 return function(x,y,w)
  local cw=(w-24)/3
  panel(x,y,cw,268,'Paint & Finish',function(px,py,pw)
   field(1,px,py,pw); field(2,px,py+72,pw)
   button('vehicle:reset',px,py+155,pw,34,'Reset Appearance',h.clear)
  end)
  panel(x+cw+12,y,cw,268,'Wheels & Glass',function(px,py,pw)
   field(3,px,py,pw); field(4,px,py+72,pw)
   label(px,py+165,'Local design samples only',15,C.muted,false,pw)
  end)
  panel(x+2*(cw+12),y,cw,268,'Vehicle Presets',function(px,py,pw)
   dropdown('vehicle:preset',px,py,pw,h.slot_names(),function() return h.slot_index end,function(v) h.slot_index=v end)
   local bw=(pw-12)/3
   button('vehicle:load',px,py+48,bw,34,'Load',function() h.restore() end)
   button('vehicle:delete',px+bw+6,py+48,bw,34,'Delete',function() h.remove() end)
   button('vehicle:refresh',px+2*(bw+6),py+48,bw,34,'Refresh',function() h.refresh() end)
   button('vehicle:save',px,py+94,pw,36,'Save Local Preset',function() h.save() end,true)
   button('vehicle:name',px,py+140,pw,36,'Name / Rename Preset',function()
    if not h.saved_slots[h.slot_index] then h.preview('Save a preset before naming it'); return end
    S.name_editor={helper=h,slot=h.slot_index,text=h.saved_slots[h.slot_index].name or '',primed=false}; S.popup=nil
   end)
   label(px,py+197,'No live vehicle changes',15,C.muted,false,pw)
  end)
  return 268
 end
end
