-- AuroraUI Legacy business module; private business context.
return function(_ENV)
modules['Warehouse 1'].source=function(d)
    assert(d.name=='Warehouse 1','Wrong cargo module')
    local char=context(); assert(char==M.char_slot,'Character changed; refresh report'); assert(d and d.owned and d.cap,'Warehouse unavailable')
    local hangar=d.name=='Hangar'; local slot=d.slot
    local id=stat(hangar and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot,char)
    assert(id and id>0 and id==d.property,'Warehouse ownership changed')
    local stock=stat(hangar and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot,char)
    assert(stock~=nil,'Cargo stock unavailable'); if stock>=d.cap then return 'Stock full' end
    local key=hangar and 'DLC22022PSTAT_BOOL3' or 'FIXERPSTAT_BOOL1'
    local bit=hangar and 9 or slot+12
    -- Use the independent five-argument masked integer binding to set only this bit.
    -- The boolean-masked native failed to resolve on the tested Legacy host.
    local hash=g_util.joaat('MP'..char..'_'..key)
    assert(type(hash)=='number' and hash~=0,'Cargo stat hash unavailable')
    local result=STATS.STAT_SET_INT_MASKED(hash,1,bit,1,true)
    assert(yes(result),'Warehouse masked integer write rejected: '..tostring(result))
    return 'Cargo source requested'
end
modules['Warehouse 2'].source=function(d)
    assert(d.name=='Warehouse 2','Wrong cargo module')
    local char=context(); assert(char==M.char_slot,'Character changed; refresh report'); assert(d and d.owned and d.cap,'Warehouse unavailable')
    local hangar=d.name=='Hangar'; local slot=d.slot
    local id=stat(hangar and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot,char)
    assert(id and id>0 and id==d.property,'Warehouse ownership changed')
    local stock=stat(hangar and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot,char)
    assert(stock~=nil,'Cargo stock unavailable'); if stock>=d.cap then return 'Stock full' end
    local key=hangar and 'DLC22022PSTAT_BOOL3' or 'FIXERPSTAT_BOOL1'
    local bit=hangar and 9 or slot+12
    -- Use the independent five-argument masked integer binding to set only this bit.
    -- The boolean-masked native failed to resolve on the tested Legacy host.
    local hash=g_util.joaat('MP'..char..'_'..key)
    assert(type(hash)=='number' and hash~=0,'Cargo stat hash unavailable')
    local result=STATS.STAT_SET_INT_MASKED(hash,1,bit,1,true)
    assert(yes(result),'Warehouse masked integer write rejected: '..tostring(result))
    return 'Cargo source requested'
end
modules['Warehouse 3'].source=function(d)
    assert(d.name=='Warehouse 3','Wrong cargo module')
    local char=context(); assert(char==M.char_slot,'Character changed; refresh report'); assert(d and d.owned and d.cap,'Warehouse unavailable')
    local hangar=d.name=='Hangar'; local slot=d.slot
    local id=stat(hangar and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot,char)
    assert(id and id>0 and id==d.property,'Warehouse ownership changed')
    local stock=stat(hangar and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot,char)
    assert(stock~=nil,'Cargo stock unavailable'); if stock>=d.cap then return 'Stock full' end
    local key=hangar and 'DLC22022PSTAT_BOOL3' or 'FIXERPSTAT_BOOL1'
    local bit=hangar and 9 or slot+12
    -- Use the independent five-argument masked integer binding to set only this bit.
    -- The boolean-masked native failed to resolve on the tested Legacy host.
    local hash=g_util.joaat('MP'..char..'_'..key)
    assert(type(hash)=='number' and hash~=0,'Cargo stat hash unavailable')
    local result=STATS.STAT_SET_INT_MASKED(hash,1,bit,1,true)
    assert(yes(result),'Warehouse masked integer write rejected: '..tostring(result))
    return 'Cargo source requested'
end
modules['Warehouse 4'].source=function(d)
    assert(d.name=='Warehouse 4','Wrong cargo module')
    local char=context(); assert(char==M.char_slot,'Character changed; refresh report'); assert(d and d.owned and d.cap,'Warehouse unavailable')
    local hangar=d.name=='Hangar'; local slot=d.slot
    local id=stat(hangar and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot,char)
    assert(id and id>0 and id==d.property,'Warehouse ownership changed')
    local stock=stat(hangar and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot,char)
    assert(stock~=nil,'Cargo stock unavailable'); if stock>=d.cap then return 'Stock full' end
    local key=hangar and 'DLC22022PSTAT_BOOL3' or 'FIXERPSTAT_BOOL1'
    local bit=hangar and 9 or slot+12
    -- Use the independent five-argument masked integer binding to set only this bit.
    -- The boolean-masked native failed to resolve on the tested Legacy host.
    local hash=g_util.joaat('MP'..char..'_'..key)
    assert(type(hash)=='number' and hash~=0,'Cargo stat hash unavailable')
    local result=STATS.STAT_SET_INT_MASKED(hash,1,bit,1,true)
    assert(yes(result),'Warehouse masked integer write rejected: '..tostring(result))
    return 'Cargo source requested'
end
modules['Warehouse 5'].source=function(d)
    assert(d.name=='Warehouse 5','Wrong cargo module')
    local char=context(); assert(char==M.char_slot,'Character changed; refresh report'); assert(d and d.owned and d.cap,'Warehouse unavailable')
    local hangar=d.name=='Hangar'; local slot=d.slot
    local id=stat(hangar and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot,char)
    assert(id and id>0 and id==d.property,'Warehouse ownership changed')
    local stock=stat(hangar and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot,char)
    assert(stock~=nil,'Cargo stock unavailable'); if stock>=d.cap then return 'Stock full' end
    local key=hangar and 'DLC22022PSTAT_BOOL3' or 'FIXERPSTAT_BOOL1'
    local bit=hangar and 9 or slot+12
    -- Use the independent five-argument masked integer binding to set only this bit.
    -- The boolean-masked native failed to resolve on the tested Legacy host.
    local hash=g_util.joaat('MP'..char..'_'..key)
    assert(type(hash)=='number' and hash~=0,'Cargo stat hash unavailable')
    local result=STATS.STAT_SET_INT_MASKED(hash,1,bit,1,true)
    assert(yes(result),'Warehouse masked integer write rejected: '..tostring(result))
    return 'Cargo source requested'
end
modules['Hangar'].source=function(d)
    assert(d.name=='Hangar','Wrong cargo module')
    local char=context(); assert(char==M.char_slot,'Character changed; refresh report'); assert(d and d.owned and d.cap,'Warehouse unavailable')
    local hangar=d.name=='Hangar'; local slot=d.slot
    local id=stat(hangar and 'HANGAR_OWNED' or 'PROP_WHOUSE_SLOT'..slot,char)
    assert(id and id>0 and id==d.property,'Warehouse ownership changed')
    local stock=stat(hangar and 'HANGAR_CONTRABAND_TOTAL' or 'CONTOTALFORWHOUSE'..slot,char)
    assert(stock~=nil,'Cargo stock unavailable'); if stock>=d.cap then return 'Stock full' end
    local key=hangar and 'DLC22022PSTAT_BOOL3' or 'FIXERPSTAT_BOOL1'
    local bit=hangar and 9 or slot+12
    -- Legacy DLL binding at RVA 0x1BBF90 validates number, boolean, number, boolean.
    assert(yes(STATS.STAT_SET_BOOL_MASKED(g_util.joaat('MP'..char..'_'..key),true,bit,true)),'Masked stat write rejected')
    return 'Cargo source requested'
end
function source(d) return assert(modules[d.name].source,'Unsupported cargo business')(d) end
end
