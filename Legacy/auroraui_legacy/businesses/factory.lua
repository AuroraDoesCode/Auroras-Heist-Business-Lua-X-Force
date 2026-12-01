-- AuroraUI Legacy business module; private business context.
return function(_ENV)
modules['Document Forgery'].check_factory=function(d,char)
    assert(d.name=='Document Forgery','Wrong factory module')
    assert(d and d.owned==true and integer(d.slot) and d.slot<=6,'Factory unavailable')
    local slot=d.slot
    local id=stat(slot<5 and ('FACTORYSLOT'..slot) or slot==5 and 'PROP_FAC_SLOT5' or 'XM22_LAB_OWNED',char)
    assert(id and id>0 and (slot==6 or id==d.property),'Factory ownership changed')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local stock,supply=stat('PRODTOTALFORFACTORY'..slot,char),stat('MATTOTALFORFACTORY'..slot,char)
    assert(stock~=nil and supply~=nil,'Live reading unavailable')
    return slot,stock,supply
end
modules['Weed Farm'].check_factory=function(d,char)
    assert(d.name=='Weed Farm','Wrong factory module')
    assert(d and d.owned==true and integer(d.slot) and d.slot<=6,'Factory unavailable')
    local slot=d.slot
    local id=stat(slot<5 and ('FACTORYSLOT'..slot) or slot==5 and 'PROP_FAC_SLOT5' or 'XM22_LAB_OWNED',char)
    assert(id and id>0 and (slot==6 or id==d.property),'Factory ownership changed')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local stock,supply=stat('PRODTOTALFORFACTORY'..slot,char),stat('MATTOTALFORFACTORY'..slot,char)
    assert(stock~=nil and supply~=nil,'Live reading unavailable')
    return slot,stock,supply
end
modules['Counterfeit Cash'].check_factory=function(d,char)
    assert(d.name=='Counterfeit Cash','Wrong factory module')
    assert(d and d.owned==true and integer(d.slot) and d.slot<=6,'Factory unavailable')
    local slot=d.slot
    local id=stat(slot<5 and ('FACTORYSLOT'..slot) or slot==5 and 'PROP_FAC_SLOT5' or 'XM22_LAB_OWNED',char)
    assert(id and id>0 and (slot==6 or id==d.property),'Factory ownership changed')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local stock,supply=stat('PRODTOTALFORFACTORY'..slot,char),stat('MATTOTALFORFACTORY'..slot,char)
    assert(stock~=nil and supply~=nil,'Live reading unavailable')
    return slot,stock,supply
end
modules['Meth Lab'].check_factory=function(d,char)
    assert(d.name=='Meth Lab','Wrong factory module')
    assert(d and d.owned==true and integer(d.slot) and d.slot<=6,'Factory unavailable')
    local slot=d.slot
    local id=stat(slot<5 and ('FACTORYSLOT'..slot) or slot==5 and 'PROP_FAC_SLOT5' or 'XM22_LAB_OWNED',char)
    assert(id and id>0 and (slot==6 or id==d.property),'Factory ownership changed')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local stock,supply=stat('PRODTOTALFORFACTORY'..slot,char),stat('MATTOTALFORFACTORY'..slot,char)
    assert(stock~=nil and supply~=nil,'Live reading unavailable')
    return slot,stock,supply
end
modules['Cocaine Lockup'].check_factory=function(d,char)
    assert(d.name=='Cocaine Lockup','Wrong factory module')
    assert(d and d.owned==true and integer(d.slot) and d.slot<=6,'Factory unavailable')
    local slot=d.slot
    local id=stat(slot<5 and ('FACTORYSLOT'..slot) or slot==5 and 'PROP_FAC_SLOT5' or 'XM22_LAB_OWNED',char)
    assert(id and id>0 and (slot==6 or id==d.property),'Factory ownership changed')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local stock,supply=stat('PRODTOTALFORFACTORY'..slot,char),stat('MATTOTALFORFACTORY'..slot,char)
    assert(stock~=nil and supply~=nil,'Live reading unavailable')
    return slot,stock,supply
end
modules['Bunker'].check_factory=function(d,char)
    assert(d.name=='Bunker','Wrong factory module')
    assert(d and d.owned==true and integer(d.slot) and d.slot<=6,'Factory unavailable')
    local slot=d.slot
    local id=stat(slot<5 and ('FACTORYSLOT'..slot) or slot==5 and 'PROP_FAC_SLOT5' or 'XM22_LAB_OWNED',char)
    assert(id and id>0 and (slot==6 or id==d.property),'Factory ownership changed')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local stock,supply=stat('PRODTOTALFORFACTORY'..slot,char),stat('MATTOTALFORFACTORY'..slot,char)
    assert(stock~=nil and supply~=nil,'Live reading unavailable')
    return slot,stock,supply
end
modules['Acid Lab'].check_factory=function(d,char)
    assert(d.name=='Acid Lab','Wrong factory module')
    assert(d and d.owned==true and d.slot==6,'Acid Lab factory unavailable')
    local slot=6
    assert(modules['Acid Lab'].ownership(char)==true,'Acid Lab ownership changed')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local stock,supply=stat('PRODTOTALFORFACTORY'..slot,char),stat('MATTOTALFORFACTORY'..slot,char)
    assert(stock~=nil and supply~=nil,'Live reading unavailable')
    return slot,stock,supply
end
function check_factory(d,char) return assert(modules[d.name].check_factory,'Unsupported factory')(d,char) end
modules['Document Forgery'].produce=function(d)
    assert(d.name=='Document Forgery','Wrong factory module')
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local slot,stock,supply=check_factory(d,char)
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local i=base(pid)+205+1+slot*13+9
    if global(i)<1000 then return 'Production timer inactive' end
    write_global(i,100); return 'Production requested'
end
modules['Weed Farm'].produce=function(d)
    assert(d.name=='Weed Farm','Wrong factory module')
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local slot,stock,supply=check_factory(d,char)
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local i=base(pid)+205+1+slot*13+9
    if global(i)<1000 then return 'Production timer inactive' end
    write_global(i,100); return 'Production requested'
end
modules['Counterfeit Cash'].produce=function(d)
    assert(d.name=='Counterfeit Cash','Wrong factory module')
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local slot,stock,supply=check_factory(d,char)
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local i=base(pid)+205+1+slot*13+9
    if global(i)<1000 then return 'Production timer inactive' end
    write_global(i,100); return 'Production requested'
end
modules['Meth Lab'].produce=function(d)
    assert(d.name=='Meth Lab','Wrong factory module')
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local slot,stock,supply=check_factory(d,char)
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local i=base(pid)+205+1+slot*13+9
    if global(i)<1000 then return 'Production timer inactive' end
    write_global(i,100); return 'Production requested'
end
modules['Cocaine Lockup'].produce=function(d)
    assert(d.name=='Cocaine Lockup','Wrong factory module')
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local slot,stock,supply=check_factory(d,char)
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local i=base(pid)+205+1+slot*13+9
    if global(i)<1000 then return 'Production timer inactive' end
    write_global(i,100); return 'Production requested'
end
modules['Bunker'].produce=function(d)
    assert(d.name=='Bunker','Wrong factory module')
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local slot,stock,supply=check_factory(d,char)
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local i=base(pid)+205+1+slot*13+9
    if global(i)<1000 then return 'Production timer inactive' end
    write_global(i,100); return 'Production requested'
end
modules['Acid Lab'].produce=function(d)
    assert(d.name=='Acid Lab','Wrong factory module')
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local slot,stock,supply=check_factory(d,char)
    if modules['Acid Lab'].mission_busy() then return 'Waiting for Acid Lab mission' end
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local i=base(pid)+205+1+slot*13+9
    if global(i)<1000 then return 'Production timer inactive' end
    write_global(i,100); return 'Production requested'
end
function produce(d) return assert(modules[d.name].produce,'Unsupported factory')(d) end
end
