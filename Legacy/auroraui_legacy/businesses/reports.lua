-- AuroraUI Legacy business module; private business context.
return function(_ENV)

function refresh() return {label='Refresh report',action=function() M.refresh(now()); notice(M.status) end} end
function open_detail(d)
    state.report_parent={selection=state.selection,scroll=state.report_scroll}; state.business_detail=d.name; state.business_sub=nil; state.sub_stack={}; state.selection=1; state.report_scroll=1
end
function card(d)
    local v=display(d)
    if d.owned and d.group=='Production' and d.setup==1 and d.value~=nil and d.cap and d.cap>0 then v=string.format('%d%% >',math.floor(d.value/d.cap*100+.5))
    elseif d.owned and d.front and d.heat~=nil then v=d.heat..'% heat >'
    elseif d.owned and d.group=='Properties' and d.income~=nil then v=d.income..'% income >'
    elseif d.group=='Properties' then v=(d.owned==true and 'Owned' or d.owned==false and 'Not owned' or 'Unavailable')..' >' end
    return {label=d.name,value=v,kind='business',data=d,action=function() open_detail(d) end}
end
function group(label,key)
    local count=0; for _,d in ipairs(M.entries) do if d.group=='Properties' and d.owned and ((key=='fronts')==not not d.front) then count=count+1 end end
    return {label=label,value=count..' owned >',kind='submenu',action=function() state.business_section=key; state.section_parent={selection=state.selection,scroll=state.report_scroll}; state.selection=1; state.report_scroll=1 end}
end
function M.rows(cargo)
    local result={}
    for _,d in ipairs(M.entries) do
        local include=cargo and d.group=='Cargo' or not cargo and ((state.business_section=='fronts' and d.group=='Properties' and d.front) or (state.business_section=='properties' and d.group=='Properties' and not d.front) or (not state.business_section and d.group=='Production'))
        if include then result[#result+1]=card(d) end
    end
    if not cargo and not state.business_section then result[#result+1]=group('Property businesses','properties'); result[#result+1]=group('Money Fronts','fronts') end
    if #result==0 then result[1]=info('Report','Unavailable') end
    result[#result+1]=refresh()
    if not cargo and not state.business_section then result[#result+1]=subpage('All business controls','shared') elseif cargo then result[#result+1]=subpage('Warehouse tools','warehouse'); result[#result+1]=subpage('Vehicle Warehouse','vehiclewarehouse') end
    return result
end
function upgrade(v) if v==nil then return '--' end; return v and 'Installed' or 'Not installed' end
function detail_rows(d)
    local rows={info('Ownership',d.owned==nil and 'Unknown' or (d.owned and 'Owned' or 'Not owned'))}
    if d.owned or (d.name=='Acid Lab' and d.setup==1) then
        if d.location then rows[#rows+1]=info('Location',d.location) end
        if d.property~=nil then rows[#rows+1]=info('Property ID',d.property) end
        if d.group=='Production' then
            local status=d.setup==0 and 'Not set up' or d.setup==nil and 'Setup unknown' or d.value and d.cap and d.value>=d.cap and 'Full' or d.supply and d.supply<=25 and 'Low supplies' or 'Set up'
            table.insert(rows,1,info('Status',status,nil,nil,status=='Full' and 'good' or (status=='Low supplies' or status=='Not set up') and 'warning' or nil))
            if d.slot~=nil then rows[#rows+1]=info('Factory slot',d.slot) end
            rows[#rows+1]=info('Stock',stock_text(d),d.value,d.cap)
            if d.last_stock~=nil then rows[#rows+1]=info('Stock reading','Last reading; refreshing') end
            if d.name=='Nightclub' then
                rows[#rows+1]=subpage('Business controls','nightclub')
                rows[#rows+1]=info('Safe balance',money(d.safe)..' / '..money(d.safe_cap),d.safe,d.safe_cap)
                rows[#rows+1]=info('Popularity',d.popularity and string.format('%.1f%%',d.popularity/10),d.popularity,1000)
                rows[#rows+1]=info('Base warehouse value',money(d.stock_value))
                rows[#rows+1]=subpage('Warehouse goods','goods')
                rows[#rows+1]=info('Live stock',d.live)
                local mismatch,unknown=0,0
                for _,h in ipairs(d.goods or {}) do
                    if h.sync=='Mismatch' then mismatch=mismatch+1 elseif h.sync~='Equal' then unknown=unknown+1 end
                end
                rows[#rows+1]=info('Stock sync',mismatch>0 and ('Mismatch ('..mismatch..' categories)') or (unknown>0 or not d.goods or #d.goods~=7) and 'Unavailable' or 'Equal',nil,nil,mismatch>0 and 'warning' or nil)
                if d.timer~=nil then rows[#rows+1]=info('Pay timer (raw)',d.timer) end
                rows[#rows+1]={label='Set Max Popularity',action=function()
                    local ok,err=pcall(function()
                        assert(yes(read(NETWORK.IS_SESSION_STARTED)),'Online session required')
                        local slot=stat('MPPLY_LAST_MP_CHAR'); assert(slot==0 or slot==1,'Character slot unavailable'); assert(slot==M.char_slot,'Character slot changed; refresh report')
                        assert((stat('NIGHTCLUB_OWNED',slot) or 0)>0,'Nightclub not owned')
                        local hash=g_util.joaat('MP'..slot..'_CLUB_POPULARITY')
                        assert(STATS.STAT_SET_INT(hash,1000,true)~=false,'Stat write rejected')
                        assert(stat('CLUB_POPULARITY',slot)==1000,'Readback mismatch')
                        M.refresh(now()); notice('Popularity set to 100%')
                    end); if not ok then log('Popularity: '..tostring(err)); notice('Popularity failed; see log','error') end
                end}
            else
                rows[#rows+1]=info('Supplies',supply_text(d),d.supply,100,d.supply and d.supply<=25 and 'warning' or nil)
                if d.supply==nil and d.supply_raw~=nil then rows[#rows+1]=info('Raw supply reading',d.supply_raw,nil,nil,'warning') end
                if d.last_supply_age then rows[#rows+1]=info('Last valid supply reading',d.last_supply_age..'s ago') end
                if d.restock_pending then rows[#rows+1]=info('Supply delivery','Request pending') end
                rows[#rows+1]=info('Base stock value',money(d.stock_value))
                rows[#rows+1]=info('Equipment upgrade',upgrade(d.equipment))
                if d.name=='Acid Lab' then rows[#rows+1]=info('Fooligan jobs',amount(d.jobs,d.required)) else rows[#rows+1]=info('Staff upgrade',upgrade(d.staff)) end
                if d.owned==true and d.setup==1 and d.slot~=nil then
                    rows[#rows+1]=subpage('Business controls','factory')
                end

            end
        elseif d.group=='Cargo' then
            rows[#rows+1]=info('Stock',amount(d.value,d.cap),d.value,d.cap)
            for _,r in ipairs(modules[d.name].controls(d)) do rows[#rows+1]=r end
            if d.name=='Hangar' then rows[#rows+1]=easy_sale(4); rows[#rows+1]=cooldown_action('Remove Hangar Source Timer','Hangar',{'SMUG_STEAL_EASY_COOLDOWN_TIMER','SMUG_STEAL_MED_COOLDOWN_TIMER','SMUG_STEAL_HARD_COOLDOWN_TIMER'})
            else
                rows[#rows+1]=action('Instant Finish Cargo Sale',finish_cargo_sale)
                rows[#rows+1]=action('Finish Active Cargo Source Mission',finish_source)
            end
        else
            if d.metric=='Safe' then rows[#rows+1]=info('Safe / stored cash',money(d.value)..' / '..money(d.cap),d.value,d.cap); if safes[d.name] then rows[#rows+1]=subpage('Safe Management','safe:'..d.name) end end
            if d.income~=nil then rows[#rows+1]=info('Income threshold',d.income..'%',d.income,100) end
            if d.front then rows[#rows+1]=info('Heat',d.heat and d.heat..'%',d.heat,100,d.heat and d.heat>=75 and 'warning' or nil) end
            if d.timer~=nil then rows[#rows+1]=info('Pay timer (raw)',d.timer) end
            if d.front then
                local heat=prop_extra[d.name].heat; local n=d.name
                rows[#rows+1]=action('Clear Heat',function() local c=owned_now(n); assert(STATS.SET_PACKED_STAT_INT(heat,0,c)~=false,'Packed stat write rejected'); return 'Heat reset requested' end)
                if n=='Hands On Car Wash' then rows[#rows+1]=cooldown_action('Remove Car Wash Legal Work Timer',n,nil,{'T25_CW_LEG_CD'}); rows[#rows+1]=cooldown_action('Remove Car Wash Illegal Work Timer',n,nil,{'T25_CW_ILEG_CD'})
                elseif n=='Smoke on the Water' then rows[#rows+1]=cooldown_action('Remove Smoke on the Water Legal Work Timer',n,nil,{'T25_WS_LEG_CD'}); rows[#rows+1]=cooldown_action('Remove Smoke on the Water Illegal Work Timer',n,nil,{'T25_WS_ILEG_CD'})
                else rows[#rows+1]=cooldown_action('Remove Higgins Helitours Illegal Work Timer',n,nil,{'T25_HT_ILEG_CD'}) end
            elseif d.name=='Agency' then rows[#rows+1]=cooldown_action('Remove Security Contract Timer','Agency',{'FIXER_SECURITY_CONTRACT_COOLDOWN_TIME'})
            elseif d.name=='Garment Factory' then rows[#rows+1]=cooldown_action('Remove Garment Robbery Timer','Garment Factory',nil,{'HACKER24_ROBBERY_CD'})
            elseif d.name=='Vehicle Warehouse' then rows[#rows+1]=subpage('Vehicle Warehouse controls','vehiclewarehouse') end
            if d.name=='Hands On Car Wash' then
                rows[#rows+1]=info('Work earnings',money(d.duffle)..' / '..money(d.duffle_cap),d.duffle,d.duffle_cap)
                rows[#rows+1]=info('Clean work earnings',money(d.clean)); rows[#rows+1]=info('Pending dirty cash',money(d.dirty))
            elseif d.name=='Auto Shop' then rows[#rows+1]=info('Current contract',d.contract or 'Unavailable'); rows[#rows+1]=subpage('Auto Shop contract controls','autoshop')
            elseif d.name=='Salvage Yard' then
                rows[#rows+1]=subpage('Weekly robbery vehicles','salvage'); rows[#rows+1]=subpage('Robbery planning','salvageplanning'); rows[#rows+1]=subpage('Mission status','salvagestatus'); rows[#rows+1]=cooldown_action('Remove Tow Truck Timer','Salvage Yard',{1521767918})
            end
        end
    end
    rows[#rows+1]=refresh(); return rows
end
modules['Document Forgery'].detail=function(d)
    return detail_rows(d)
end
modules['Weed Farm'].detail=function(d)
    return detail_rows(d)
end
modules['Counterfeit Cash'].detail=function(d)
    return detail_rows(d)
end
modules['Meth Lab'].detail=function(d)
    return detail_rows(d)
end
modules['Cocaine Lockup'].detail=function(d)
    return detail_rows(d)
end
modules['Bunker'].detail=function(d)
    return detail_rows(d)
end
modules['Acid Lab'].detail=function(d)
    local rows=detail_rows(d)
    for _,row in ipairs(rows) do
        if row.label=='Base stock value' then row.label='Stock value (before bonuses)' end
    end
    local last=table.remove(rows)
    rows[#rows+1]=info('Ownership source',d.ownership_source)
    rows[#rows+1]=info('Lab ownership stat',d.ownership_raw)
    rows[#rows+1]=info('Factory slot 6 stat',d.ownership_slot_raw)
    rows[#rows+1]=info('Factory setup stat',d.ownership_setup_raw)
    if d.owned or d.setup==1 then
        rows[#rows+1]=info('Production timer (ms)',d.production_timer)
        rows[#rows+1]=info('Effective unit value',money(d.unit))
        rows[#rows+1]=info('Dax timer (raw)',d.dax_timer)
    end
    rows[#rows+1]=action('Log Acid Lab diagnostics',modules['Acid Lab'].read_diagnostics)
    rows[#rows+1]=last
    return rows
end
modules['Nightclub'].detail=function(d)
    return detail_rows(d)
end
modules['Agency'].detail=function(d)
    return detail_rows(d)
end
modules['Arcade'].detail=function(d)
    return detail_rows(d)
end
modules['Salvage Yard'].detail=function(d)
    return detail_rows(d)
end
modules['Bail Office'].detail=function(d)
    return detail_rows(d)
end
modules['Garment Factory'].detail=function(d)
    return detail_rows(d)
end
modules['MC Clubhouse'].detail=function(d)
    return detail_rows(d)
end
modules['CEO Office'].detail=function(d)
    return detail_rows(d)
end
modules['Vehicle Warehouse'].detail=function(d)
    return detail_rows(d)
end
modules['Auto Shop'].detail=function(d)
    return detail_rows(d)
end
modules['Hands On Car Wash'].detail=function(d)
    return detail_rows(d)
end
modules['Smoke on the Water'].detail=function(d)
    return detail_rows(d)
end
modules['Higgins Helitours'].detail=function(d)
    return detail_rows(d)
end
modules['Warehouse 1'].detail=function(d)
    return detail_rows(d)
end
modules['Warehouse 2'].detail=function(d)
    return detail_rows(d)
end
modules['Warehouse 3'].detail=function(d)
    return detail_rows(d)
end
modules['Warehouse 4'].detail=function(d)
    return detail_rows(d)
end
modules['Warehouse 5'].detail=function(d)
    return detail_rows(d)
end
modules['Hangar'].detail=function(d)
    return detail_rows(d)
end
function M.detail()
    for _,d in ipairs(M.entries) do if d.name==state.business_detail then
        if state.business_sub=='goods' then
            local result={}
            for i,h in ipairs(d.goods or {}) do local r=subpage(h.name,'hub:'..(i-1)); r.value=amount(h.stock,h.cap); r.progress=h.stock and h.cap and h.cap>0 and clamp(h.stock/h.cap,0,1) or nil; result[#result+1]=r end
            if #result==0 then result[1]=info('Warehouse stock','Unavailable') end
            result[#result+1]=refresh(); return result
        end
        if state.business_sub=='salvage' then
            local result={}
            for i,v in ipairs(d.salvage or {}) do local r=subpage('Vehicle '..i,'salvage_slot:'..i); r.value=salvage.names[v.model or 0] or 'Unavailable'; result[#result+1]=r end
            if #result==0 then result[1]=info('Weekly vehicles','Unavailable') end
            result[#result+1]=refresh(); return result
        end
        return modules[d.name].detail(d)
    end end
    return {info('Snapshot','Unavailable'),refresh()}
end
function M.tick(t)
    if t>=M.next_refresh then M.refresh(t) end
end
end
