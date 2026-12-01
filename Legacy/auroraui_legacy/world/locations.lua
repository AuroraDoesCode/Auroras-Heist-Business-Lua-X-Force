-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function tp(x,y,z,keep)
    local p=ped(); local v=read(PED.GET_VEHICLE_PED_IS_IN,p,false); assert(v~=nil,'Vehicle context unavailable')
    if v~=0 then assert(keep,'Exit vehicle first'); assert(read(VEHICLE.GET_PED_IN_VEHICLE_SEAT,v,-1,false)==p,'You must be driving'); assert(yes(read(NETWORK.HAS_CONTROL_OF_ENTITY,v)) or not yes(read(NETWORK.IS_SESSION_STARTED)),'Vehicle control unavailable'); PED.SET_PED_COORDS_KEEP_VEHICLE(p,x,y,z)
    else ENTITY.SET_ENTITY_COORDS_NO_OFFSET(p,x,y,z) end
    notice('Teleport requested')
end
function P.locations()
    local groups={{'Casino & Arcade',{{'Videogeddon Arcade',1721,-1653,13,false},{'Diamond Casino Entrance',925,46,81.1,false},{'Casino Parking',900,-103,75,true}}},{'Classic Robberies',{{'Fleeca Bank (Burton)',147,-1045,29.4,false},{'Pacific Standard Bank',235,217,106.3,false}}},{'Agency / Dre',{{'Dre 1',507.766602,-605.932678,23.451139,false},{'Dre 2',-927.370483,-2923.859131,12.644426,false},{'Dre 3',-933.519897,-3010.231201,18.540413,false},{'Dre 4',-3036.250488,111.499924,10.599296,false},{'ULP Place',101.928909,-662.696899,43.792946,false},{'Intelligence A',102.285995,-743.904236,44.454739,false},{'Intelligence B',853.439697,-2339.465088,29.033638,true}}},{'New Robberies',{{'Kortz Center Entrance',-2243,-325,33,false},{'Cluckin Bell Factory',-139,6261,31.5,true},{'Salvage Delivery',1169,-2976,6,true}}}}
    local a={}; for _,g in ipairs(groups) do a[#a+1]=child(g[1],function() local out={}; for _,v in ipairs(g[2]) do out[#out+1]=safe_action(v[1],function() tp(v[2],v[3],v[4],v[5]) end) end; return out end) end
    return a
end
end
