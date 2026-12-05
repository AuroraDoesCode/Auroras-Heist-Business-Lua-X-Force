 
local M={}
local A=require('auroraui_enhanced.heists.runtime_api')
local visual={global_read=A.global_read}
local function read(fn,...) if type(fn)=='function' then local ok,v=pcall(fn,...); if ok then return v end end end
local function number(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function log(message) require('auroraui_enhanced.mission_trace').detail('BUSINESS REPORT',message) end
local property_types = {3,1,4,2,0,3,1,4,2,0,3,1,4,2,0,3,1,4,2,0}
local capacities = {16,16,16,16,16,111,42,111,16,42,42,42,42,42,42,111,111,111,111,111,42,111}
local function stat_reader()
     
     
    local function flag(fn)
        local v=read(fn)
        if v==true or v==1 then return true end
        if v==false or v==0 then return false end
        return nil
    end
    local started=flag(NETWORK and NETWORK.IS_SESSION_STARTED)
    if started==nil then started=flag(NETWORK and NETWORK.NETWORK_IS_SESSION_STARTED) end
    assert(started~=nil, 'Online session status unavailable')
    assert(started==true, 'Online session required')
     
     
    assert(flag(NETWORK and NETWORK.NETWORK_IS_IN_TRANSITION)~=true, 'Session transition in progress')
    assert(flag(STREAMING and STREAMING.IS_PLAYER_SWITCH_IN_PROGRESS)~=true, 'Character switch in progress')
    assert(flag(NETWORK and NETWORK.NETWORK_IS_ACTIVITY_SESSION)~=true, 'Freemode report unavailable during activity')
    local slot = read(STATS.STAT_GET_INT,g_util.joaat('MPPLY_LAST_MP_CHAR'))
    assert(slot==0 or slot==1,'Character slot unavailable')
    return function(name)
        local v = read(STATS.STAT_GET_INT,g_util.joaat('MP'..slot..'_'..name))
        assert(number(v) and v%1==0,'Stat unavailable: '..name)
        return v
    end,slot
end
local businesses = {
    {name='Document Forgery',kind=0,cap=60,price='BIKER_FAKEIDS_PRODUCT_VALUE'},
    {name='Weed Farm',kind=1,cap=80,price='BIKER_WEED_PRODUCT_VALUE'},
    {name='Counterfeit Cash',kind=2,cap=40,price='BIKER_COUNTERCASH_PRODUCT_VALUE'},
    {name='Meth Lab',kind=3,cap=20,price='BIKER_METH_PRODUCT_VALUE'},
    {name='Cocaine Lockup',kind=4,cap=10,price='BIKER_CRACK_PRODUCT_VALUE'},
    {name='Bunker',cap=100,price='GR_MANU_PRODUCT_VALUE'},
    {name='Acid Lab',cap=160,price='BIKER_ACID_PRODUCT_VALUE'},
    {name='Nightclub'}
}
local hubs = {{'Cargo','CARGO'},{'Weapons','WEAPONS'},{'Cocaine','COKE'},
    {'Meth','METH'},{'Weed','WEED'},{'Documents','FORGED_DOCUMENTS'},{'Cash','COUNTERFEIT_CASH'}}
local function optional_stat(get,name)
    local ok,v=pcall(get,name)
    if ok and number(v) and v>=0 then return v end
end
local function tunable(name)
    if not g_tunables then return nil end
    local v=read(g_tunables.get_int,type(name)=='number' and name or g_util.joaat(name))
    if number(v) and v>=0 then return v end
end
 
 
 
local function cargo_value(stock,cap,hangar)
    if not number(stock) or stock%1~=0 or stock<0 or not number(cap) or stock>cap then return nil end
    if stock==0 then return 0 end
    if hangar then
        local rate
        for _,hash in ipairs({-954321460,117429930,921812958,1940564107,-2031678534,-2091681714,975965466,1382988286,2066048851}) do
            local v=tunable(hash)
            if not v or v<=0 or (rate and rate~=v) then return nil end
            rate=v
        end
        return stock*rate
    end
    for i=21,2,-1 do
        local threshold=tunable('EXEC_CONTRABAND_SALE_CRATES_THRESHOLD'..i)
        if not threshold or threshold<=0 then return nil end
        if stock>=threshold then
            local rate=tunable('EXEC_CONTRABAND_SALE_VALUE_THRESHOLD'..i)
            return rate and rate>0 and stock*rate or nil
        end
    end
    local rate=tunable('EXEC_CONTRABAND_SALE_VALUE_THRESHOLD1')
    return rate and rate>0 and stock*rate or nil
end
local function upgrade(v)
    if v==1 then return true elseif v==0 then return false end
end
local function factory_snapshot(get,def,slot)
    local d={name=def.name,cap=def.cap,owned=slot~=nil,slot=slot}
    if not d.owned then return d end
    d.setup=upgrade(optional_stat(get,'FACTORYSETUP'..slot))
    d.stock=optional_stat(get,'PRODTOTALFORFACTORY'..slot)
    d.supplies=optional_stat(get,'MATTOTALFORFACTORY'..slot)
    if slot==6 then
        d.jobs=optional_stat(get,'AWD_CALLME')
        d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
        local installed=upgrade(optional_stat(get,'XM22_LAB_EQUIP_UPGRADED'))
        if installed==false then d.equipment=false
        elseif installed==true and d.jobs and d.required then d.equipment=d.jobs>=d.required end
    else
        d.equipment=upgrade(optional_stat(get,slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
        d.staff=upgrade(optional_stat(get,slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
    end
    local base=tunable(def.price)
    if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
        local eq,staff=0,0
        if d.equipment then eq=tunable(def.price..'_EQUIPMENT_UPGRADE') end
        if d.staff then staff=tunable(def.price..'_STAFF_UPGRADE') end
        if eq and staff then d.unit=base+eq+staff; if d.stock then d.value=d.stock*d.unit end end
    end
    return d
end
function visual.nightclub_read_live(i,id)
    assert(math.tointeger(i) and i>=1 and i<=7,'Invalid warehouse category')
    id=assert(math.tointeger(id),'Player ID unavailable')
    assert(id>=0 and id<32,'Invalid player ID')
    local base=1845347+1+id*884+260+321
    local function optional(index)
        local ok,v=pcall(visual.global_read,index)
        if ok and number(v) and math.tointeger(v) then return math.tointeger(v) end
    end
    local live=optional(base+8+i)
    local timer=optional(2709197+i)
    local bits1,bits2=optional(base+2),optional(base+3)
    local floor_bits=optional(base+4)
    local tech_count=optional(base+6)
    local floors
    if floor_bits~=nil then
        floors=0
        for f=0,4 do
            if (floor_bits & (1<<f))==0 then break end
            floors=floors+1
        end
    end
    local tech,conflict,active
    if bits1~=nil and bits2~=nil then
        for t=0,4 do
            local bits=t<4 and bits1 or bits2
            local bit=t<4 and t*7+i-1 or i-1
            if (bits & (1<<bit))~=0 then
                if tech~=nil then conflict=true end
                tech=t
                local assigned=0
                for k=0,6 do
                    local pos=t<4 and t*7+k or k
                    if (bits & (1<<pos))~=0 then assigned=assigned+1 end
                end
                if assigned~=1 then conflict=true end
            end
        end
    end
    if tech~=nil and tech_count and tech_count>=1 and tech_count<=5 and tech<tech_count then
        local initialized=optional(2709178+1+tech*2+1)
        active=initialized==1
    end
     
    local max_offset=({24068,24062,24063,24064,24065,24066,24067})[i]
    local maximum=optional(262145+max_offset)
    local capacity=floors and floors>=1 and maximum and maximum>=5 and maximum%5==0 and (maximum//5)*floors or nil
    return {live=live and live>=0 and live or nil,timer=timer,tech=tech,tech_known=bits1~=nil and bits2~=nil,
        conflict=conflict,active=active,tech_count=tech_count,floors=floors,capacity=capacity}

end
local function nightclub_snapshot(get)
    local owned=get('NIGHTCLUB_OWNED'); assert(owned>=0,'Invalid property')
    local d={name='Nightclub',owned=owned>0,hubs={}}
    if not d.owned then return d end
    local hub=optional_stat(get,'BUSINESSHUB_OWNED')
    if hub~=nil then d.setup=hub==owned end
    d.safe=optional_stat(get,'CLUB_SAFE_CASH_VALUE')
    d.safe_cap=tunable('NIGHTCLUBMAXSAFEVALUE')
    d.popularity=optional_stat(get,'CLUB_POPULARITY')
    if not d.setup then return d end
    local stock,cap,value,live_total=0,0,0,0
    local stock_ok,cap_ok,value_ok,live_ok=true,true,true,true
    local id=read(PLAYER and PLAYER.PLAYER_ID)
    for i,h in ipairs(hubs) do
        local c=optional_stat(get,'HUB_PROD_TOTAL_'..(i-1))
        local u=tunable('BB_BUSINESS_VALUE_'..h[2])
        local ok,r=pcall(visual.nightclub_read_live,i,id)
        local data=ok and r or {}
        local m=data.capacity
        data.name=h[1]; data.stock=c; data.cap=m; data.value=c and u and c*u or nil
        d.hubs[i]=data
        if c then stock=stock+c else stock_ok=false end
        if m and m>0 then cap=cap+m else cap_ok=false end
        if c and u then value=value+c*u else value_ok=false end
        if data.live~=nil then live_total=live_total+data.live else live_ok=false end
        if c~=nil and data.live~=nil and c~=data.live then d.stock_mismatch=true end
    end
    d.stock=stock_ok and stock or nil
    d.live=live_ok and live_total or nil
    d.cap=cap_ok and cap or nil
    d.value=value_ok and value or nil
    return d
end
local last_acid_diagnostic
local function acid_snapshot(get,def)
    local ok,raw=pcall(get,'XM22_LAB_OWNED')
    local d
    if ok then
        d=factory_snapshot(get,def,raw~=0 and 6 or nil)
    else
        d=factory_snapshot(get,def,6)
        d.owned=nil
    end
    local setup=optional_stat(get,'FACTORYSETUP6')
    if d.owned==false and setup==1 then
        d=factory_snapshot(get,def,6)
        d.owned=nil 
    end
    local diagnostic='ownership='..tostring(raw)..' ('..type(raw)..'), setup='..tostring(setup)..', stock='..tostring(d.stock)..', supplies='..tostring(d.supplies)
    if diagnostic~=last_acid_diagnostic then
        log('Acid Lab report: '..diagnostic)
        last_acid_diagnostic=diagnostic
    end
    return d
end
local property_locations={
 'Paleto Bay','Mount Chiliad','Paleto Bay','Paleto Bay','Paleto Bay',
 'El Burro Heights','Downtown Vinewood','Morningwood','Vespucci Canals','Textile City',
 'Grand Senora Desert','San Chianski Mountain Range','Alamo Sea','Grand Senora Desert','Grapeseed',
 'Terminal','Elysian Island','Elysian Island','Cypress Flats','Elysian Island',
 'Grand Senora Oilfields','Grand Senora Desert','Route 68','Farmhouse','Smoke Tree Road',
 'Thomson Scrapyard','Grapeseed','Paleto Forest','Raton Canyon','Lago Zancudo','Chumash'
}
local function property_label(key,fallback)
    local v=read(UI and UI.GET_LABEL_TEXT,key)
    if type(v)=='string' and #v>0 and v~='NULL' and v~=key then return v end
    return fallback
end
 
 
local auto_shop={names={'Union Depository','Superdollar Deal','Bank Contract','ECU Job','Prison Contract','Agency Deal','Lost Contract','Data Contract'},
    locations={{766.5528,-677.0346},{-145.7606,-1346.8221},{-163.4841,-30.7421},{238.091,-1878.5231},{496.2674,-895.2114}}}
function auto_shop.contract_name(id)
    if id==-1 then return 'None' end
    return auto_shop.names[(id or -2)+1] or 'Unavailable'
end
 
visual.salvage=require('auroraui_enhanced.heists.salvage_catalog')
function visual.salvage_snapshot(get)
    local out={}
    for i,keys in ipairs(visual.salvage.slots) do
        local raw=tunable(keys.vehicle)
        local valid=raw and raw%1==0 and raw>=1 and raw<=500
         
        local model=valid and ((raw-1)%100+1) or nil
        local variant=valid and math.floor((raw-1)/100) or nil
        out[i]={model=model,variant=variant,value=tunable(keys.value),keep=tunable(keys.keep),robbery=tunable(keys.robbery),status=optional_stat(get,'SALV23_VEHROB_STATUS'..(i-1))}
    end
    return out
end
local property_defs={
 {name='Salvage Yard',owned='SALVAGE_YARD_OWNED',cash='SALVAGE_SAFE_CASH_VALUE',cap=1839510301,income=51051},
 {name='Hands On Car Wash',owned='SB_CAR_WASH_OWNED',cash='CWASH_SAFE_CASH_VALUE',cap='TYCOON_CAR_WASH_SAFE_MAX_STORAGE_AMOUNT',heat=24924,location='Los Santos',front=true,paytime='CWASH_PAY_TIME_LEFT'},
 {name='Smoke on the Water',owned='SB_WEED_SHOP_OWNED',heat=24925,location='Vespucci Beach',front=true},
 {name='Higgins Helitours',owned='SB_HELI_TOURS_OWNED',heat=24926,location='Puerto Del Sol',front=true},
 {name='Agency',owned='FIXER_HQ_OWNED',cash='FIXER_SAFE_CASH_VALUE',cap='MAXFIXERHQSAFESTORAGE'},
 {name='Arcade',owned='ARCADE_OWNED',cash='ARCADE_SAFE_CASH_VALUE',cap='MAXARCADESAFESTORAGE'},
 {name='Bail Office',owned='BAIL_OFFICE_OWNED',cash='BAIL_SAFE_CASH_VALUE',cap=-1736487760},
 {name='Garment Factory',owned='HACKER_DEN_OWNED',cash='HDEN24_SAFE_CASH_VALUE',cap=-792265290},
 {name='MC Clubhouse',owned='PROP_CLUBHOUSE',cash='BIKER_BAR_RESUPPLY_CASH',cap='BIKER_PASSIVE_INCOME_BAG_LIMIT'},
 {name='CEO Office',owned='PROP_OFFICE'},
 {name='Vehicle Warehouse',owned='PROP_IE_WAREHOUSE'},
 {name='Auto Shop',owned='AUTO_SHOP_OWNED',autoshop=true}
}
local function property_snapshot(get,slot,def)
    local id=optional_stat(get,def.owned)
    local d={name=def.name,property=id,location=def.location}
    if id==nil then return d end
    d.owned=id>0
    if not d.owned then return d end
    if def.name=='Salvage Yard' then d.salvage=visual.salvage_snapshot(get) end
    if def.autoshop then
        local ok,id=pcall(get,'TUNER_CURRENT')
        if ok and number(id) and id%1==0 and id>=-1 and id<=7 then d.contract=id end
    end
    if def.cash then d.safe=optional_stat(get,def.cash); d.safe_cap=tunable(def.cap) end
    if def.paytime then
        d.paytime=optional_stat(get,def.paytime)
        d.duffle=optional_stat(get,'CAR_WASH_DUFFEL_VALUE')
        d.duffle_cap=tunable(564305888)
        d.pending=optional_stat(get,'CAR_WASH_DUFFEL_PENDING')
        d.dirty_until=optional_stat(get,'CAR_WASH_DUFFEL_POSIX')
        local now=read(os and os.time)
        if number(now) and d.duffle and d.pending and d.dirty_until then
            local dirty=now<d.dirty_until and d.pending or 0
            if dirty<=d.duffle then d.dirty=dirty; d.clean=d.duffle-dirty end
        end
    end
    if def.income or def.heat then
        local v=read(STATS.GET_PACKED_STAT_INT,def.income or def.heat,slot)
        if number(v) and v%1==0 and v>=0 and v<=100 then
            if def.income then d.income=v else d.heat=v end
        end
    end
    if def.income then
        local upgraded=optional_stat(get,'SALVAGE_YARD_WALL_SAFE')
        if upgraded==1 then d.safe_cap=tunable(594814186) elseif upgraded~=0 then d.safe_cap=nil end
    end
    return d
end
local function refresh_report(which,get,char_slot)
    local ok,rows,props=pcall(function()
        local out={}
        local props={}
        local function row(fn,name)
            local success,result=pcall(fn)
            out[#out+1]=success and result or {name=name}
        end
        if which==5 then
            local slots,property_ids={},{}
            local complete=true
            for i=0,4 do
                local property=optional_stat(get,'FACTORYSLOT'..i)
                if property==nil or (property~=0 and not property_types[property]) then complete=false end
                local kind=property_types[property]
                if kind~=nil and slots[kind]==nil then slots[kind]=i; property_ids[kind]=property end
            end
            for i,def in ipairs(businesses) do
                local good,d=pcall(function()
                    if i<=5 then
                        if not slots[def.kind] and not complete then return {name=def.name,cap=def.cap} end
                        local r=factory_snapshot(get,def,slots[def.kind]); r.property=property_ids[def.kind]; r.location=property_locations[r.property]; return r
                    elseif i==6 then
                        local v=get('PROP_FAC_SLOT5'); assert(v>=0)
                        local r=factory_snapshot(get,def,v>0 and 5 or nil); r.property=v; r.location=property_locations[v]; return r
                    elseif i==7 then return acid_snapshot(get,def)
                    else return nightclub_snapshot(get) end
                end)
                if not good and i==7 then
                    local diagnostic='snapshot error: '..tostring(d)
                    if diagnostic~=last_acid_diagnostic then log('Acid Lab report: '..diagnostic); last_acid_diagnostic=diagnostic end
                end
                out[i]=good and d or {name=def.name,cap=def.cap}
            end
            for i,def in ipairs(property_defs) do
                local good,d=pcall(property_snapshot,get,char_slot,def)
                props[i]=good and d or {name=def.name}
            end
        else
            for i=0,4 do
                local name='Warehouse '..(i+1)
                row(function()
                    local id=get('PROP_WHOUSE_SLOT'..i); local cap=capacities[id]
                    local d={name=name,property=id,cap=cap,slot=i+1}
                    if id==0 then d.owned=false elseif cap then
                        d.owned=true; d.stock=optional_stat(get,'CONTOTALFORWHOUSE'..i)
                        d.location=property_label('MP_WHOUSE_'..(id-1),'Property '..id)
                        d.value=cargo_value(d.stock,d.cap,false)
                    end
                    return d
                end,name)
            end
            row(function()
                local id=get('HANGAR_OWNED'); local d={name='Hangar',property=id,cap=50,hangar=true}
                if id==0 then d.owned=false elseif id>=1 and id<=5 then
                    d.owned=true; d.stock=optional_stat(get,'HANGAR_CONTRABAND_TOTAL')
                    d.location=property_label('MP_HANGAR_'..id,id<=2 and 'LSIA' or 'Fort Zancudo')
                    d.value=cargo_value(d.stock,d.cap,true)
                end
                return d
            end,'Hangar')
        end
        return out,props
    end)
    if not ok then return nil,nil,tostring(rows) end
    return rows,props
end
function M.nightclub_snapshot()
    local get,slot=stat_reader(); local d=nightclub_snapshot(get); d.slot=slot; d.player=PLAYER.PLAYER_ID(); d.property=get("NIGHTCLUB_OWNED"); return d
end
function M.snapshot()
    local get,slot=stat_reader()
    local business,properties,err=refresh_report(5,get,slot)
    if not business then return nil,err end
    local cargo,_,err=refresh_report(6,get,slot)
    if not cargo then return nil,err end
    local _,current_slot=stat_reader()
    if slot~=current_slot then return nil,"Character changed during report" end
    local cards={}; local unknown=0
    for _,section in ipairs({{business,'Business'},{cargo,'Cargo'},{properties,'Property'}}) do
        for _,d in ipairs(section[1]) do
            if d.owned==true then d.category=section[2]; cards[#cards+1]=d
            elseif d.owned==nil then unknown=unknown+1 end
        end
    end
    return {cards=cards,unknown=unknown}
end
return M
