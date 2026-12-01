-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
classes={'Compacts','Sedans','SUVs','Coupes','Muscle','Sports Classics','Sports','Super','Motorcycles','Off-road','Industrial','Utility','Vans','Cycles','Boats','Helicopters','Planes','Service','Emergency','Military','Commercial','Trains','Open Wheel'}
-- Independent local spawner; catalogue ordering matches Enhanced.
function feature.spawn_cancel()
    if pending and pending.kind=='spawn' then cancel_pending(); feature.spawn_status='Spawn cancelled'; notice(feature.spawn_status) end
end
function feature.spawn_request(a)
    assert(not pending,'Another feature is loading')
    assert(a[4]~=21,'Trains require a track-based spawner')
    assert(yes(STREAMING.IS_MODEL_IN_CDIMAGE(a[5])) and yes(STREAMING.IS_MODEL_VALID(a[5])) and yes(STREAMING.IS_MODEL_A_VEHICLE(a[5])),'Vehicle model unavailable in this game build')
    queue('spawn',a,a[5]); pending.deadline=now()+10000; feature.spawn_status='Loading '..a[2]; notice(feature.spawn_status)
end
function spawn_items(items)
    local out={}
    for _,a in ipairs(items) do out[#out+1]=child(a[2]..' ('..a[1]..')',function()
        return {info('Manufacturer',a[3]),info('Model',a[1]),info('Class',classes[a[4]+1] or 'Other'),info('Status',feature.spawn_status),safe_action('Spawn locally',function()
            local ok,e=pcall(feature.spawn_request,a); if not ok then feature.spawn_status=tostring(e):gsub('^.-:%d+: ',''); error(e) end
        end),safe_action('Cancel loading',feature.spawn_cancel)}
    end) end
    if #out==0 then out[1]=info('Vehicles','None yet') end
    return out
end
function spawner()
    if not feature.spawn_groups then
        local groups,makers,names={},{},{}
        for _,a in ipairs(spawn_catalog) do
            local id=a[4]+1; groups[id]=groups[id] or {}; table.insert(groups[id],a)
            if not makers[a[3]] then makers[a[3]]={}; names[#names+1]=a[3] end; table.insert(makers[a[3]],a)
        end
        local function sort(list) table.sort(list,function(a,b) if a[2]==b[2] then return a[1]<b[1] end return a[2]:lower()<b[2]:lower() end) end
        for _,list in pairs(groups) do sort(list) end; for _,list in pairs(makers) do sort(list) end; table.sort(names)
        feature.spawn_groups={groups=groups,makers=makers,names=names}
    end
    local data=feature.spawn_groups
    local function group_rows(by_maker)
        local out={}; local keys=by_maker and data.names or classes
        for id,name in ipairs(keys) do local list=by_maker and data.makers[name] or data.groups[id]; if list then out[#out+1]=child(name..' ('..#list..')',function() return spawn_items(list) end) end end
        return out
    end
    return {info('Catalogue',#spawn_catalog..' models'),info('Status',feature.spawn_status),child('Browse by class',function() return group_rows(false) end),child('Browse by manufacturer',function() return group_rows(true) end),child('Recently spawned',function() return spawn_items(feature.recent) end),toggle_row('Enter after spawn',feature.enter,function(v) feature.enter=v end),slider('Spawn distance',feature.distance,8,30,2,function(v) feature.distance=v end,function(v) return v..' m' end),safe_action('Cancel loading',feature.spawn_cancel),info('Spawn type','Local only; use a clear area')}
end
function vehicle_info() local speed=vehicle_read(ENTITY.GET_ENTITY_SPEED); return {info('Current speed',speed and string.format('%.0f %s',speed*({2.236936,3.6,1})[feature.unit],({'MPH','KM/H','M/S'})[feature.unit])),info('Vehicle model',feature.vehicle_name(vehicle_read(ENTITY.GET_ENTITY_MODEL))),info('Engine running',vehicle_read(VEHICLE.IS_VEHICLE_ENGINE_RUNNING)),info('Engine health',vehicle_read(VEHICLE.GET_VEHICLE_ENGINE_HEALTH)),info('Plate',vehicle_read(VEHICLE.GET_VEHICLE_NUMBER_PLATE_TEXT))} end
function vehicle_tools() return {safe_action('Repair Current Vehicle',function() VEHICLE.SET_VEHICLE_FIXED(current_vehicle(true)) end),safe_action('Start Current Vehicle Engine',function() VEHICLE.SET_VEHICLE_ENGINE_ON(current_vehicle(true),true,true,false) end),safe_action('Upgrade Current Vehicle',function() local v=current_vehicle(true); VEHICLE.SET_VEHICLE_MOD_KIT(v,0); for i=0,49 do local n=VEHICLE.GET_NUM_VEHICLE_MODS(v,i); if n>0 then VEHICLE.SET_VEHICLE_MOD(v,i,n-1,false) end end end),info('Bring Active Personal Vehicle','Legacy reference unavailable')} end
function feature.clean_label(value)
    if type(value)~='string' then return nil end
    value=value:gsub('~[^~]*~',''):gsub('%c',' '):gsub('^%s+',''):gsub('%s+$','')
    local upper=value:upper()
    if value=='' or upper=='NULL' or upper=='STRING' or upper=='UNDEFINED' then return nil end
    return value
end
function feature.option_name(key,fallback)
    key=feature.clean_label(key); if not key then return fallback,false end
    local name=feature.clean_label(read(UI.GET_LABEL_TEXT,key))
    if name and name~=key then return name,true end
    if key:find('%s') or (key:find('%l') and not key:find('_',1,true)) then return key,true end
    return fallback,false
end
function feature.standard_name(slot,i,count,label)
    if slot==11 then return i<=4 and ('EMS Upgrade, Level '..i) or ('Engine upgrade '..i)
    elseif slot==12 then return ({'Street Brakes','Sport Brakes','Race Brakes'})[i] or ('Brake upgrade '..i)
    elseif slot==13 then return ({'Street Transmission','Sports Transmission','Race Transmission'})[i] or ('Transmission upgrade '..i)
    elseif slot==15 then return ({'Lowered Suspension','Street Suspension','Sport Suspension','Competition Suspension'})[i] or ('Suspension upgrade '..i)
    elseif slot==16 and count==5 then return 'Armour Upgrade '..(i*20)..'%'
    elseif slot==14 then return ({'Truck Horn','Cop Horn','Clown Horn'})[i] or ('Horn '..i) end
    return label..' '..i
end
function feature.part_labels(v,slot,count,label)
    local model=read(ENTITY.GET_ENTITY_MODEL,v)
    local c=feature.part_cache
    if not c or c.vehicle~=v or c.model~=model then c={vehicle=v,model=model,entries={}}; feature.part_cache=c end
    local key=slot..':'..count; local t=now(); local saved=c.entries[key]
    -- Legacy has no public wheel-category getter; refresh wheel labels periodically
    -- even when all labels resolved, so a category change made elsewhere is noticed.
    if saved and t<saved.expires then return saved.names end
    local names={[-1]=slot==-1 and 'None' or 'Stock'}; local missing=0
    for i=0,count-1 do
        local fallback=slot==-1 and ('Livery '..(i+1)) or feature.standard_name(slot,i+1,count,label)
        local raw
        if slot==-1 then raw=read(VEHICLE.GET_LIVERY_NAME,v,i) else raw=read(VEHICLE.GET_MOD_TEXT_LABEL,v,slot,i) end
        local resolved; names[i],resolved=feature.option_name(raw,fallback)
        if not resolved then missing=missing+1 end
    end
    c.entries[key]={names=names,expires=t+((missing>0 or slot==23 or slot==24) and 10000 or 60000)}
    return names
end
feature.manufacturer_paints=require('auroraui_legacy.vehicles.paint_catalog')
function feature.vehicle_name(model)
    if type(model)~='number' then return nil end
    for _,a in ipairs(spawn_catalog) do if a[5]%4294967296==model%4294967296 then return a[2] end end
    return string.format('0x%08X',math.floor(model%4294967296))
end
function tuning()
    local ok,v=pcall(current_vehicle,false); if not ok or read(VEHICLE.GET_PED_IN_VEHICLE_SEAT,v,-1,false)~=read(PLAYER.PLAYER_PED_ID) then return {info('Vehicle','Enter driver seat')} end; local out={}
    local function same() assert(current_vehicle(true)==v,'Vehicle changed'); return v end
    local function context(fn) return function() assert(current_vehicle(false)==v and read(VEHICLE.GET_PED_IN_VEHICLE_SEAT,v,-1,false)==read(PLAYER.PLAYER_PED_ID),'Vehicle changed; reopen Vehicle Tuning'); local rows={}; fn(rows); if #rows==0 then rows[1]=info('Options','Not supported for this vehicle') end; return rows end end
    local function mods(rows,slots)
        for _,m in ipairs(slots) do
            local slot,label=m[1],m[2]; local n=read(VEHICLE.GET_NUM_VEHICLE_MODS,v,slot); local i=read(VEHICLE.GET_VEHICLE_MOD,v,slot)
            if math.tointeger(n) and n>0 and n<=512 and math.tointeger(i) and i>=-1 and i<n then
                local labels=feature.part_labels(v,slot,n,label)
                rows[#rows+1]=feature.named(label,i,-1,n-1,function(k)
                    local car=same(); VEHICLE.SET_VEHICLE_MOD_KIT(car,0); assert(k<VEHICLE.GET_NUM_VEHICLE_MODS(car,slot),'Modification unavailable'); VEHICLE.SET_VEHICLE_MOD(car,slot,k,false)
                end,function(k) return labels[k] or ('Option '..(k+1)) end)
            end
        end
    end
    local function mod_toggle(rows,slot,label)
        local value=read(VEHICLE.IS_TOGGLE_MOD_ON,v,slot)
        if type(value)=='boolean' or value==0 or value==1 then rows[#rows+1]=toggle_row(label,yes(value),function(on) local car=same(); VEHICLE.SET_VEHICLE_MOD_KIT(car,0); VEHICLE.TOGGLE_VEHICLE_MOD(car,slot,on) end) end
    end
    local function swatch(row,r,g,b) row.swatch={r,g,b}; return row end
    local V=VEHICLE
    local function drafts()
        local model=read(ENTITY.GET_ENTITY_MODEL,v); local d=feature.tuning_drafts
        if not d or d.vehicle~=v or d.model~=model then d={vehicle=v,model=model,rgb={},extra={0,0},wheel=0,xenon=-1}; feature.tuning_drafts=d end
        return d
    end
    local palette={{'Black',8,8,8},{'White',240,240,240},{'Silver',155,160,170},{'Red',200,15,30},{'Pink',255,65,145},{'Purple',125,45,200},{'Blue',35,85,230},{'Cyan',0,210,230},{'Green',30,180,80},{'Yellow',255,205,20},{'Orange',240,100,15}}
    local function colors(label,setter)
        return child(label,context(function(rows)
            local d=drafts(); d.rgb[setter]=d.rgb[setter] or {125,45,200}; local rgb=d.rgb[setter]
            for i,name in ipairs({'Red','Green','Blue'}) do local k=i; rows[#rows+1]=control(name,rgb[k],0,255,function(n) rgb[k]=n end) end
            rows[#rows+1]=swatch(info('Custom RGB preview',string.format('#%02X%02X%02X',table.unpack(rgb))),table.unpack(rgb))
            rows[#rows+1]=safe_action('Apply custom RGB',function() V[setter](same(),table.unpack(rgb)); notice(label..' updated') end)
            for _,p in ipairs(palette) do local name,r,g,b=table.unpack(p); rows[#rows+1]=swatch(safe_action(name,function() V[setter](same(),r,g,b); rgb[1],rgb[2],rgb[3]=r,g,b; notice(label..': '..name) end),r,g,b) end
        end))
    end
    local function paint_actions(name,r,g,b)
        local function apply(setter) V[setter](same(),r,g,b); drafts().rgb[setter]={r,g,b}; notice(name) end
        return {swatch(info('RGB',string.format('#%02X%02X%02X',r,g,b)),r,g,b),safe_action('Apply primary colour',function() apply('SET_VEHICLE_CUSTOM_PRIMARY_COLOUR') end),safe_action('Apply secondary colour',function() apply('SET_VEHICLE_CUSTOM_SECONDARY_COLOUR') end)}
    end
    local function paint_groups(field)
        local groups,keys={},{}
        for _,a in ipairs(feature.manufacturer_paints) do local k=a[field]; if not groups[k] then groups[k]={}; keys[#keys+1]=k end; table.insert(groups[k],a) end
        table.sort(keys); local list={}
        for _,k in ipairs(keys) do local group=groups[k]; list[#list+1]=child(k..' ('..#group..')',context(function(rows)
            for _,a in ipairs(group) do rows[#rows+1]=swatch(child(a[1],function() assert(current_vehicle(false)==v,'Vehicle changed'); return paint_actions(a[1],a[4],a[5],a[6]) end),a[4],a[5],a[6]) end
        end)) end
        return list
    end
    local performance={{11,'Engine'},{12,'Brakes'},{13,'Transmission'},{15,'Suspension'},{16,'Armour'}}
    out[#out+1]=safe_action('Initialize mod kit',function() VEHICLE.SET_VEHICLE_MOD_KIT(same(),0); feature.part_cache=nil; notice('Mod kit ready') end)
    out[#out+1]=child('Performance',context(function(rows) mods(rows,performance); mod_toggle(rows,18,'Turbo'); rows[#rows+1]=safe_action('Max standard performance',function() local car=same(); V.SET_VEHICLE_MOD_KIT(car,0); for _,p in ipairs(performance) do local n=V.GET_NUM_VEHICLE_MODS(car,p[1]); if type(n)=='number' and n>0 then V.SET_VEHICLE_MOD(car,p[1],n-1,false) end end; V.TOGGLE_VEHICLE_MOD(car,18,true); notice('Performance upgrades applied') end) end))
    out[#out+1]=child('Bodywork',context(function(rows) mods(rows,{{0,'Spoiler'},{1,'Front bumper'},{2,'Rear bumper'},{3,'Side skirts'},{4,'Exhaust'},{5,'Frame / roll cage'},{6,'Grille'},{7,'Hood'},{8,'Left fender'},{9,'Right fender'},{10,'Roof'},{25,'Plate holder'},{26,'Vanity plates'},{27,'Trim design'},{28,'Ornaments'},{29,'Dashboard'},{30,'Dials'},{31,'Door speakers'},{32,'Seats'},{33,'Steering wheel'},{34,'Shifter'},{35,'Plaques'},{36,'Speakers'},{37,'Trunk'},{38,'Hydraulics'},{39,'Engine block'},{40,'Air filter'},{41,'Struts'},{42,'Arch cover'},{43,'Aerials'},{44,'Trim'},{45,'Tank'},{46,'Windows'},{48,'Livery mod'}}) end))
    out[#out+1]=child('Wheels & tyres',context(function(rows) local d=drafts(); local names={'Sport','Muscle','Lowrider','SUV','Off-road','Tuner','Bike','High end','Benny original','Benny bespoke','Open wheel','Street','Track'}; rows[#rows+1]=feature.named('Wheel category',d.wheel,0,12,function(k) local car=same(); V.SET_VEHICLE_MOD_KIT(car,0); V.SET_VEHICLE_WHEEL_TYPE(car,k); d.wheel=k; d.wheel_applied=true; feature.part_cache=nil end,function(k) return (not d.wheel_applied and 'Select: ' or '')..names[k+1] end); mods(rows,{{23,'Front wheels'},{24,'Rear wheels'}}); mod_toggle(rows,20,'Tyre smoke'); rows[#rows+1]=colors('Tyre smoke colour','SET_VEHICLE_TYRE_SMOKE_COLOR') end))
    out[#out+1]=child('Paint & finish',context(function(rows)
        rows[#rows+1]=child('Manufacturer paints',function() return {child('Browse by manufacturer',function() return paint_groups(2) end),child('Browse by shade',function() return paint_groups(3) end)} end)
        rows[#rows+1]=colors('Primary colour','SET_VEHICLE_CUSTOM_PRIMARY_COLOUR')
        rows[#rows+1]=colors('Secondary colour','SET_VEHICLE_CUSTOM_SECONDARY_COLOUR')
        rows[#rows+1]=safe_action('Clear custom primary',function() V.CLEAR_VEHICLE_CUSTOM_PRIMARY_COLOUR(same()) end)
        rows[#rows+1]=safe_action('Clear custom secondary',function() V.CLEAR_VEHICLE_CUSTOM_SECONDARY_COLOUR(same()) end)
        rows[#rows+1]=child('Pearlescent & wheel colour',context(function(paint)
            local pair=drafts().extra
            for i,name in ipairs({'Pearlescent index','Wheel colour index'}) do local k=i; paint[#paint+1]=control(name,pair[k],0,159,function(n) pair[k]=n end) end
            paint[#paint+1]=info('Colour values','Draft, not current paint')
            paint[#paint+1]=safe_action('Apply both colours',function() V.SET_VEHICLE_EXTRA_COLOURS(same(),pair[1],pair[2]); notice('Extra colours applied') end)
        end))
        local tint=read(VEHICLE.GET_VEHICLE_WINDOW_TINT,v); if math.tointeger(tint) and tint>=0 and tint<=6 then rows[#rows+1]=feature.named('Window tint',tint,0,6,function(k) VEHICLE.SET_VEHICLE_WINDOW_TINT(same(),k) end,function(k) return ({'None','Pure black','Dark smoke','Light smoke','Stock','Limo','Green'})[k+1] end) end
        local n=read(VEHICLE.GET_VEHICLE_LIVERY_COUNT,v); local i=read(VEHICLE.GET_VEHICLE_LIVERY,v)
        if math.tointeger(n) and n>0 and n<=512 and math.tointeger(i) and i>=-1 and i<n then local labels=feature.part_labels(v,-1,n,'Livery'); rows[#rows+1]=feature.named('Factory livery',i,-1,n-1,function(k) VEHICLE.SET_VEHICLE_LIVERY(same(),k) end,function(k) return labels[k] end) end
    end))
    out[#out+1]=child('Lighting',context(function(rows)
        mod_toggle(rows,22,'Xenon headlights'); local d=drafts(); local names={'Stock','White','Blue','Electric blue','Mint green','Lime green','Yellow','Golden shower','Orange','Red','Pony pink','Hot pink','Purple','Blacklight'}; rows[#rows+1]=feature.named('Xenon colour',d.xenon,-1,12,function(k) V.SET_VEHICLE_XENON_LIGHTS_COLOR(same(),k); d.xenon=k; d.xenon_applied=true end,function(k) return (not d.xenon_applied and 'Select: ' or '')..names[k+2] end); for i=0,3 do local value=read(VEHICLE.IS_VEHICLE_NEON_LIGHT_ENABLED,v,i); if type(value)=='boolean' or value==0 or value==1 then rows[#rows+1]=toggle_row(({'Left neon','Right neon','Front neon','Rear neon'})[i+1],yes(value),function(on) VEHICLE.SET_VEHICLE_NEON_LIGHT_ENABLED(same(),i,on) end) end end
        rows[#rows+1]=colors('Neon colour','SET_VEHICLE_NEON_LIGHTS_COLOR')
    end))
    out[#out+1]=child('Horns & extras',context(function(rows) mods(rows,{{14,'Horn'}}); for id=0,20 do if yes(read(V.DOES_EXTRA_EXIST,v,id)) then local on=read(V.IS_VEHICLE_EXTRA_TURNED_ON,v,id); if type(on)=='boolean' or on==0 or on==1 then rows[#rows+1]=toggle_row('Extra '..id,yes(on),function(enabled) V.SET_VEHICLE_EXTRA(same(),id,not enabled) end) end end end end))
    out[#out+1]=child('Tuning presets',context(function(rows)
        local model=math.tointeger(read(ENTITY.GET_ENTITY_MODEL,v)); if not model or not io or type(io.open)~='function' then rows[1]=info('Presets','File API or model unavailable'); return end
        model=model%4294967296
        local function integer(n,lo,hi) return type(n)=='number' and math.tointeger(n)~=nil and n>=lo and n<=hi end
        local function path(slot) return string.format('Aurora_tuning_%u_%d.txt',model,slot) end
        local function capture()
            local data={}; local function add(k,n,lo,hi) if integer(n,lo,hi) then data[k]=n end end
            for i=0,49 do if (i<17 or i>22) and i~=23 and i~=24 then local n=read(V.GET_NUM_VEHICLE_MODS,v,i); if integer(n,1,512) then add('mod'..i,read(V.GET_VEHICLE_MOD,v,i),-1,n-1) end end end
            for _,i in ipairs({18,20,22}) do local on=read(V.IS_TOGGLE_MOD_ON,v,i); if type(on)=='boolean' or on==0 or on==1 then data['toggle'..i]=yes(on) and 1 or 0 end end
            add('tint',read(V.GET_VEHICLE_WINDOW_TINT,v),0,6); local n=read(V.GET_VEHICLE_LIVERY_COUNT,v); if integer(n,1,512) then add('livery',read(V.GET_VEHICLE_LIVERY,v),-1,n-1) end
            return data
        end
        local function save(slot)
            assert(current_vehicle(false)==v,'Vehicle changed'); local data=capture(); assert(next(data),'No readable upgrades'); local lines={'AURORA_TUNING_1 '..model}; for k,n in pairs(data) do lines[#lines+1]=k..' '..n end; local f=assert(io.open(path(slot),'w')); local ok,e=f:write(table.concat(lines,'\n')..'\n'); f:close(); assert(ok,e); notice('Preset '..slot..' saved')
        end
        local function load_preset(slot)
            local f=assert(io.open(path(slot),'r'),'Preset not saved'); local raw=f:read(8193); f:close(); assert(raw and #raw<=8192,'Invalid preset size'); local data={}; local first=true
            for line in raw:gmatch('[^\r\n]+') do if first then assert(line=='AURORA_TUNING_1 '..model,'Preset model or format mismatch'); first=false else local k,n=line:match('^([%a%d]+) (-?%d+)$'); n=tonumber(n); assert(k and integer(n,-1,511) and data[k]==nil,'Invalid preset entry'); data[k]=n end end
            assert(not first and next(data),'Empty preset'); local car=same(); assert(read(ENTITY.GET_ENTITY_MODEL,car)%4294967296==model,'Vehicle model changed'); V.SET_VEHICLE_MOD_KIT(car,0)
            for i=0,49 do local n=data['mod'..i]; if (i<17 or i>22) and i~=23 and i~=24 and integer(n,-1,511) then local count=read(V.GET_NUM_VEHICLE_MODS,car,i); if integer(count,1,512) and n<count then V.SET_VEHICLE_MOD(car,i,n,false) end end end
            for _,i in ipairs({18,20,22}) do local n=data['toggle'..i]; if integer(n,0,1) then V.TOGGLE_VEHICLE_MOD(car,i,n==1) end end
            if integer(data.tint,0,6) then V.SET_VEHICLE_WINDOW_TINT(car,data.tint) end; local count=read(V.GET_VEHICLE_LIVERY_COUNT,car); if integer(count,1,512) and integer(data.livery,-1,count-1) then V.SET_VEHICLE_LIVERY(car,data.livery) end; notice('Preset '..slot..' applied')
        end
        rows[#rows+1]=info('Scope','Same model; readable upgrades only')
        for i=1,3 do rows[#rows+1]=safe_action('Save preset '..i,function() save(i) end); rows[#rows+1]=safe_action('Load preset '..i,function() load_preset(i) end) end
    end))
    return out
end
function feature.speed_settings()
    return {toggle_row('Speedometer',feature.gauge,function(v) feature.gauge=v end),feature.named('Speed unit',feature.unit,1,3,function(v) feature.unit=v end,function(v) return ({'MPH','KM/H','M/S'})[v] end),feature.named('Gauge position',feature.gauge_position,1,3,function(v) feature.gauge_position=v end,function(v) return ({'Bottom right','Bottom left','Top right'})[v] end),slider('Gauge background opacity',feature.gauge_opacity,100,240,10,function(v) feature.gauge_opacity=v end,function(v) return math.floor(v/255*100+.5)..'%' end),slider('Gauge size',feature.gauge_scale,40,100,5,function(v) feature.gauge_scale=v end,function(v) return v..'%' end)}
end
function vehicles_root() return {child('Speedometer settings',feature.speed_settings),child('Vehicle information',vehicle_info),child('Vehicle Spawner',spawner),child('Vehicle Tuning',tuning),child('Vehicle tools',vehicle_tools)} end
feature.tile_hints={['Player Basics']='Health & wanted',['Weapons & Ammo']='Inventory',['Character Customisation']='Model',['Appearance']='Clothing & props',['Saved outfits']='10 slots',['Player Animations']='Animations & movement',['Speedometer settings']='Driving HUD',['Vehicle information']='Current vehicle',['Vehicle Spawner']='Browse models',['Vehicle Tuning']='Customise your vehicle',['Vehicle tools']='Repair & upgrades',['Performance']='Engine, brakes & turbo',['Bodywork']='Exterior & interior',['Wheels & tyres']='Rims & tyre smoke',['Paint & finish']='Colours & liveries',['Lighting']='Xenon & neon',['Horns & extras']='Horn selection'}
end
