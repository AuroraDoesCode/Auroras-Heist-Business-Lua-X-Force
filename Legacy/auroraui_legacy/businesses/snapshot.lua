-- AuroraUI Legacy business module; private business context.
return function(_ENV)
M={entries={},status='Awaiting snapshot',next_refresh=0,interval=5,category=1,offset=1,scope=1}
-- Reference: Samurai's Scripts v2.0.4 (xesdoog & contributors), GPL-3.0-or-later
-- https://www.gnu.org/licenses/ ; globals_locals.lua / Factory.lua / Accessor.lua
restock_base=1673813
auto_restock,auto_character,next_auto,auto_pid={},nil,0,nil
last_stock,stock_character={},nil
last_supply={}
context, cfg = nil, nil
function supply_text(d)
    if d.supply~=nil then return tostring(d.supply)..'%' end
    if d.last_supply~=nil then return tostring(d.last_supply)..'% (last)' end
    if d.supply_raw~=nil then return 'Raw: '..tostring(d.supply_raw) end
    return 'Unavailable'
end
categories={'All','Production','Properties','Cargo'}
scope_names={'Owned / unknown','All properties'}
kinds={3,1,4,2,0,3,1,4,2,0,3,1,4,2,0,3,1,4,2,0}
capacities={16,16,16,16,16,111,42,111,16,42,42,42,42,42,42,111,111,111,111,111,42,111}
factories={{'Document Forgery',0,60},{'Weed Farm',1,80},{'Counterfeit Cash',2,40},{'Meth Lab',3,20},{'Cocaine Lockup',4,10}}
props={
    {'Agency','FIXER_HQ_OWNED','FIXER_SAFE_CASH_VALUE','MAXFIXERHQSAFESTORAGE'},
    {'Arcade','ARCADE_OWNED','ARCADE_SAFE_CASH_VALUE','MAXARCADESAFESTORAGE'},
    {'Salvage Yard','SALVAGE_YARD_OWNED','SALVAGE_SAFE_CASH_VALUE'},
    {'Bail Office','BAIL_OFFICE_OWNED','BAIL_SAFE_CASH_VALUE'},
    {'Garment Factory','HACKER_DEN_OWNED','HDEN24_SAFE_CASH_VALUE'},
    {'MC Clubhouse','PROP_CLUBHOUSE','BIKER_BAR_RESUPPLY_CASH','BIKER_PASSIVE_INCOME_BAG_LIMIT'},
    {'CEO Office','PROP_OFFICE'}, {'Vehicle Warehouse','PROP_IE_WAREHOUSE'},
    {'Auto Shop','AUTO_SHOP_OWNED'},
    {'Hands On Car Wash','SB_CAR_WASH_OWNED','CWASH_SAFE_CASH_VALUE','TYCOON_CAR_WASH_SAFE_MAX_STORAGE_AMOUNT'},
    {'Smoke on the Water','SB_WEED_SHOP_OWNED'}, {'Higgins Helitours','SB_HELI_TOURS_OWNED'}
}
hubs={'CARGO','WEAPONS','COKE','METH','WEED','FORGED_DOCUMENTS','COUNTERFEIT_CASH'}
hub_names={'Cargo','Weapons','Cocaine','Meth','Weed','Documents','Cash'}
prices={'BIKER_FAKEIDS_PRODUCT_VALUE','BIKER_WEED_PRODUCT_VALUE','BIKER_COUNTERCASH_PRODUCT_VALUE','BIKER_METH_PRODUCT_VALUE','BIKER_CRACK_PRODUCT_VALUE','GR_MANU_PRODUCT_VALUE','BIKER_ACID_PRODUCT_VALUE'}
prop_extra={['Salvage Yard']={cap=1839510301,income=51051,timer='SALVAGE_PAY_TIME_LEFT'},['Agency']={timer='FIXER_PASSIVE_PAY_TIME_LEFT'},['Arcade']={timer='ARCADE_PAY_TIME_LEFT'},['Bail Office']={cap=-1736487760},['Garment Factory']={cap=-792265290,timer='HDEN24_PAY_TIME_LEFT'},['Hands On Car Wash']={heat=24924,timer='CWASH_PAY_TIME_LEFT',location='Los Santos'},['Smoke on the Water']={heat=24925,location='Vespucci Beach'},['Higgins Helitours']={heat=24926,location='Puerto Del Sol'}}
salvage={names={
'Benefactor LM87','Lampadati Cinquemila','Överflöd Autarch','Lampadati Tigon','Dewbauchee Champion',
'Obey 10F','Benefactor SM722','Obey Omnis e-GT','Pfister Growler','Enus Deity',
'Grotti Itali RSX','Invetero Coquette D10','Enus Jubilee','Pfister Astron','Pfister Comet S2 Cabrio',
'Pegassi Torero','Grotti Cheetah Classic','Grotti Turismo Classic','Pegassi Infernus Classic','Enus Stafford',
'Grotti GT500','Lampadati Viseris','Declasse Mamba','Invetero Coquette BlackFin','Grotti Stinger GT',
'Truffade Z-Type','Classique Broadway','Declasse Vigero ZX','Bravado Buffalo STX','Hijak Ruston',
'Bravado Gauntlet Hellfire','Vapid Dominator GTT','Albany Roosevelt Valor','Ocelot Virtue (ID 34)','Benefactor Stirling GT',
'Obey Omnis','Lampadati Tropos Rallye','Ocelot Jugular','Mammoth Patriot Mil-Spec','Pegassi Toros',
'Vapid Caracara 4x4','Übermacht Sentinel Classic','BF Weevil','Dinka Blista Kanjo','Willard Eudora',
'Canis Kamacho','Annis Hellion','Vapid Ellie','Albany Hermes','Vapid Hustler',
'Grotti Turismo Omaggio','Bravado Buffalo EVX','Grotti Itali GTO Stinger TT','Ocelot Virtue (ID 54)','Pegassi Ignus',
'Pegassi Zentorno','Pfister Neon','Grotti Furia','Pegassi Zorrusso','Truffade Thrax',
'Dewbauchee Vagner','Toundra Panthere','Grotti Itali GTO','Annis S80RR','Överflöd Tyrant',
'Överflöd Entity MT','Pegassi Torero XO','Vysser Neo','Lampadati Corsita','Enus Paragon R',
'Albany Fränken Stange','Pfister Comet Safari','Fathom FR36','Karin Hotring Everon','Lampadati Komoda',
'Obey Tailgater S','Dinka Jester Classic','Dinka Jester RR','Annis Euros','Annis ZR350',
'Übermacht Cypher','Vapid Dominator ASP','Gallivanter Baller ST-D','Lampadati Casco','Declasse Drift Yosemite',
'Karin Everon','Maibatsu Penumbra FF','Albany V-STR','Vapid Dominator GT','Benefactor Schlagen GT',
'Albany Cavalcade XL','Vapid Clique','Karin Boor','Dinka Sugoi','Bravado Greenwood',
'Albany Brigham','Weeny Issi Rally','Canis Seminole Frontier','Dinka Kanjo SJ','Karin Previon',
},robberies={'Cargo Ship','Gangbanger','Duggan','Podium','McTony'},slots={
{vehicle=-1012732012,value=-1699398139,keep=-1700733442,robbery=1152433341},
{vehicle=1366330161,value=-1997104504,keep=-1547046832,robbery=852564222},
{vehicle=1806057372,value=-1704051341,keep=1830093543,robbery=552662330}
},missions={'fm_content_vehrob_cargo_ship','fm_content_vehrob_police','fm_content_vehrob_arena','fm_content_vehrob_casino_prize','fm_content_vehrob_submarine'}}
contracts={'Union Depository','Superdollar Deal','Bank Contract','ECU Job','Prison Contract','Agency Deal','Lost Contract','Data Contract'}
property_locations={
 'Paleto Bay','Mount Chiliad','Paleto Bay','Paleto Bay','Paleto Bay',
 'El Burro Heights','Downtown Vinewood','Morningwood','Vespucci Canals','Textile City',
 'Grand Senora Desert','San Chianski Mountain Range','Alamo Sea','Grand Senora Desert','Grapeseed',
 'Terminal','Elysian Island','Elysian Island','Cypress Flats','Elysian Island',
 'Grand Senora Oilfields','Grand Senora Desert','Route 68','Farmhouse','Smoke Tree Road',
 'Thomson Scrapyard','Grapeseed','Paleto Forest','Raton Canyon','Lago Zancudo','Chumash'
}

function integer(v) return type(v)=='number' and v>=0 and v<math.huge and v%1==0 end
function raw_stat(name,slot)
    local key=slot~=nil and ('MP'..slot..'_'..name) or name
    local hash=read(g_util.joaat,key)
    local v=hash~=nil and read(STATS.STAT_GET_INT,hash) or nil
    if type(v)=='number' and math.tointeger(v) then return v end
end
function stat(name,slot) local v=raw_stat(name,slot); if integer(v) then return v end end
function tunable(name,allow_zero)
    if not name then return nil end
    local hash=type(name)=='number' and name or read(g_util.joaat,name)
    local v=hash~=nil and read(g_tunables and g_tunables.get_int,hash) or nil
    if integer(v) and (v>0 or allow_zero) then return v end
end
function owned(id) if id~=nil then return id>0 end end
function ntext(v) return v~=nil and tostring(v) or '--' end
function money(v) if v==nil then return '--' end; local t=tostring(v); return '$'..(t:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,','')) end
function amount(v,cap) return ntext(v)..(cap and ' / '..cap or '') end
function entry(name,group,own,metric,value,cap,secondary)
    return {name=name,group=group,owned=own,metric=metric,value=value,cap=cap,secondary=secondary}
end
-- BUSINESS ISOLATION: each named module owns its live reads and write handlers.
-- Keep the verified implementations independent; do not consolidate them into shared business policies.
-- Shared helpers below are transport, formatting, scheduling and UI only.
modules={
    ['Document Forgery']={},
    ['Weed Farm']={},
    ['Counterfeit Cash']={},
    ['Meth Lab']={},
    ['Cocaine Lockup']={},
    ['Bunker']={},
    ['Acid Lab']={},
    ['Nightclub']={},
    ['Agency']={},
    ['Arcade']={},
    ['Salvage Yard']={},
    ['Bail Office']={},
    ['Garment Factory']={},
    ['MC Clubhouse']={},
    ['CEO Office']={},
    ['Vehicle Warehouse']={},
    ['Auto Shop']={},
    ['Hands On Car Wash']={},
    ['Smoke on the Water']={},
    ['Higgins Helitours']={},
    ['Warehouse 1']={},
    ['Warehouse 2']={},
    ['Warehouse 3']={},
    ['Warehouse 4']={},
    ['Warehouse 5']={},
    ['Hangar']={},
}
M.modules=modules
modules['Document Forgery'].snapshot=function(char,push,slot,own,cap,price,property)
    local name='Document Forgery'
    local function get(n) return stat(n,char) end
        local stock,supply,setup
        if slot~=nil then stock=get('PRODTOTALFORFACTORY'..slot); supply=raw_stat('MATTOTALFORFACTORY'..slot,char); setup=get('FACTORYSETUP'..slot) end
        -- Match Enhanced: capacity is a display target, not a validity limit for stock.
        local supply_raw=supply; if supply and (supply<0 or supply>100) then supply=nil end
        local d=push(entry(name,'Production',own,'Stock',stock,cap,supply and ('Supplies: '..supply..'%') or 'Supplies: --'))
        d.supply=supply; d.supply_raw=supply_raw; d.setup=setup; d.slot=slot; d.property=property; d.location=property_locations[property]
        if slot~=nil then
            local function installed(v) if v==0 then return false elseif v==1 then return true end end
            if slot==6 then
                d.jobs=get('AWD_CALLME'); d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
                local eq=installed(get('XM22_LAB_EQUIP_UPGRADED'))
                if eq==false then d.equipment=false elseif eq and d.jobs and d.required then d.equipment=d.jobs>=d.required end
            else
                d.equipment=installed(get(slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
                d.staff=installed(get(slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
            end
            local base=tunable(price)
            if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
                local eq,staff=0,0
                if d.equipment then eq=tunable(price..'_EQUIPMENT_UPGRADE') end
                if d.staff then staff=tunable(price..'_STAFF_UPGRADE') end
                if eq and staff then d.unit=base+eq+staff; if stock then d.stock_value=d.unit*stock end end
            end
        end
end
modules['Weed Farm'].snapshot=function(char,push,slot,own,cap,price,property)
    local name='Weed Farm'
    local function get(n) return stat(n,char) end
        local stock,supply,setup
        if slot~=nil then stock=get('PRODTOTALFORFACTORY'..slot); supply=raw_stat('MATTOTALFORFACTORY'..slot,char); setup=get('FACTORYSETUP'..slot) end
        -- Match Enhanced: capacity is a display target, not a validity limit for stock.
        local supply_raw=supply; if supply and (supply<0 or supply>100) then supply=nil end
        local d=push(entry(name,'Production',own,'Stock',stock,cap,supply and ('Supplies: '..supply..'%') or 'Supplies: --'))
        d.supply=supply; d.supply_raw=supply_raw; d.setup=setup; d.slot=slot; d.property=property; d.location=property_locations[property]
        if slot~=nil then
            local function installed(v) if v==0 then return false elseif v==1 then return true end end
            if slot==6 then
                d.jobs=get('AWD_CALLME'); d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
                local eq=installed(get('XM22_LAB_EQUIP_UPGRADED'))
                if eq==false then d.equipment=false elseif eq and d.jobs and d.required then d.equipment=d.jobs>=d.required end
            else
                d.equipment=installed(get(slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
                d.staff=installed(get(slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
            end
            local base=tunable(price)
            if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
                local eq,staff=0,0
                if d.equipment then eq=tunable(price..'_EQUIPMENT_UPGRADE') end
                if d.staff then staff=tunable(price..'_STAFF_UPGRADE') end
                if eq and staff then d.unit=base+eq+staff; if stock then d.stock_value=d.unit*stock end end
            end
        end
end
modules['Counterfeit Cash'].snapshot=function(char,push,slot,own,cap,price,property)
    local name='Counterfeit Cash'
    local function get(n) return stat(n,char) end
        local stock,supply,setup
        if slot~=nil then stock=get('PRODTOTALFORFACTORY'..slot); supply=raw_stat('MATTOTALFORFACTORY'..slot,char); setup=get('FACTORYSETUP'..slot) end
        -- Match Enhanced: capacity is a display target, not a validity limit for stock.
        local supply_raw=supply; if supply and (supply<0 or supply>100) then supply=nil end
        local d=push(entry(name,'Production',own,'Stock',stock,cap,supply and ('Supplies: '..supply..'%') or 'Supplies: --'))
        d.supply=supply; d.supply_raw=supply_raw; d.setup=setup; d.slot=slot; d.property=property; d.location=property_locations[property]
        if slot~=nil then
            local function installed(v) if v==0 then return false elseif v==1 then return true end end
            if slot==6 then
                d.jobs=get('AWD_CALLME'); d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
                local eq=installed(get('XM22_LAB_EQUIP_UPGRADED'))
                if eq==false then d.equipment=false elseif eq and d.jobs and d.required then d.equipment=d.jobs>=d.required end
            else
                d.equipment=installed(get(slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
                d.staff=installed(get(slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
            end
            local base=tunable(price)
            if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
                local eq,staff=0,0
                if d.equipment then eq=tunable(price..'_EQUIPMENT_UPGRADE') end
                if d.staff then staff=tunable(price..'_STAFF_UPGRADE') end
                if eq and staff then d.unit=base+eq+staff; if stock then d.stock_value=d.unit*stock end end
            end
        end
end
modules['Meth Lab'].snapshot=function(char,push,slot,own,cap,price,property)
    local name='Meth Lab'
    local function get(n) return stat(n,char) end
        local stock,supply,setup
        if slot~=nil then stock=get('PRODTOTALFORFACTORY'..slot); supply=raw_stat('MATTOTALFORFACTORY'..slot,char); setup=get('FACTORYSETUP'..slot) end
        -- Match Enhanced: capacity is a display target, not a validity limit for stock.
        local supply_raw=supply; if supply and (supply<0 or supply>100) then supply=nil end
        local d=push(entry(name,'Production',own,'Stock',stock,cap,supply and ('Supplies: '..supply..'%') or 'Supplies: --'))
        d.supply=supply; d.supply_raw=supply_raw; d.setup=setup; d.slot=slot; d.property=property; d.location=property_locations[property]
        if slot~=nil then
            local function installed(v) if v==0 then return false elseif v==1 then return true end end
            if slot==6 then
                d.jobs=get('AWD_CALLME'); d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
                local eq=installed(get('XM22_LAB_EQUIP_UPGRADED'))
                if eq==false then d.equipment=false elseif eq and d.jobs and d.required then d.equipment=d.jobs>=d.required end
            else
                d.equipment=installed(get(slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
                d.staff=installed(get(slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
            end
            local base=tunable(price)
            if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
                local eq,staff=0,0
                if d.equipment then eq=tunable(price..'_EQUIPMENT_UPGRADE') end
                if d.staff then staff=tunable(price..'_STAFF_UPGRADE') end
                if eq and staff then d.unit=base+eq+staff; if stock then d.stock_value=d.unit*stock end end
            end
        end
end
modules['Cocaine Lockup'].snapshot=function(char,push,slot,own,cap,price,property)
    local name='Cocaine Lockup'
    local function get(n) return stat(n,char) end
        local stock,supply,setup
        if slot~=nil then stock=get('PRODTOTALFORFACTORY'..slot); supply=raw_stat('MATTOTALFORFACTORY'..slot,char); setup=get('FACTORYSETUP'..slot) end
        -- Match Enhanced: capacity is a display target, not a validity limit for stock.
        local supply_raw=supply; if supply and (supply<0 or supply>100) then supply=nil end
        local d=push(entry(name,'Production',own,'Stock',stock,cap,supply and ('Supplies: '..supply..'%') or 'Supplies: --'))
        d.supply=supply; d.supply_raw=supply_raw; d.setup=setup; d.slot=slot; d.property=property; d.location=property_locations[property]
        if slot~=nil then
            local function installed(v) if v==0 then return false elseif v==1 then return true end end
            if slot==6 then
                d.jobs=get('AWD_CALLME'); d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
                local eq=installed(get('XM22_LAB_EQUIP_UPGRADED'))
                if eq==false then d.equipment=false elseif eq and d.jobs and d.required then d.equipment=d.jobs>=d.required end
            else
                d.equipment=installed(get(slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
                d.staff=installed(get(slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
            end
            local base=tunable(price)
            if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
                local eq,staff=0,0
                if d.equipment then eq=tunable(price..'_EQUIPMENT_UPGRADE') end
                if d.staff then staff=tunable(price..'_STAFF_UPGRADE') end
                if eq and staff then d.unit=base+eq+staff; if stock then d.stock_value=d.unit*stock end end
            end
        end
end
modules['Bunker'].snapshot=function(char,push,slot,own,cap,price,property)
    local name='Bunker'
    local function get(n) return stat(n,char) end
        local stock,supply,setup
        if slot~=nil then stock=get('PRODTOTALFORFACTORY'..slot); supply=raw_stat('MATTOTALFORFACTORY'..slot,char); setup=get('FACTORYSETUP'..slot) end
        -- Match Enhanced: capacity is a display target, not a validity limit for stock.
        local supply_raw=supply; if supply and (supply<0 or supply>100) then supply=nil end
        local d=push(entry(name,'Production',own,'Stock',stock,cap,supply and ('Supplies: '..supply..'%') or 'Supplies: --'))
        d.supply=supply; d.supply_raw=supply_raw; d.setup=setup; d.slot=slot; d.property=property; d.location=property_locations[property]
        if slot~=nil then
            local function installed(v) if v==0 then return false elseif v==1 then return true end end
            if slot==6 then
                d.jobs=get('AWD_CALLME'); d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
                local eq=installed(get('XM22_LAB_EQUIP_UPGRADED'))
                if eq==false then d.equipment=false elseif eq and d.jobs and d.required then d.equipment=d.jobs>=d.required end
            else
                d.equipment=installed(get(slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
                d.staff=installed(get(slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
            end
            local base=tunable(price)
            if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
                local eq,staff=0,0
                if d.equipment then eq=tunable(price..'_EQUIPMENT_UPGRADE') end
                if d.staff then staff=tunable(price..'_STAFF_UPGRADE') end
                if eq and staff then d.unit=base+eq+staff; if stock then d.stock_value=d.unit*stock end end
            end
        end
end
-- Legacy freemode.c func_26021 compares the character ownership stat to
-- func_2703(): signed JOAAT("brickade2") = -1576586413 (unsigned 2718380883).
-- SSV2 identifies this stat as XM22_LAB_OWNED. Never use stat(), which
-- rejects negative numbers, for a signed vehicle model hash.
modules['Acid Lab'].ownership=function(char)
    local primary=raw_stat('XM22_LAB_OWNED',char)
    local property=raw_stat('PROP_FAC_SLOT6',char)
    local setup=stat('FACTORYSETUP6',char)
    local hash=primary~=nil and math.tointeger(primary) or nil
    if hash==-1576586413 or hash==2718380883 then
        return true,'Brickade 6x6 ownership hash',primary,property,setup
    end
    -- Do not infer ownership from setup alone or an unrelated property ID.
    -- A zero with positive setup/property evidence is inconsistent, not a
    -- confirmed unowned business. Retain it as unknown for diagnostics.
    if hash==0 and (property==nil or property==0) and (setup==nil or setup==0) then
        return false,'No lab ownership hash',primary,property,setup
    end
    if hash~=nil and hash~=0 then
        return nil,'Unexpected ownership hash',primary,property,setup
    end
    return nil,'Ownership not confirmed',primary,property,setup
end
modules['Acid Lab'].snapshot=function(char,push,slot,own,cap,price,property)
    local name='Acid Lab'
    local confirmed,source,primary,property_id,setup_read=modules[name].ownership(char)
    own=confirmed; slot=confirmed~=false and 6 or nil
    local function get(n) return stat(n,char) end
        local stock,supply,setup
        if slot~=nil then stock=get('PRODTOTALFORFACTORY'..slot); supply=raw_stat('MATTOTALFORFACTORY'..slot,char); setup=get('FACTORYSETUP'..slot) end
        -- Match Enhanced: capacity is a display target, not a validity limit for stock.
        local supply_raw=supply; if supply and (supply<0 or supply>100) then supply=nil end
        local d=push(entry(name,'Production',own,'Stock',stock,cap,supply and ('Supplies: '..supply..'%') or 'Supplies: --'))
        d.ownership_source=source; d.ownership_raw=primary; d.ownership_slot_raw=property_id; d.ownership_setup_raw=setup_read
        d.supply=supply; d.supply_raw=supply_raw; d.setup=setup; d.slot=slot; d.property=property; d.location=property_locations[property]
        if slot~=nil then
            local function installed(v) if v==0 then return false elseif v==1 then return true end end
            if slot==6 then
                d.jobs=get('AWD_CALLME'); d.required=tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK')
                d.equipment_raw=raw_stat('XM22_LAB_EQUIP_UPGRADED',char)
                d.dax_timer=raw_stat('XM22JUGGALOWORKCDTIMER',char)
                local pid=read(PLAYER and PLAYER.PLAYER_ID)
                if integer(pid) and pid<32 and SCRIPT then
                    local timer=read(SCRIPT.GET_GLOBAL_I,1845298+1+pid*881+260+205+1+6*13+9)
                    if integer(timer) then d.production_timer=timer end
                end
                local eq=installed(get('XM22_LAB_EQUIP_UPGRADED'))
                if eq==false then d.equipment=false elseif eq and d.jobs and d.required then d.equipment=d.jobs>=d.required end
            else
                d.equipment=installed(get(slot==5 and 'BUNKER_EQUIPMENT' or 'FACTORYUPGRADES'..slot))
                d.staff=installed(get(slot==5 and 'BUNKER_STAFF' or 'FACTORYUPGRADES'..slot..'_1'))
            end
            local base=tunable(price); d.base_unit=base
            if base and d.equipment~=nil and (slot==6 or d.staff~=nil) then
                local eq,staff=0,0
                if d.equipment then eq=tunable(price..'_EQUIPMENT_UPGRADE') end
                if d.staff then staff=tunable(price..'_STAFF_UPGRADE') end
                if eq and staff then d.unit=base+eq+staff; if stock then d.stock_value=d.unit*stock end end
            end
        end
end
-- SSV2 Legacy Accessor:At(pid,881):At(260):At(321):At(8):At(1,category).
modules['Nightclub'].stock_index=function(pid,i)
    assert(integer(pid) and pid<32 and integer(i) and i<7,'Invalid nightclub context')
    return 1845298+1+pid*881+260+321+8+1+i
end
modules['Nightclub'].read_pair=function(char,pid,i)
    local index=modules['Nightclub'].stock_index(pid,i)
    local saved=raw_stat('HUB_PROD_TOTAL_'..i,char)
    local live=read(SCRIPT.GET_GLOBAL_I,index)
    local saved2=raw_stat('HUB_PROD_TOTAL_'..i,char)
    local live2=read(SCRIPT.GET_GLOBAL_I,index)
    local status
    if not integer(saved) or not integer(live) or not integer(saved2) or not integer(live2) then status='Unavailable'
    elseif saved~=saved2 or live~=live2 then status='Updating'
    elseif saved==live then status='Equal'
    else status='Mismatch' end
    return saved2,live2,status,index
end
modules['Nightclub'].snapshot=function(slot,push)
    local function get(n) return stat(n,slot) end
    local nc=get('NIGHTCLUB_OWNED'); local hub=get('BUSINESSHUB_OWNED'); local ready=nc and nc>0 and hub==nc; local total,limit=0,0; local all_stock,all_cap=true,true
    local safe,popularity; local goods={}; local total_value,value_ok=0,true
    if nc and nc>0 then
        safe=get('CLUB_SAFE_CASH_VALUE'); popularity=get('CLUB_POPULARITY')
        for i,h in ipairs(hubs) do
            local v=get('HUB_PROD_TOTAL_'..(i-1)); local cap=tunable('BB_BUSINESS_TOTAL_MAX_UNITS_'..h)
            local price=tunable('BB_BUSINESS_VALUE_'..h)
            goods[i]={name=hub_names[i],stock=v,cap=cap,price=price}
            local pid=read(PLAYER and PLAYER.PLAYER_ID)
            if ready and integer(pid) and pid<32 and SCRIPT then
                local base=1845298+1+pid*881+260+321
                local saved,live,sync,index=modules['Nightclub'].read_pair(slot,pid,i-1); local timer=read(SCRIPT.GET_GLOBAL_I,2709062+i)
                goods[i].sync=sync; goods[i].global_index=index; goods[i].raw_live=live; goods[i].raw_saved=saved
                v=integer(saved) and saved or nil; goods[i].stock=v
                local b1,b2=read(SCRIPT.GET_GLOBAL_I,base+2),read(SCRIPT.GET_GLOBAL_I,base+3)
                if integer(live) then goods[i].live=live end; if integer(timer) then goods[i].timer=timer end
                if math.tointeger(b1 or '') and math.tointeger(b2 or '') then
                    local tech=-1; for j=0,4 do local bits=j<4 and b1 or b2; local bit=j<4 and j*7+i-1 or i-1; if bits&(1<<bit)~=0 then if tech~=-1 then tech=-2; break end; tech=j end end
                    if tech~=-2 then goods[i].tech=tech end
                end
            end
            if v and price then total_value=total_value+v*price else value_ok=false end
            if v~=nil then total=total+v else all_stock=false end
            if cap then limit=limit+cap else all_cap=false end
        end
    else all_stock=false; all_cap=false end
    local d=push(entry('Nightclub','Production',owned(nc),'Stock',all_stock and total or nil,all_cap and limit or nil,'Safe: '..money(safe)))
    d.safe=safe; d.safe_cap=tunable('NIGHTCLUBMAXSAFEVALUE'); d.popularity=popularity; d.property=nc; d.goods=goods
    if nc and nc>0 then if hub~=nil then d.setup=hub==nc and 1 or 0 end; d.timer=get('CLUB_PAY_TIME_LEFT'); if value_ok then d.stock_value=total_value end; local live=0; for _,h in ipairs(goods) do if h.live==nil then live=nil; break else live=live+h.live end end; d.live=live end
end
modules['Agency'].snapshot=function(slot,push)
    local def=props[1]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Arcade'].snapshot=function(slot,push)
    local def=props[2]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Salvage Yard'].snapshot=function(slot,push)
    local def=props[3]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Bail Office'].snapshot=function(slot,push)
    local def=props[4]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Garment Factory'].snapshot=function(slot,push)
    local def=props[5]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['MC Clubhouse'].snapshot=function(slot,push)
    local def=props[6]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['CEO Office'].snapshot=function(slot,push)
    local def=props[7]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Vehicle Warehouse'].snapshot=function(slot,push)
    local def=props[8]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Auto Shop'].snapshot=function(slot,push)
    local def=props[9]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Hands On Car Wash'].snapshot=function(slot,push)
    local def=props[10]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Smoke on the Water'].snapshot=function(slot,push)
    local def=props[11]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Higgins Helitours'].snapshot=function(slot,push)
    local def=props[12]
    local function get(n) return stat(n,slot) end
        local id=get(def[2]); local own=owned(id); local cash=own and def[3] and get(def[3]) or nil
        local ex=prop_extra[def[1]] or {}; local cap=own and tunable(def[4] or ex.cap) or nil
        local p=push(entry(def[1],'Properties',own,def[3] and 'Safe' or 'Property',cash,cap,nil)); p.property=id; p.location=ex.location; p.front=ex.heat~=nil
        if own then
            if ex.timer then p.timer=get(ex.timer) end
            if ex.heat or ex.income then
                local v=read(STATS.GET_PACKED_STAT_INT,ex.heat or ex.income,slot)
                if integer(v) and v<=100 then if ex.heat then p.heat=v else p.income=v end end
            end
            if def[1]=='Salvage Yard' then
                local up=get('SALVAGE_YARD_WALL_SAFE'); if up==1 then p.cap=tunable(594814186) elseif up~=0 then p.cap=nil end
                p.salvage={}
                for i,k in ipairs(salvage.slots) do
                    local raw=tunable(k.vehicle); local valid=raw and raw>=1 and raw<=500
                    p.salvage[i]={model=valid and ((raw-1)%100+1) or nil,variant=valid and math.floor((raw-1)/100)+1 or nil,value=tunable(k.value),keep=tunable(k.keep,true),robbery=tunable(k.robbery,true),status=get('SALV23_VEHROB_STATUS'..(i-1))}
                end
            end
            if def[1]=='Vehicle Warehouse' then local count,known=0,true; for j=0,39 do local v=get('IE_WH_OWNED_VEHICLE_'..j); if v==nil then known=false elseif v~=0 then count=count+1 end end; p.vehicle_count=known and count or nil end
            if def[1]=='Auto Shop' then p.contract=contracts[(get('TUNER_CURRENT') or -2)+1] end
            if def[1]=='Hands On Car Wash' then
                p.duffle=get('CAR_WASH_DUFFEL_VALUE'); p.duffle_cap=tunable(564305888)
                local pending,until_time=get('CAR_WASH_DUFFEL_PENDING'),get('CAR_WASH_DUFFEL_POSIX'); local t=read(os.time)
                if p.duffle and pending and until_time and t then local dirty=t<until_time and pending or 0; if dirty<=p.duffle then p.dirty=dirty; p.clean=p.duffle-dirty end end
            end
        end
end
modules['Warehouse 1'].snapshot=function(slot,push)
    local i=0
    local function get(n) return stat(n,slot) end
        local id=get('PROP_WHOUSE_SLOT'..i); local cap=id and capacities[id]; local own
        if id==0 then own=false elseif cap then own=true end
        local stock=own and get('CONTOTALFORWHOUSE'..i) or nil
        if stock and cap and stock>cap then stock=nil end
        local w=push(entry('Warehouse '..(i+1),'Cargo',own,'Stock',stock,cap,nil)); w.property=id; w.slot=i
        if own then local k='MP_WHOUSE_'..(id-1); local label=read(UI.GET_LABEL_TEXT,k); w.location=type(label)=='string' and label~='NULL' and label~=k and label~='' and label or ('Property '..id) end
end
modules['Warehouse 2'].snapshot=function(slot,push)
    local i=1
    local function get(n) return stat(n,slot) end
        local id=get('PROP_WHOUSE_SLOT'..i); local cap=id and capacities[id]; local own
        if id==0 then own=false elseif cap then own=true end
        local stock=own and get('CONTOTALFORWHOUSE'..i) or nil
        if stock and cap and stock>cap then stock=nil end
        local w=push(entry('Warehouse '..(i+1),'Cargo',own,'Stock',stock,cap,nil)); w.property=id; w.slot=i
        if own then local k='MP_WHOUSE_'..(id-1); local label=read(UI.GET_LABEL_TEXT,k); w.location=type(label)=='string' and label~='NULL' and label~=k and label~='' and label or ('Property '..id) end
end
modules['Warehouse 3'].snapshot=function(slot,push)
    local i=2
    local function get(n) return stat(n,slot) end
        local id=get('PROP_WHOUSE_SLOT'..i); local cap=id and capacities[id]; local own
        if id==0 then own=false elseif cap then own=true end
        local stock=own and get('CONTOTALFORWHOUSE'..i) or nil
        if stock and cap and stock>cap then stock=nil end
        local w=push(entry('Warehouse '..(i+1),'Cargo',own,'Stock',stock,cap,nil)); w.property=id; w.slot=i
        if own then local k='MP_WHOUSE_'..(id-1); local label=read(UI.GET_LABEL_TEXT,k); w.location=type(label)=='string' and label~='NULL' and label~=k and label~='' and label or ('Property '..id) end
end
modules['Warehouse 4'].snapshot=function(slot,push)
    local i=3
    local function get(n) return stat(n,slot) end
        local id=get('PROP_WHOUSE_SLOT'..i); local cap=id and capacities[id]; local own
        if id==0 then own=false elseif cap then own=true end
        local stock=own and get('CONTOTALFORWHOUSE'..i) or nil
        if stock and cap and stock>cap then stock=nil end
        local w=push(entry('Warehouse '..(i+1),'Cargo',own,'Stock',stock,cap,nil)); w.property=id; w.slot=i
        if own then local k='MP_WHOUSE_'..(id-1); local label=read(UI.GET_LABEL_TEXT,k); w.location=type(label)=='string' and label~='NULL' and label~=k and label~='' and label or ('Property '..id) end
end
modules['Warehouse 5'].snapshot=function(slot,push)
    local i=4
    local function get(n) return stat(n,slot) end
        local id=get('PROP_WHOUSE_SLOT'..i); local cap=id and capacities[id]; local own
        if id==0 then own=false elseif cap then own=true end
        local stock=own and get('CONTOTALFORWHOUSE'..i) or nil
        if stock and cap and stock>cap then stock=nil end
        local w=push(entry('Warehouse '..(i+1),'Cargo',own,'Stock',stock,cap,nil)); w.property=id; w.slot=i
        if own then local k='MP_WHOUSE_'..(id-1); local label=read(UI.GET_LABEL_TEXT,k); w.location=type(label)=='string' and label~='NULL' and label~=k and label~='' and label or ('Property '..id) end
end
modules['Hangar'].snapshot=function(slot,push)
    local function get(n) return stat(n,slot) end
    local h=get('HANGAR_OWNED'); local own
    if h==0 then own=false elseif h and h>=1 and h<=5 then own=true end
    local stock=own and get('HANGAR_CONTRABAND_TOTAL') or nil
    if stock and stock>50 then stock=nil end
    local hangar=push(entry('Hangar','Cargo',own,'Stock',stock,50,nil)); hangar.property=h
    if own then local k='MP_HANGAR_'..h; local label=read(UI.GET_LABEL_TEXT,k); hangar.location=type(label)=='string' and label~='NULL' and label~=k and label~='' and label or (h<=2 and 'LSIA' or 'Fort Zancudo') end
end
function collect(slot)
    local char=slot
    local out={}
    local function push(d) out[#out+1]=d; return d end
    local function get(n) return stat(n,slot) end
    local slots,ids,complete={},{},true
    for i=0,4 do
        local id=get('FACTORYSLOT'..i)
        if id==nil or (id~=0 and kinds[id]==nil) then complete=false end
        if id and kinds[id]~=nil and slots[kinds[id]]==nil then slots[kinds[id]]=i; ids[kinds[id]]=id end
    end
    for j,def in ipairs(factories) do
        local i=slots[def[2]]; local own
        if i~=nil then own=true elseif complete then own=false end
        modules[def[1]].snapshot(char,push,i,own,def[3],prices[j],ids[def[2]])
    end
    local bid=get('PROP_FAC_SLOT5'); local bunker=owned(bid); modules['Bunker'].snapshot(char,push,bunker and 5 or nil,bunker,100,prices[6],bid)
    modules['Acid Lab'].snapshot(char,push,nil,nil,160,prices[7])
    modules['Nightclub'].snapshot(slot,push)
    for _,def in ipairs(props) do modules[def[1]].snapshot(slot,push) end
    for i=0,4 do modules['Warehouse '..(i+1)].snapshot(slot,push) end
    modules['Hangar'].snapshot(slot,push)
    return out
end
function M.refresh(t)
    M.next_refresh=t+M.interval*1000
    if not yes(read(NETWORK.IS_SESSION_STARTED)) then M.entries={}; M.char_slot=nil; last_stock={}; last_supply={}; stock_character=nil; M.status='Online session required'; return end
    local slot=stat('MPPLY_LAST_MP_CHAR')
    if slot~=0 and slot~=1 then M.entries={}; M.char_slot=nil; last_stock={}; last_supply={}; stock_character=nil; M.status='Character slot unavailable'; return end
    if stock_character~=slot then last_stock={}; last_supply={}; stock_character=slot end
    local ok,result=pcall(collect,slot)
    -- Recheck context before publishing to avoid mixing character data.
    if not ok then M.entries={}; M.char_slot=nil; last_stock={}; last_supply={}; stock_character=nil; M.status='Snapshot failed'; log('Business report: '..tostring(result)); return end
    if not yes(read(NETWORK.IS_SESSION_STARTED)) or stat('MPPLY_LAST_MP_CHAR')~=slot then M.entries={}; M.char_slot=nil; last_stock={}; last_supply={}; stock_character=nil; M.status='Session changed'; M.next_refresh=t+1000; return end
    -- Keep a clearly marked last observation briefly; never use it for automation.
    for _,d in ipairs(result) do
        if d.group=='Production' and d.name~='Nightclub' then
            local supply_prev=last_supply[d.name]
            if d.owned~=true or d.setup~=1 or d.slot==nil then last_supply[d.name]=nil
            elseif d.supply~=nil then last_supply[d.name]={value=d.supply,time=t,slot=d.slot,property=d.property}
            elseif supply_prev and supply_prev.slot==d.slot and supply_prev.property==d.property then
                d.last_supply=supply_prev.value; d.last_supply_age=math.max(0,math.floor((t-supply_prev.time)/1000)); M.next_refresh=math.min(M.next_refresh,t+1000)
            else last_supply[d.name]=nil end
            if d.supply_raw~=nil and (d.supply_raw<0 or d.supply_raw>100) then
                d.secondary='Supplies: '..supply_text(d)..' [raw '..d.supply_raw..']'
            else d.secondary='Supplies: '..supply_text(d) end
            if d.owned and d.slot~=nil and SCRIPT then d.restock_pending=read(SCRIPT.GET_GLOBAL_I,restock_base+1+d.slot)==1 end
            if d.restock_pending or (d.owned and d.setup==1 and d.supply==nil) then M.next_refresh=math.min(M.next_refresh,t+1000) end
            local prev=last_stock[d.name]
            if d.owned~=true or d.setup~=1 or d.slot==nil then last_stock[d.name]=nil
            elseif d.value~=nil then
                last_stock[d.name]={value=d.value,time=t,slot=d.slot,property=d.property}
            elseif prev and prev.slot==d.slot and prev.property==d.property and t>=prev.time and t-prev.time<=15000 then
                d.last_stock=prev.value
                M.next_refresh=math.min(M.next_refresh,t+1000)
            else
                last_stock[d.name]=nil
            end
        end
    end
    M.entries=result; M.char_slot=slot; M.status='MP'..slot..' | '..#result..' tracked | '..M.interval..'s refresh'
end
function stock_text(d)
    if d.value==nil and d.last_stock~=nil then return amount(d.last_stock,d.cap)..' (last)' end
    return amount(d.value,d.cap)
end
function display(d)
    if d.owned==false then return 'Not owned' end
    if d.owned==nil then return 'Unknown' end
    if d.metric=='Property' then return 'Owned' end
    if d.metric=='Safe' then return money(d.value) end
    return stock_text(d)
end
M.display=display
function info(label,value,v,cap,tone)
    return {label=label,value=value==nil and '--' or tostring(value),kind='info',progress=type(v)=='number' and type(cap)=='number' and cap>0 and clamp(v/cap,0,1) or nil,tone=tone or (v and cap and v>=cap and 'good' or nil)}
end
end
