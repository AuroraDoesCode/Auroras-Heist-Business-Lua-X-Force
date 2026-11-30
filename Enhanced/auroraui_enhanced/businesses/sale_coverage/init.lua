 
local A=require("auroraui_enhanced.heists.runtime_api")
local M={}
local variants=require("auroraui_enhanced.businesses.sale_coverage.variants")
local ordered={
 (require("auroraui_enhanced.businesses.sale_coverage.biker")),
 (require("auroraui_enhanced.businesses.sale_coverage.bunker")),
 (require("auroraui_enhanced.businesses.sale_coverage.special_cargo")),
 (require("auroraui_enhanced.businesses.sale_coverage.hangar_air")),
 (require("auroraui_enhanced.businesses.sale_coverage.nightclub")),
 (require("auroraui_enhanced.businesses.sale_coverage.hangar_land")),
 (require("auroraui_enhanced.businesses.sale_coverage.acid_sell")),
 (require("auroraui_enhanced.businesses.sale_coverage.vehicle_export")),
 (require("auroraui_enhanced.businesses.sale_coverage.mixed_goods")),
 (require("auroraui_enhanced.businesses.sale_coverage.ammunation")),
 (require("auroraui_enhanced.businesses.sale_coverage.auto_shop")),
 (require("auroraui_enhanced.businesses.sale_coverage.bike_shop")),
 (require("auroraui_enhanced.businesses.sale_coverage.salvage_yard")),
 (require("auroraui_enhanced.businesses.sale_coverage.weed_shop")),
 (require("auroraui_enhanced.businesses.sale_coverage.bunker_source")),
 (require("auroraui_enhanced.businesses.sale_coverage.acid_source")),
 (require("auroraui_enhanced.businesses.sale_coverage.acid_setup")),
 (require("auroraui_enhanced.businesses.sale_coverage.hangar_source")),
 (require("auroraui_enhanced.businesses.sale_coverage.cargo_source")),
 (require("auroraui_enhanced.businesses.sale_coverage.cargo_source_classic")),
 (require("auroraui_enhanced.businesses.sale_coverage.mc_source")),
 (require("auroraui_enhanced.businesses.sale_coverage.hangar_ops")),
}

local by_id={}; for _,d in ipairs(ordered) do assert(not by_id[d.id],"Duplicate controller ID");by_id[d.id]=d end
function M.list() local copy={};for i,d in ipairs(ordered) do copy[i]=d end;return copy end
function M.get(id) return assert(by_id[id],"Unknown mission controller") end
local function count(d)
 local ok,v=pcall(A.threads,d.script)
 if not ok or type(v)~="number" or not math.tointeger(v) or v<0 then return nil end
 return v
end
function M.catalog(id)
 local d=M.get(id); local v=variants[id]; local a={}
 if v and v.variants then
  for index,name in pairs(v.variants) do a[#a+1]={id=index,name=name} end
  table.sort(a,function(x,y) return x.id<y.id end)
 elseif v and v.constant then a[1]={name=v.constant} end
 return a
end
function M.inspect(id,probe)
 local d=M.get(id); local n=count(d)
 local r={descriptor=d,count=n,state=n==nil and "Unknown" or n==0 and "Inactive" or n==1 and "Active" or "Multiple instances",variant_state="Not sampled"}
 local v=variants[id]
 if n~=1 then r.variant_state="Requires one active controller";return r end
 if not v then r.variant_state="Variant mapping unavailable";return r end
 if v.constant then r.variant_state="Constant source label (not runtime verified)";r.variant_name=v.constant;return r end
 if not probe then return r end
 local ok,k=pcall(function()
  A.ready(); assert(count(d)==1,"Controller changed")
  local h=A.hash(d.script); local index=v.index or v.subtype_index
  local a=assert(math.tointeger(A.local_read(h,index)),"Read unavailable")
  local b=assert(math.tointeger(A.local_read(h,index)),"Read unavailable")
  A.ready(); assert(a==b and count(d)==1,"Controller changed")
  return a
 end)
 if not ok then r.variant_state="Read failed or unstable";return r end
 if v.index then
  r.variant_id=k;r.variant_name=v.variants[k];r.variant_state=r.variant_name and "Source match; runtime unverified" or "Unknown configuration ID"
 else r.raw_subtype=k;r.variant_state="Raw subtype; mapping unverified" end
 return r
end
local state_fields={
 biker={{"Subtype",755},{"Delivered",860},{"Required",912}},
 bunker={{"Subtype",1276},{"Stage",1848},{"Phase",1856},{"Result",1857},{"Vehicles",2049},{"Delivered",2091}},
 hangar_air={{"Subtype",2000},{"Stage",2759},{"Phase",2768},{"Result",2769},{"Vehicles",3033},{"Delivered",3076}},
 nightclub={{"Subtype",2425},{"Stage",2395},{"Phase",2422},{"Result",2423},{"Vehicles",2428},{"Delivered",2599},{"Required",2600}},
 acid_sell={{"Subtype",7164},{"Stage",7098},{"Phase",7104},{"Result",7099},{"Delivered",163},{"Required",162}},
 acid_source={{"Stage",9067},{"Result",9068}},
 hangar_land={{"Configuration",4789}}, weed_shop={{"Configuration",5258}},salvage_yard={{"Configuration",2224}},
}
function M.sample_state(id)
 local d=M.get(id);local r=M.inspect(id,true);r.fields={}
 if r.count~=1 then return r end
 local schema=state_fields[id];if not schema then return r end
 local ok,e=pcall(function()
  A.ready();assert(count(d)==1,"Controller changed")
  local h=A.hash(d.script);local values={}
  for _,f in ipairs(schema) do values[f[1]]=assert(math.tointeger(A.local_read(h,f[2])),"Read unavailable") end
  for _,f in ipairs(schema) do assert(A.local_read(h,f[2])==values[f[1]],"Changing mission state") end
  A.ready();assert(count(d)==1,"Controller changed")
  for _,f in ipairs(schema) do r.fields[#r.fields+1]={f[1],values[f[1]]} end
  if id=="bunker" and values.Subtype>=14 and values.Subtype<=19 and values.Vehicles>=1 and values.Vehicles<=8 then
   local per=(values.Subtype==14 or values.Subtype==16 or values.Subtype==19) and 5 or 1
   r.fields[#r.fields+1]={"Nominal target",values.Vehicles*per}
  end
 end)
 if not ok then r.fields={};r.field_error=tostring(e) end
 return r
end
function M.scan()
 local a,u={},{}
 for _,d in ipairs(ordered) do
  local n=count(d); if n==nil then u[#u+1]=d else if n>0 then a[#a+1]={descriptor=d,count=n} end end
 end
 return a,u
end
return M
