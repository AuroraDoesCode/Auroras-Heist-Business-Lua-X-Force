-- AuroraUI Legacy business module; private business context.
return function(_ENV)
modules['Document Forgery'].request_supplies=function(d,automatic)
    assert(d.name=='Document Forgery','Wrong factory module')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)), 'Online session required')
    local char=context()
    assert(char==M.char_slot,'Character changed; refresh report')
    local slot=d.slot
    assert(integer(slot) and slot<=6,'Invalid factory slot')
    if slot<=4 then
        local id=stat('FACTORYSLOT'..slot,char)
        assert(d.owned==true and id and id>0 and id==d.property,'Factory ownership changed')
    elseif slot==5 then
        local id=stat('PROP_FAC_SLOT5',char)
        assert(d.name=='Bunker' and id and id>0 and id==d.property,'Bunker ownership changed')
    else
        assert(d.name=='Acid Lab' and (stat('XM22_LAB_OWNED',char) or 0)>0,'Acid Lab ownership unavailable')
    end
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local supplies=stat('MATTOTALFORFACTORY'..slot,char)
    if supplies==nil or supplies>100 then return 'Waiting for valid supplies' end
    if automatic then
        local stock=stat('PRODTOTALFORFACTORY'..slot,char)
        if supplies>cfg.threshold or not stock or stock>=d.cap then return 'Not needed' end
    elseif supplies==100 then return 'Supplies already full' end
    -- SSV2 restockGlobal:At(1, idx) => base + 1 + idx.
    local index=restock_base+1+slot
    local current=SCRIPT.GET_GLOBAL_I(index)
    if current==1 then return 'Request already pending' end
    assert(current==0,'Unexpected restock flag; no write performed')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)) and stat('MPPLY_LAST_MP_CHAR')==char,'Session changed')
    assert(SCRIPT.SET_GLOBAL_I(index,1)~=false,'Restock write rejected')
    return 'Supplies requested'
end
modules['Weed Farm'].request_supplies=function(d,automatic)
    assert(d.name=='Weed Farm','Wrong factory module')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)), 'Online session required')
    local char=context()
    assert(char==M.char_slot,'Character changed; refresh report')
    local slot=d.slot
    assert(integer(slot) and slot<=6,'Invalid factory slot')
    if slot<=4 then
        local id=stat('FACTORYSLOT'..slot,char)
        assert(d.owned==true and id and id>0 and id==d.property,'Factory ownership changed')
    elseif slot==5 then
        local id=stat('PROP_FAC_SLOT5',char)
        assert(d.name=='Bunker' and id and id>0 and id==d.property,'Bunker ownership changed')
    else
        assert(d.name=='Acid Lab' and (stat('XM22_LAB_OWNED',char) or 0)>0,'Acid Lab ownership unavailable')
    end
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local supplies=stat('MATTOTALFORFACTORY'..slot,char)
    if supplies==nil or supplies>100 then return 'Waiting for valid supplies' end
    if automatic then
        local stock=stat('PRODTOTALFORFACTORY'..slot,char)
        if supplies>cfg.threshold or not stock or stock>=d.cap then return 'Not needed' end
    elseif supplies==100 then return 'Supplies already full' end
    -- SSV2 restockGlobal:At(1, idx) => base + 1 + idx.
    local index=restock_base+1+slot
    local current=SCRIPT.GET_GLOBAL_I(index)
    if current==1 then return 'Request already pending' end
    assert(current==0,'Unexpected restock flag; no write performed')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)) and stat('MPPLY_LAST_MP_CHAR')==char,'Session changed')
    assert(SCRIPT.SET_GLOBAL_I(index,1)~=false,'Restock write rejected')
    return 'Supplies requested'
end
modules['Counterfeit Cash'].request_supplies=function(d,automatic)
    assert(d.name=='Counterfeit Cash','Wrong factory module')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)), 'Online session required')
    local char=context()
    assert(char==M.char_slot,'Character changed; refresh report')
    local slot=d.slot
    assert(integer(slot) and slot<=6,'Invalid factory slot')
    if slot<=4 then
        local id=stat('FACTORYSLOT'..slot,char)
        assert(d.owned==true and id and id>0 and id==d.property,'Factory ownership changed')
    elseif slot==5 then
        local id=stat('PROP_FAC_SLOT5',char)
        assert(d.name=='Bunker' and id and id>0 and id==d.property,'Bunker ownership changed')
    else
        assert(d.name=='Acid Lab' and (stat('XM22_LAB_OWNED',char) or 0)>0,'Acid Lab ownership unavailable')
    end
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local supplies=stat('MATTOTALFORFACTORY'..slot,char)
    if supplies==nil or supplies>100 then return 'Waiting for valid supplies' end
    if automatic then
        local stock=stat('PRODTOTALFORFACTORY'..slot,char)
        if supplies>cfg.threshold or not stock or stock>=d.cap then return 'Not needed' end
    elseif supplies==100 then return 'Supplies already full' end
    -- SSV2 restockGlobal:At(1, idx) => base + 1 + idx.
    local index=restock_base+1+slot
    local current=SCRIPT.GET_GLOBAL_I(index)
    if current==1 then return 'Request already pending' end
    assert(current==0,'Unexpected restock flag; no write performed')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)) and stat('MPPLY_LAST_MP_CHAR')==char,'Session changed')
    assert(SCRIPT.SET_GLOBAL_I(index,1)~=false,'Restock write rejected')
    return 'Supplies requested'
end
modules['Meth Lab'].request_supplies=function(d,automatic)
    assert(d.name=='Meth Lab','Wrong factory module')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)), 'Online session required')
    local char=context()
    assert(char==M.char_slot,'Character changed; refresh report')
    local slot=d.slot
    assert(integer(slot) and slot<=6,'Invalid factory slot')
    if slot<=4 then
        local id=stat('FACTORYSLOT'..slot,char)
        assert(d.owned==true and id and id>0 and id==d.property,'Factory ownership changed')
    elseif slot==5 then
        local id=stat('PROP_FAC_SLOT5',char)
        assert(d.name=='Bunker' and id and id>0 and id==d.property,'Bunker ownership changed')
    else
        assert(d.name=='Acid Lab' and (stat('XM22_LAB_OWNED',char) or 0)>0,'Acid Lab ownership unavailable')
    end
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local supplies=stat('MATTOTALFORFACTORY'..slot,char)
    if supplies==nil or supplies>100 then return 'Waiting for valid supplies' end
    if automatic then
        local stock=stat('PRODTOTALFORFACTORY'..slot,char)
        if supplies>cfg.threshold or not stock or stock>=d.cap then return 'Not needed' end
    elseif supplies==100 then return 'Supplies already full' end
    -- SSV2 restockGlobal:At(1, idx) => base + 1 + idx.
    local index=restock_base+1+slot
    local current=SCRIPT.GET_GLOBAL_I(index)
    if current==1 then return 'Request already pending' end
    assert(current==0,'Unexpected restock flag; no write performed')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)) and stat('MPPLY_LAST_MP_CHAR')==char,'Session changed')
    assert(SCRIPT.SET_GLOBAL_I(index,1)~=false,'Restock write rejected')
    return 'Supplies requested'
end
modules['Cocaine Lockup'].request_supplies=function(d,automatic)
    assert(d.name=='Cocaine Lockup','Wrong factory module')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)), 'Online session required')
    local char=context()
    assert(char==M.char_slot,'Character changed; refresh report')
    local slot=d.slot
    assert(integer(slot) and slot<=6,'Invalid factory slot')
    if slot<=4 then
        local id=stat('FACTORYSLOT'..slot,char)
        assert(d.owned==true and id and id>0 and id==d.property,'Factory ownership changed')
    elseif slot==5 then
        local id=stat('PROP_FAC_SLOT5',char)
        assert(d.name=='Bunker' and id and id>0 and id==d.property,'Bunker ownership changed')
    else
        assert(d.name=='Acid Lab' and (stat('XM22_LAB_OWNED',char) or 0)>0,'Acid Lab ownership unavailable')
    end
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local supplies=stat('MATTOTALFORFACTORY'..slot,char)
    if supplies==nil or supplies>100 then return 'Waiting for valid supplies' end
    if automatic then
        local stock=stat('PRODTOTALFORFACTORY'..slot,char)
        if supplies>cfg.threshold or not stock or stock>=d.cap then return 'Not needed' end
    elseif supplies==100 then return 'Supplies already full' end
    -- SSV2 restockGlobal:At(1, idx) => base + 1 + idx.
    local index=restock_base+1+slot
    local current=SCRIPT.GET_GLOBAL_I(index)
    if current==1 then return 'Request already pending' end
    assert(current==0,'Unexpected restock flag; no write performed')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)) and stat('MPPLY_LAST_MP_CHAR')==char,'Session changed')
    assert(SCRIPT.SET_GLOBAL_I(index,1)~=false,'Restock write rejected')
    return 'Supplies requested'
end
modules['Bunker'].request_supplies=function(d,automatic)
    assert(d.name=='Bunker','Wrong factory module')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)), 'Online session required')
    local char=context()
    assert(char==M.char_slot,'Character changed; refresh report')
    local slot=d.slot
    assert(integer(slot) and slot<=6,'Invalid factory slot')
    if slot<=4 then
        local id=stat('FACTORYSLOT'..slot,char)
        assert(d.owned==true and id and id>0 and id==d.property,'Factory ownership changed')
    elseif slot==5 then
        local id=stat('PROP_FAC_SLOT5',char)
        assert(d.name=='Bunker' and id and id>0 and id==d.property,'Bunker ownership changed')
    else
        assert(d.name=='Acid Lab' and (stat('XM22_LAB_OWNED',char) or 0)>0,'Acid Lab ownership unavailable')
    end
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    local supplies=stat('MATTOTALFORFACTORY'..slot,char)
    if supplies==nil or supplies>100 then return 'Waiting for valid supplies' end
    if automatic then
        local stock=stat('PRODTOTALFORFACTORY'..slot,char)
        if supplies>cfg.threshold or not stock or stock>=d.cap then return 'Not needed' end
    elseif supplies==100 then return 'Supplies already full' end
    -- SSV2 restockGlobal:At(1, idx) => base + 1 + idx.
    local index=restock_base+1+slot
    local current=SCRIPT.GET_GLOBAL_I(index)
    if current==1 then return 'Request already pending' end
    assert(current==0,'Unexpected restock flag; no write performed')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)) and stat('MPPLY_LAST_MP_CHAR')==char,'Session changed')
    assert(SCRIPT.SET_GLOBAL_I(index,1)~=false,'Restock write rejected')
    return 'Supplies requested'
end
modules['Acid Lab'].request_supplies=function(d,automatic)
    assert(d.name=='Acid Lab','Wrong factory module')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)), 'Online session required')
    local char=context()
    assert(char==M.char_slot,'Character changed; refresh report')
    local slot=d.slot
    assert(slot==6 and d.owned==true,'Invalid Acid Lab factory')
    assert(modules['Acid Lab'].ownership(char)==true,'Acid Lab ownership unavailable')
    assert(stat('FACTORYSETUP'..slot,char)==1,'Factory not set up')
    if modules['Acid Lab'].mission_busy() then return 'Waiting for Acid Lab mission' end
    local supplies=stat('MATTOTALFORFACTORY'..slot,char)
    if supplies==nil or supplies>100 then return 'Waiting for valid supplies' end
    if automatic then
        local stock=stat('PRODTOTALFORFACTORY'..slot,char)
        if supplies>cfg.threshold or not stock or stock>=d.cap then return 'Not needed' end
    elseif supplies==100 then return 'Supplies already full' end
    -- SSV2 restockGlobal:At(1, idx) => base + 1 + idx.
    local index=restock_base+1+slot
    local current=SCRIPT.GET_GLOBAL_I(index)
    if current==1 then return 'Request already pending' end
    assert(current==0,'Unexpected restock flag; no write performed')
    assert(yes(read(NETWORK.IS_SESSION_STARTED)) and stat('MPPLY_LAST_MP_CHAR')==char,'Session changed')
    assert(SCRIPT.SET_GLOBAL_I(index,1)~=false,'Restock write rejected')
    return 'Supplies requested'
end
function request_supplies(d,automatic) return assert(modules[d.name].request_supplies,'Unsupported factory')(d,automatic) end
function supply_action(d)
    return {label='Request supplies',action=function()
        local ok,result=pcall(request_supplies,d,false)
        if ok then notice(result); M.next_refresh=0 else log(d.name..' resupply: '..tostring(result)); notice('Resupply failed; see log','error') end
    end}
end
function auto_action(d)
    local enabled=auto_restock[d.name]~=nil
    local r={label='Auto Resupply ('..cfg.threshold..'%)',kind='toggle',value=enabled and 'On' or 'Off'}
    r.action=function()
        if auto_restock[d.name] then auto_restock[d.name]=nil; notice('Auto resupply off'); return end
        local ok, char,pid=pcall(context)
        if not ok or not yes(read(NETWORK.IS_SESSION_STARTED)) or (char~=0 and char~=1) or char~=M.char_slot or d.owned~=true or d.setup~=1 then notice('Factory unavailable; refresh report','error'); return end
        if auto_character~=char or auto_pid~=pid then auto_restock={}; auto_character=char; auto_pid=pid end
        auto_restock[d.name]={slot=d.slot,property=d.property}; next_auto=0; notice('Auto resupply on')
    end
    r.change=r.action
    return r
end
function M.auto_tick(t)
    if not next(auto_restock) or t<next_auto then return end
    next_auto=t+cfg.supply*1000
    local ok,char,pid=pcall(context); if not ok or char~=auto_character or pid~=auto_pid then auto_restock={}; auto_character=nil; return end
    M.refresh(t)
    if M.char_slot~=auto_character then auto_restock={}; auto_character=nil; return end
    for _,d in ipairs(M.entries) do
        if auto_restock[d.name] then
            local bound=auto_restock[d.name]
            local ok,result=pcall(function() assert(bound.slot==d.slot and bound.property==d.property,'Factory ownership changed'); return request_supplies(d,true) end)
            if not ok then auto_restock[d.name]=nil; log(d.name..' auto resupply disabled: '..tostring(result)) end
        end
    end
end
function M.auto_guard()
    if next(auto_restock) and not yes(read(NETWORK.IS_SESSION_STARTED)) then auto_restock={}; auto_character=nil end
end
end
