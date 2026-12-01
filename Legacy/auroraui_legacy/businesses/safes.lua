-- AuroraUI Legacy business module; private business context.
return function(_ENV)
safes={
    ['Arcade']={'ARCADE_OWNED','ARCADE_SAFE_CASH_VALUE','ARCADE_PAY_TIME_LEFT',444},
    ['Agency']={'FIXER_HQ_OWNED','FIXER_SAFE_CASH_VALUE','FIXER_PASSIVE_PAY_TIME_LEFT',521},
    ['Bail Office']={'BAIL_OFFICE_OWNED','BAIL_SAFE_CASH_VALUE',false,533},
    ['Garment Factory']={'HACKER_DEN_OWNED','HDEN24_SAFE_CASH_VALUE','HDEN24_PAY_TIME_LEFT',545},
    ['Salvage Yard']={'SALVAGE_YARD_OWNED','SALVAGE_SAFE_CASH_VALUE','SALVAGE_PAY_TIME_LEFT',510},
    ['Nightclub']={'NIGHTCLUB_OWNED','CLUB_SAFE_CASH_VALUE','CLUB_PAY_TIME_LEFT',370},
    ['MC Clubhouse']={'PROP_CLUBHOUSE','BIKER_BAR_RESUPPLY_CASH',false,394},
    ['Hands On Car Wash']={'SB_CAR_WASH_OWNED','CWASH_SAFE_CASH_VALUE','CWASH_PAY_TIME_LEFT',false},
}
modules['Arcade'].fill_safe=function(automatic)
    local name='Arcade'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
modules['Agency'].fill_safe=function(automatic)
    local name='Agency'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
modules['Bail Office'].fill_safe=function(automatic)
    local name='Bail Office'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
modules['Garment Factory'].fill_safe=function(automatic)
    local name='Garment Factory'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
modules['Salvage Yard'].fill_safe=function(automatic)
    local name='Salvage Yard'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
modules['Nightclub'].fill_safe=function(automatic)
    local name='Nightclub'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
modules['MC Clubhouse'].fill_safe=function(automatic)
    local name='MC Clubhouse'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
modules['Hands On Car Wash'].fill_safe=function(automatic)
    local name='Hands On Car Wash'
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local def=assert(safes[name],'Safe controls unavailable'); local d=find(name)
    assert(d and d.owned and (stat(def[1],char) or 0)>0 and stat(def[1],char)==d.property,'Property ownership changed')
    local cap=d.cap; if name=='Nightclub' then cap=d.safe_cap end
    assert(integer(cap) and cap>0 and cap<=10000000,'Safe capacity unavailable')
    local cash=stat(def[2],char); assert(cash~=nil,'Safe balance unavailable')
    if cash>=cap or (automatic and cash~=0) then return 'Not needed' end
    local index=def[4] and base(pid)+def[4] or 1882652+1+pid*321+158+27+2; global(index)
    write_stat(char,def[2],cap); write_global(index,cap)
    if def[3] then write_stat(char,def[3],100) end
    return 'Safe fill requested'
end
function fill_safe(name,automatic) return assert(modules[name].fill_safe,'Unsupported safe')(automatic) end
end
