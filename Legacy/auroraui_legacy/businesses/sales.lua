-- AuroraUI Legacy business module; private business context.
return function(_ENV)
sale_scripts={'gb_smuggler','gb_gunrunning','gb_contraband_sell','gb_biker_contraband_sell','business_battles_sell','fm_content_smuggler_sell','fm_content_acid_lab_sell'}
function sale_active()
    local found
    for _,n in ipairs(sale_scripts) do
        local count=active_script(n); assert(integer(count),'Sale thread status unavailable')
        if count>0 then assert(not found and count==1,'Multiple sale scripts active'); found=n end
    end
    return found
end
function business_script_host(n,pid)
    if active_script(n)~=1 then return false,'Script not unique' end
    local layout=({fm_content_cargo={player=6012,host=6010},fm_content_smuggler_sell={player=4063,host=4061}})[n]
    if layout then
        local hash=g_util.joaat(n)
        local p=read(SCRIPT.GET_LOCAL_I,hash,layout.player)
        local host=read(SCRIPT.GET_LOCAL_I,hash,layout.host)
        return p==pid and yes(host),'script='..n..'; mission player='..tostring(p)..'; local player='..tostring(pid)..'; host flag='..tostring(host)
    end
    local host=read(invoke,0x1D6A14F1F9A736FC,'call_int',n,-1,0)
    local detail='script='..n..'; global instance host='..tostring(host)..'; local player='..tostring(pid)
    if integer(host) and host<32 then return host==pid,detail end
    -- Legacy freemode missions can use the organisation owner as instance ID.
    -- Do not try an alternate instance if the first returned a valid other player.
    local boss=read(SCRIPT.GET_GLOBAL_I,1892925+1+pid*615+10+36)
    if boss~=pid then return false,detail..'; organisation owner='..tostring(boss) end
    local scoped=read(invoke,0x1D6A14F1F9A736FC,'call_int',n,pid,0)
    return scoped==pid,detail..'; owner instance host='..tostring(scoped)
end
function finish_sale(air_only,expected_script)
    local _,pid=context(); local n=sale_active(); assert(n,'No active sale'); assert(not air_only or n=='gb_smuggler','No active Hangar air sale')
    assert(not expected_script or n==expected_script,'No active Special Cargo sale')
    if n=='fm_content_acid_lab_sell' then return modules['Acid Lab'].finish_sale() end
    assert(n~='fm_content_smuggler_sell','Sale type unsupported')
    assert(n~='gb_smuggler' or air_only,'Use Finish Hangar Air Sale for a confirmed air sale')
    local hosted,detail=business_script_host(n,pid); log('Business sale host check: '..detail)
    assert(hosted,'Local player is not the verified script host: '..detail)
    local hash=g_util.joaat(n)
    local function get(i) local v=SCRIPT.GET_LOCAL_I(hash,i); assert(math.tointeger(v),'Mission local unavailable'); return v end
    local function put(i,v) assert(active_script(n)==1,'Sale thread ended'); assert(SCRIPT.SET_LOCAL_I(hash,i,v)~=false,'Mission local write rejected'); assert(get(i)==v,'Mission local readback mismatch') end
    if n=='gb_gunrunning' then
        -- SSV2 warns the forced-delivery recipe only succeeds on subtype 16.
        assert(get(1273+1)==16,'Bunker subtype not supported; original recipe may fail sale'); get(1273+816); get(1273+774); put(1273+816,1); put(1273+774,0)
    elseif n=='gb_contraband_sell' then get(575); put(575,99999)
    elseif n=='gb_biker_contraband_sell' then local target=get(736+174); assert(target>0 and target<100,'Invalid delivery target'); put(736+122,target)
    elseif n=='gb_smuggler' then
        local subtype=get(1996+2); local stage=get(1996+761); local phase=get(1996+770); local result=get(1996+771)
        assert(subtype>=15 and subtype<=25 and stage==1 and phase>0 and phase<18 and result==0,'Hangar air sale not active')
        local vehicles=get(1996+1035); assert(vehicles>0 and vehicles<=8,'Hangar vehicle count unavailable')
        local per=({[15]=2,[16]=5,[17]=5,[20]=5,[21]=3,[22]=5,[24]=2,[25]=5})[subtype] or 1
        local required=vehicles*per; local delivered=get(1996+1078)
        assert(delivered>=0 and delivered<=required,'Unexpected Hangar delivery count')
        -- Keep the original count: func_4231 divides by vehicles * deliveries/vehicle.
        -- func_237 counts each vehicle with delivery bit 6 set. Preserve the
        -- existing flags and leave acknowledgement/cleanup to the game.
        local flags=1996+6+63; assert(get(flags)==8,'Hangar vehicle flag array unavailable')
        local words={}; for i=0,vehicles-1 do
            local header=flags+1+i*3; assert(get(header)==2,'Hangar vehicle flag row unavailable')
            local word=assert(math.tointeger(SCRIPT.GET_LOCAL_I(hash,header+1)),'Hangar vehicle flags unavailable')
            assert((word&(1<<5))==0 or (word&(1<<6))~=0,'Hangar vehicle failed; cannot finish as full sale')
            words[#words+1]={header+1,word|(1<<6)}
        end
        -- Completion remains experimental until tested in each air sale variant.
        for _,w in ipairs(words) do put(w[1],w[2]) end
        put(1996+1078,required); put(1996+771,3); put(1996+770,18)
        log('Hangar air finalisation requested: '..required..' deliveries; vehicle count preserved')
    elseif n=='business_battles_sell' then
        local subtype=get(2393+28); local stage=get(2393); local result=get(2393+26)
        assert(subtype>=6 and subtype<=15 and stage==1 and result==0,'Nightclub goods sale not active')
        local required=get(2393+203); local vehicle=2393+32+1; local count=get(vehicle+30)
        assert(get(2393+31)==1 and required>0 and required<100 and count==required,'Unsupported Nightclub delivery layout')
        put(2393+202,required); put(vehicle+29,count); put(2393+25+1,4); put(2393+25,30)
    end
    return 'Sale completion requested'
end
-- Dedicated warehouse action: reuse the existing edition-specific sale handler.
function finish_cargo_sale()
    return finish_sale(false,'gb_contraband_sell')
end
function business_mission_diagnostics(n)
    local _,pid=context(); assert(active_script(n)==1,'Expected one active '..n..' script')
    local h=g_util.joaat(n)
    local fields=({
        gb_smuggler={{'subtype',1998},{'stage',2757},{'phase',2766},{'result',2767},{'vehicles',3031},{'delivered',3074}},
        business_battles_sell={{'stage',2393},{'subtype',2421},{'phase',2418},{'result',2419},{'delivered',2595},{'required',2596},{'vehicle delivered',2455},{'vehicle required',2456}},
        fm_content_cargo={{'player',6012},{'host',6010},{'flags',6031},{'stage',7328},{'result',7329}},
        fm_content_smuggler_sell={{'player',4063},{'host',4061},{'flags',4082},{'stage',4725},{'result',4726}},
    })[n]
    assert(fields,'No raw layout diagnostic for '..n)
    local values={}; for _,f in ipairs(fields) do values[#values+1]=f[1]..'='..tostring(read(SCRIPT.GET_LOCAL_I,h,f[2])) end
    local ok,detail=business_script_host(n,pid)
    log(n..': '..table.concat(values,'; ')..'; '..detail)
    return ok and 'Mission diagnostics logged; host verified' or 'Mission diagnostics logged; host unverified'
end
sale_categories={
{"Biker", false, {"BIKER_DISABLE_SELL_CONVOY", "BIKER_DISABLE_SELL_PROVEN", "BIKER_DISABLE_SELL_FRIENDS_IN_NEED", "BIKER_DISABLE_SELL_BORDER_PATROL", "BIKER_DISABLE_SELL_HELICOPTER_DROP", "BIKER_DISABLE_SELL_POSTMAN", "BIKER_DISABLE_SELL_AIR_DROP_AT_SEA", "BIKER_DISABLE_SELL_STING_OP"}},
{"Bunker", true, {"GR_AMBUSHED_AMBUSHED_WEIGHTING", "GR_HILL_CLIMB_HILL_CLIMB_WEIGHTING", "GR_ROUGH_TERRAIN_ROUGH_TERRAIN_WEIGHTING"}},
{"CEO", false, {"EXEC_DISABLE_SELL_AIRATTACKED", "EXEC_DISABLE_SELL_AIRDROP", "EXEC_DISABLE_SELL_AIRFLYLOW", "EXEC_DISABLE_SELL_AIRRESTRICTED", "EXEC_DISABLE_SELL_ATTACKED", "EXEC_DISABLE_SELL_DEFEND", "EXEC_DISABLE_SELL_NODAMAGE", "EXEC_DISABLE_SELL_SEAATTACKED", "EXEC_DISABLE_SELL_SEADEFEND", "EXEC_DISABLE_SELL_STING", "EXEC_DISABLE_SELL_STING_1", "EXEC_DISABLE_SELL_STING_2", "EXEC_DISABLE_SELL_STING_3", "EXEC_DISABLE_SELL_STING_4", "EXEC_DISABLE_SELL_STING_5", "EXEC_DISABLE_SELL_TRACKIFY"}},
{"Hangar", true, {"SMUG_SELL_HEAVY_LIFTING_WEIGHTING", "SMUG_SELL_CONTESTED_WEIGHTING", "SMUG_SELL_AGILE_DELIVERY_WEIGHTING", "SMUG_SELL_FLYING_FORTRESS_WEIGHTING", "SMUG_SELL_AIR_DELIVERY_WEIGHTING", "SMUG_SELL_AIR_POLICE_WEIGHTING", "SMUG_SELL_UNDER_THE_RADAR_WEIGHTING"}},
{"Nightclub", true, {"BB_SELL_MISSIONS_WEIGHTING_MULTI_DROP", "BB_SELL_MISSIONS_WEIGHTING_HACK_DROP", "BB_SELL_MISSIONS_WEIGHTING_ROADBLOCK", "BB_SELL_MISSIONS_WEIGHTING_PROTECT_BUYER", "BB_SELL_MISSIONS_WEIGHTING_UNDERCOVER_COPS", "BB_SELL_MISSIONS_WEIGHTING_OFFSHORE_TRANSFER", "BB_SELL_MISSIONS_WEIGHTING_NOT_A_SCRATCH", "BB_SELL_MISSIONS_WEIGHTING_FOLLOW_HELI", "BB_SELL_MISSIONS_WEIGHTING_FIND_BUYER"}},
}
originals={}
function tracked_tunable(key,value,floating)
    local hash=type(key)=='number' and key or g_util.joaat(key)
    local getter=floating and g_tunables.get_float or g_tunables.get_int
    local setter=floating and g_tunables.set_float or g_tunables.set_int
    local old=getter(hash); assert(type(old)=='number' and old==old,'Tunable unavailable')
    if not originals[key] then originals[key]={value=old,float=floating} end
    assert(setter(hash,value)~=false,'Tunable write rejected')
end
function restore_sales()
    for key,o in pairs(originals) do
        local setter=o.float and g_tunables.set_float or g_tunables.set_int
        local ok,v=pcall(setter,type(key)=='number' and key or g_util.joaat(key),o.value)
        if ok and v~=false then originals[key]=nil else log('Restore failed: '..tostring(key)) end
    end
    return not next(originals)
end
function sale_filter(cat,key,disable)
    context(); local getter=cat[2] and g_tunables.get_float or g_tunables.get_int
    local setter=cat[2] and g_tunables.set_float or g_tunables.set_int
    local h=g_util.joaat(key)
    if disable then
        tracked_tunable(key,cat[2] and 0.0 or 1,cat[2])
    elseif originals[key] then
        assert(setter(h,originals[key].value)~=false,'Restore rejected'); originals[key]=nil
    end
    return disable and 'Filter disabled' or 'Filter restored'
end
end
