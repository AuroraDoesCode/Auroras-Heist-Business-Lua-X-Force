-- AuroraUI Legacy business module; private business context.
return function(_ENV)
function subpage(label,key)
    return {label=label,kind='submenu',action=function()
        state.sub_stack=state.sub_stack or {}; state.sub_stack[#state.sub_stack+1]={key=state.business_sub,selection=state.selection,scroll=state.report_scroll}; state.business_sub=key; state.selection=1; state.report_scroll=1
    end}
end
function factory_controls(d)
    local name=d.name; local property,slot=d.property,d.slot
    local function run() local live=find(name); assert(live and live.property==property and live.slot==slot,'Factory ownership changed'); return produce(live) end
    return {auto_action(d),switch('Fast Production '..name,'prod:'..name,run,function() return cfg.production end),
        action('Read '..name..' Status',function() local f=find(name); log(name..': stock '..stock_text(f)..' supplies '..tostring(f.supply_raw)); return 'Status written to console' end),supply_action(d),action('Accelerate '..name..' Production',function() return produce(find(name)) end)}
end
function cargo_controls(d)
    local name=d.name; local property=d.property
    local function request() local live=find(name); assert(live and live.property==property,'Cargo property changed'); return source(live) end
    local last_count,stalled= nil,0
    local function fill_request()
        local live=find(name); assert(live and live.property==property,'Cargo property changed')
        if live.value==last_count then stalled=stalled+1 else stalled=0; last_count=live.value end
        assert(stalled<6,'No stock progress; restart fill if needed')
        return request()
    end
    local auto=switch('Auto fill '..name,'cargo:'..name,request,function() return cfg.cargo end)
    local toggle=auto.change; auto.change=function() jobs['fill:'..name]=nil; toggle() end; auto.action=auto.change
    return {info('Cargo type','Game default / mixed'),action('Fill '..(name=='Hangar' and 'hangar' or 'warehouse'),function() jobs['cargo:'..name]=nil; last_count=nil; stalled=0; set_job('fill:'..name,'Fill '..name,fill_request,function() return 10 end,true); return 'Fill queued' end),
        auto,info('Fill status',jobs['fill:'..name] and 'Queued / sourcing' or jobs['cargo:'..name] and 'Auto sourcing' or 'Idle'),action('Cancel pending fill',function() jobs['fill:'..name]=nil; jobs['cargo:'..name]=nil; return 'Fill cancelled' end)}
end
function safe_controls(name)
    return {action('Read '..name..' Safe Capacity',function() local d=find(name); assert(d,'Safe unavailable'); if name=='Nightclub' then return name..': '..money(d.safe)..' / '..money(d.safe_cap) end; return name..': '..money(d.value)..' / '..money(d.cap) end),
        action('Fill '..name..' Safe',function() return fill_safe(name,false) end),switch('Auto Fill '..name..' Safe','safe:'..name,function() return fill_safe(name,true) end,function() return 60 end)}
end
modules['Document Forgery'].controls=function(d)
    return factory_controls(d)
end
modules['Weed Farm'].controls=function(d)
    return factory_controls(d)
end
modules['Counterfeit Cash'].controls=function(d)
    return factory_controls(d)
end
modules['Meth Lab'].controls=function(d)
    return factory_controls(d)
end
modules['Cocaine Lockup'].controls=function(d)
    return factory_controls(d)
end
modules['Bunker'].controls=function(d)
    return factory_controls(d)
end
modules['Acid Lab'].read_diagnostics=function()
    local c,p=context(); assert(c==M.char_slot,'Character changed; refresh report')
    local index=1845298+1+p*881+260+205+1+6*13+9
    local fields={'XM22_LAB_OWNED','PROP_FAC_SLOT6','FACTORYSETUP6','PRODTOTALFORFACTORY6','MATTOTALFORFACTORY6','AWD_CALLME','XM22_LAB_EQUIP_UPGRADED','XM22JUGGALOWORKCDTIMER'}
    for _,k in ipairs(fields) do log('Acid Lab MP'..c..'_'..k..' = '..tostring(raw_stat(k,c))) end
    local own,source=modules['Acid Lab'].ownership(c)
    log('Acid Lab ownership: '..tostring(own)..' ('..source..'); expected Brickade 6x6 hash -1576586413 / 2718380883')
    -- Read-only diagnostics: the game mirrors the owned lab as factory ID 32.
    local live_slot=read(SCRIPT.GET_GLOBAL_I,1845298+1+p*881+260+205+1+6*13)
    local live_flags=read(SCRIPT.GET_GLOBAL_I,1845298+1+p*881+260+489)
    local flags=type(live_flags)=='number' and math.tointeger(live_flags) or nil
    log('Acid Lab live factory ID: '..tostring(live_slot)..'; live ownership flag: '..(flags and tostring((flags & (1 << 14))~=0) or 'unavailable'))
    log('Acid Lab production timer ['..index..'] = '..tostring(read(SCRIPT.GET_GLOBAL_I,index)))
    log('Acid Lab required jobs = '..tostring(tunable('ACID_LAB_UPGRADE_EQUIPMENT_NUM_MISSIONS_UNLOCK'))..'; base unit = '..tostring(tunable('BIKER_ACID_PRODUCT_VALUE'))..'; upgraded increment = '..tostring(tunable('BIKER_ACID_PRODUCT_VALUE_EQUIPMENT_UPGRADE')))
    return 'Acid Lab diagnostics logged'
end
modules['Acid Lab'].reset_dax=function(value)
    local c=context(); assert(c==M.char_slot,'Character changed; refresh report')
    assert(value==0 or value==-1,'Invalid timer reset')
    write_stat(c,'XM22JUGGALOWORKCDTIMER',value)
    return 'Dax timer reset requested'
end
-- Acid Lab mission observation: verified against the supplied Legacy scripts.
-- fm_content_acid_lab_source.c: func_7171 / func_7172 (lines 365416-365425)
-- fm_content_acid_lab_sell.c: func_7147 / func_7148 (lines 364082-364090)
-- Observed result=1 and stock deduction after normal sale; do not write the result or transaction.
-- Only the ten-delivery paperboy subtype has a traced progress path.
modules['Acid Lab'].source_mission=function()
    local name='fm_content_acid_lab_source'
    local count=active_script(name)
    local r={name=name,count=count}
    if count==1 then
        local hash=g_util.joaat(name)
        r.stage=read(SCRIPT.GET_LOCAL_I,hash,7883+1182)
        r.result=read(SCRIPT.GET_LOCAL_I,hash,7883+1183)
    end
    return r
end
modules['Acid Lab'].sell_mission=function()
    local name='fm_content_acid_lab_sell'
    local count=active_script(name)
    local r={name=name,count=count}
    if count==1 then
        local hash=g_util.joaat(name)
        r.stage=read(SCRIPT.GET_LOCAL_I,hash,5758+1338)
        r.result=read(SCRIPT.GET_LOCAL_I,hash,5758+1339)
        -- HUD counters are a mirror; not evidence of committed sale.
        r.required=read(SCRIPT.GET_LOCAL_I,hash,151+9)
        r.delivered=read(SCRIPT.GET_LOCAL_I,hash,151+10)
        r.subtype=read(SCRIPT.GET_LOCAL_I,hash,5758+1404)
        r.phase=read(SCRIPT.GET_LOCAL_I,hash,5758+1344)
        r.progress=read(SCRIPT.GET_LOCAL_I,hash,5758+1404+2)
        r.target=read(SCRIPT.GET_LOCAL_I,hash,5758+1404+3)
        r.flags=read(SCRIPT.GET_LOCAL_I,hash,5758+1402)
        -- func_8594: completed count is the target when the final-drop
        -- flag is set; f_1404.f_2 is a zero-based drop index, not the total.
        if r.subtype==0 and integer(r.progress) and integer(r.target) and r.target>0
            and r.progress<r.target and integer(r.flags) then
            r.completed=(r.flags & 2)~=0 and r.target or r.progress
        end
        if r.subtype==1 then
            -- func_23 and func_22: cargo count and per-cargo completion bitset.
            r.cargo_count=read(SCRIPT.GET_LOCAL_I,hash,283+19)
            r.cargo_flags=read(SCRIPT.GET_LOCAL_I,hash,5758+2+14+1)
            if r.cargo_count==1 and integer(r.cargo_flags) then
                r.completed=(r.cargo_flags & 16)~=0 and 1 or 0
            end
        end
    end
    return r
end
-- Experimental zero-delivery completion for subtype 0 and single-cargo subtype 1. The underlying
-- drop index is bounded at target-1 (func_7920); the separate delivered total
-- (func_7922) is used by the game's payment calculation (func_10303).
-- The game normally enters stage 2 on result 1 (main loop). Never write
-- the payment, stock, transaction flags or terminate the mission thread.
-- The mission refreshes bLocal_5612 from NETWORK_IS_HOST_OF_THIS_SCRIPT
-- and plLocal_5614 from PLAYER_ID in func_10745(true), every main loop.
-- This is instance-specific; the name/-1 native lookup is not.
modules['Acid Lab'].sale_host=function(p)
    local name='fm_content_acid_lab_sell'
    if active_script(name)~=1 then return false,'No unique sale thread' end
    local hash=g_util.joaat(name)
    local owner=read(SCRIPT.GET_LOCAL_I,hash,5614)
    local flag=read(SCRIPT.GET_LOCAL_I,hash,5612)
    local ok=owner==p and yes(flag)
    return ok,'mission player='..tostring(owner)..'; local player='..tostring(p)..'; host flag='..tostring(flag)
end
modules['Acid Lab'].finish_sale=function()
    local m=modules['Acid Lab']; local c,p=context()
    assert(c==M.char_slot and m.ownership(c)==true,'Acid Lab ownership/context unavailable')
    assert(stat('FACTORYSETUP6',c)==1,'Acid Lab not set up')
    assert(sale_active()=='fm_content_acid_lab_sell','No unique active Acid Lab sale')
    assert(active_script('fm_content_acid_lab_source')==0,'Source mission active or unavailable')
    local r=m.sell_mission()
    assert(r.count==1 and r.stage==1 and r.result==0,'Sale not in active delivery stage')
    local multi=r.subtype==0 and r.required==10 and r.target==10
    local single=r.subtype==1 and r.required==1 and r.cargo_count==1
    assert(multi or single,'Unsupported Acid Lab sale subtype or target')
    assert(integer(r.delivered) and r.delivered<=r.required,'Sale progress unavailable')
    if multi then
        assert(integer(r.progress) and r.progress<=9 and integer(r.flags),'Sale progress unavailable')
        assert(r.phase==1 or r.phase==2 or r.phase==3 or r.phase==4,'Collect the delivery bike and reach the active delivery phase first')
        assert(r.delivered==r.progress or ((r.flags & 2)~=0 and r.progress==9 and r.delivered==10),'HUD and authoritative delivery progress disagree')
        assert(r.phase<=2 or (r.flags & 2)~=0,'Unexpected finalisation phase')
    else
        -- Subtype 1: func_7679 counts bit 4 of each cargo record, not f_1404.f_2.
        assert(integer(r.cargo_flags),'Single-cargo flags unavailable')
        assert(integer(r.phase) and r.phase>=1 and r.phase<=5,'Reach the active single-cargo mission first')
        assert(r.delivered==((r.cargo_flags & 16)~=0 and 1 or 0),'HUD and single-cargo progress disagree')
    end
    local hosted,detail=m.sale_host(p)
    log('Acid Lab host check: '..detail)
    assert(hosted,'Local player is not the verified sale host: '..detail)
    local boss_index=1892925+1+p*615+10+36 -- func_27: sale organisation owner
    assert(read(SCRIPT.GET_GLOBAL_I,boss_index)==p,'Local player is not the sale organisation owner')
    local hash=g_util.joaat(r.name)
    local function verify_identity()
        local cc,pp=context(); assert(cc==c and pp==p,'Sale context changed')
        local hosted,detail=m.sale_host(p); assert(hosted,'Sale thread/host changed: '..detail)
        assert(read(SCRIPT.GET_GLOBAL_I,boss_index)==p,'Sale organisation changed')
    end
    local function verify()
        verify_identity()
        assert(read(SCRIPT.GET_LOCAL_I,hash,5758+1338)==1 and read(SCRIPT.GET_LOCAL_I,hash,5758+1339)==0,'Sale state changed')
    end
    local function put(i,v)
        verify(); assert(SCRIPT.SET_LOCAL_I(hash,i,v)~=false,'Acid Lab local write rejected')
        assert(read(SCRIPT.GET_LOCAL_I,hash,i)==v,'Acid Lab local readback mismatch')
    end
    verify()
    assert(read(SCRIPT.GET_LOCAL_I,hash,5758+1404)==r.subtype and read(SCRIPT.GET_LOCAL_I,hash,5758+1344)==r.phase and read(SCRIPT.GET_LOCAL_I,hash,151+10)==r.delivered and read(SCRIPT.GET_LOCAL_I,hash,151+9)==r.required,'Sale phase or progress changed; retry')
    local cargo_flag_index=5758+2+14+1
    if multi then
        assert(read(SCRIPT.GET_LOCAL_I,hash,5758+1404+2)==r.progress and read(SCRIPT.GET_LOCAL_I,hash,5758+1402)==r.flags,'Sale progress changed; retry')
    else
        assert(read(SCRIPT.GET_LOCAL_I,hash,283+19)==1 and read(SCRIPT.GET_LOCAL_I,hash,cargo_flag_index)==r.cargo_flags,'Cargo state changed; retry')
    end
    -- Keep the authoritative drop index valid. Setting bit 1 makes the
    -- game's counter mirror report target, but explicitly set the mirror
    -- before success to avoid a partial payout if stage 2 starts first.
    local ok,err=pcall(function()
        if multi then
            if r.progress~=9 then put(5758+1404+2,9) end
            if (r.flags & 2)==0 then put(5758+1402,r.flags | 2) end
        elseif (r.cargo_flags & 16)==0 then
            put(cargo_flag_index,r.cargo_flags | 16)
        end
        if read(SCRIPT.GET_LOCAL_I,hash,151+10)~=r.required then put(151+10,r.required) end
        verify()
        assert(read(SCRIPT.GET_LOCAL_I,hash,151+10)==r.required and read(SCRIPT.GET_LOCAL_I,hash,151+9)==r.required,'Full delivery total not confirmed')
        if multi then
            assert(read(SCRIPT.GET_LOCAL_I,hash,5758+1404+2)==9 and (read(SCRIPT.GET_LOCAL_I,hash,5758+1402) & 2)~=0,'Final delivery flag not confirmed')
        else
            assert((read(SCRIPT.GET_LOCAL_I,hash,cargo_flag_index) & 16)~=0,'Single-cargo delivery flag not confirmed')
        end
        -- At this point the preceding readbacks confirm both the game's
        -- authoritative completion flag and its actual delivered counter.
        log('Acid Lab internal completed='..tostring(r.required)..'/'..tostring(r.required)..'; HUD total verified; raw drop index='..tostring(multi and 9 or r.progress))
        -- The host main loop normally performs stage 1 -> 2 after result
        -- becomes nonzero. Only request stage 2 if still in stage 1.
        assert(SCRIPT.SET_LOCAL_I(hash,5758+1339,1)~=false,'Sale result write rejected')
        if active_script(r.name)==1 then
            verify_identity()
            assert(read(SCRIPT.GET_LOCAL_I,hash,5758+1339)==1,'Sale result not confirmed')
            local stage=read(SCRIPT.GET_LOCAL_I,hash,5758+1338)
            if stage==1 then
                assert(SCRIPT.SET_LOCAL_I(hash,5758+1338,2)~=false,'Sale stage write rejected')
            elseif stage~=2 and stage~=3 then
                error('Unexpected sale finalisation stage: '..tostring(stage))
            end
        end
    end)
    if not ok then
        log('Acid Lab zero-delivery completion interrupted; '..tostring(err))
        error('Acid Lab completion unconfirmed; check mission status before retry')
    end
    log('Acid Lab zero-delivery completion requested; subtype '..r.subtype..'; '..r.required..'/'..r.required..', result 1, stage 2; waiting for game transaction')
    return 'Delivery completion requested; waiting for game transaction'
end
modules['Acid Lab'].auto_finish_step=function()
    local m=modules['Acid Lab']; local r=m.sell_mission()
    if r.count==0 then m.finish_pending=nil; return end
    if r.count~=1 or m.finish_pending or r.stage~=1 or r.result~=0 then return end
    if r.phase~=1 and r.phase~=2 and not (r.subtype==1 and r.phase==3) then return end
    if not integer(r.delivered) or not integer(r.required) or r.delivered>=r.required then return end
    if r.subtype==0 then
        if r.target~=10 or r.required~=10 or r.progress~=r.delivered or not integer(r.flags) or (r.flags & 2)~=0 then return end
    elseif r.subtype==1 then
        if r.required~=1 or r.cargo_count~=1 or not integer(r.cargo_flags) or (r.cargo_flags & 16)~=0 then return end
    else return end
    m.finish_pending=true -- once per observed active mission, no retries on uncertainty
    local result=m.finish_sale(); notice(result)
end
modules['Acid Lab'].mission_busy=function()
    local a=active_script('fm_content_acid_lab_source')
    local b=active_script('fm_content_acid_lab_sell')
    -- Fail closed on missing thread information, including multiple threads.
    return a~=0 or b~=0
end
modules['Acid Lab'].mission_text=function(r)
    if not integer(r.count) then return 'Unavailable' end
    if r.count==0 then return 'Idle' end
    if r.count~=1 then return 'Multiple threads; paused' end
    local stage=({[0]='Initialising',[1]='Active',[2]='Ending',[3]='Cleanup'})[r.stage] or 'Stage unavailable'
    return stage..' / result '..ntext(r.result)
end
modules['Acid Lab'].mission_diagnostics=function()
    local c,p=context(); assert(c==M.char_slot,'Character changed; refresh report')
    local m=modules['Acid Lab']; local a,b=m.source_mission(),m.sell_mission()
    if b.count==1 then
        local _,detail=m.sale_host(p); log('Acid Lab host check: '..detail)
        log('Acid Lab internal completed='..tostring(b.completed)..'/'..tostring(b.required)..'; HUD='..tostring(b.delivered)..'; raw drop index='..tostring(b.progress))
    end
    if b.subtype==1 then log('Acid Lab single cargo: count='..tostring(b.cargo_count)..'; flags='..tostring(b.cargo_flags)) end
    for _,r in ipairs({a,b}) do
        log(('Acid Lab %s: threads=%s stage=%s result=%s delivered=%s required=%s subtype=%s phase=%s progress=%s target=%s flags=%s'):format(r.name,tostring(r.count),tostring(r.stage),tostring(r.result),tostring(r.delivered),tostring(r.required),tostring(r.subtype),tostring(r.phase),tostring(r.progress),tostring(r.target),tostring(r.flags)))
    end
    log('Acid Lab saved stock='..tostring(raw_stat('PRODTOTALFORFACTORY6',c))..'; supplies='..tostring(raw_stat('MATTOTALFORFACTORY6',c)))
    return 'Acid Lab mission diagnostics logged'
end
modules['Acid Lab'].cycle_reset=function()
    modules['Acid Lab'].cycle_state={status='Waiting for next check',supply_due=0,production_due=0}
end
modules['Acid Lab'].cycle_step=function(t)
    local m=modules['Acid Lab']; local c,p=context()
    assert(c==M.char_slot,'Character changed; refresh report')
    local d=find('Acid Lab'); assert(d and d.owned==true and d.slot==6,'Acid Lab unavailable')
    assert(m.ownership(c)==true,'Acid Lab ownership changed')
    assert(stat('FACTORYSETUP6',c)==1,'Acid Lab not set up')
    local stock,supply=raw_stat('PRODTOTALFORFACTORY6',c),raw_stat('MATTOTALFORFACTORY6',c)
    t=t or now()
    local st=m.cycle_state or {}; m.cycle_state=st
    if st.char~=c or st.pid~=p then
        m.cycle_reset(); st=m.cycle_state; st.char=c; st.pid=p
    end
    local a,b=m.source_mission(),m.sell_mission()
    if a.count~=0 or b.count~=0 then
        local label=a.count==1 and b.count==0 and 'Source mission' or b.count==1 and a.count==0 and 'Sell mission' or 'Mission state unavailable'
        if st.mission~=label then
            st.mission=label; st.before_stock=stock; st.before_supply=supply; notice('Acid Lab: '..label..'; automation paused')
        end
        st.status=label..' - monitoring'; st.settle=nil; return st.status
    end
    if st.mission then
        st.status='Mission ended; verifying stock and supplies'
        st.mission=nil; st.settle=t+15000; M.next_refresh=0
        return st.status
    end
    if st.settle then
        if t<st.settle then return st.status end
        if not integer(stock) or not integer(supply) or supply>100 then st.status='Mission ended; waiting for valid readings'; return st.status end
        notice('Acid Lab mission ended; stock '..tostring(stock)..', supplies '..tostring(supply)..'%')
        st.settle=nil; st.supply_due=0; st.production_due=0
    end
    if not integer(stock) or not integer(supply) or supply>100 then st.status='Waiting for valid readings'; return st.status end
    if stock>=d.cap then
        if not st.full then notice('Acid Lab stock full - ready to sell'); st.full=true end
        st.status='Stock full - maintaining '..stock..' / '..d.cap; return st.status
    end
    if st.full then st.supply_due=0; st.production_due=0 end
    st.full=false
    if supply<=cfg.threshold and not auto_restock['Acid Lab'] and t>=(st.supply_due or 0) then
        st.supply_due=t+cfg.supply*1000
        local result=m.request_supplies(d,true)
        if result=='Supplies requested' then notice('Acid Lab supplies requested') end
        st.status=result
    end
    if supply>0 and not jobs['prod:Acid Lab'] and t>=(st.production_due or 0) then
        st.production_due=t+250
        st.status=m.produce(d)
    elseif supply==0 then st.status='Waiting for supplies'
    elseif not st.status then st.status='Monitoring production' end
    return st.status
end
-- One bar is 20% of capacity (32 units at the default 160 cap).
-- Let the normal production script commit each unit; never overwrite stock.
modules['Acid Lab'].queue_bar=function()
    local m=modules['Acid Lab']; local c,p=context()
    assert(c==M.char_slot,'Character changed; refresh report')
    local d=find('Acid Lab'); assert(d and d.owned and d.slot==6,'Acid Lab unavailable')
    local _,stock,supply=m.check_factory(d,c)
    if jobs['acid:bar'] then return 'Acid Lab bar already queued' end
    if jobs['acid:cycle'] or jobs['prod:Acid Lab'] then return 'Continuous production already enabled' end
    if m.mission_busy() then return 'Waiting for Acid Lab mission' end
    if stock>=d.cap then return 'Stock full' end
    if supply<=0 or supply>100 then return 'Waiting for valid supplies' end
    local target=math.min(d.cap,stock+math.ceil(d.cap/5))
    local last,last_progress=stock,now()
    m.bar_status='Queued: '..stock..' / '..target
    local function finish(message)
        jobs['acid:bar']=nil; m.bar_status=message; notice('Acid Lab: '..message); M.next_refresh=0
        return message
    end
    local function step()
        local live=find('Acid Lab'); local char,pid=context()
        assert(char==c and pid==p and char==M.char_slot,'Acid Lab context changed')
        if jobs['acid:cycle'] or jobs['prod:Acid Lab'] then return finish('Bar superseded by continuous production') end
        if m.mission_busy() then return finish('Bar stopped: mission active') end
        local _,count,remaining=m.check_factory(live,char)
        if count>=target then return finish('Bar complete: '..count..' / '..live.cap) end
        if remaining<=0 or remaining>100 then return finish('Bar stopped: supplies unavailable ('..count..' / '..target..')') end
        if count<last then return finish('Bar stopped: stock decreased') end
        if count>last then last=count; last_progress=now() end
        if now()-last_progress>=120000 then return finish('Bar stopped: no stock progress for 120s') end
        m.bar_status='Producing: '..count..' / '..target
        return m.produce(live)
    end
    set_job('acid:bar','Produce Acid Lab bar',step,function() return 0.25 end,true)
    return 'Acid Lab bar queued: '..stock..' -> '..target
end
modules['Acid Lab'].controls=function(d)
    local m=modules['Acid Lab']; local r=factory_controls(d)
    for i,row in ipairs(r) do
        if row.label=='Accelerate Acid Lab Production' then
            r[i]=action('Rapid Produce One Acid Lab Stock Bar',m.queue_bar)
        elseif row.label=='Fast Production Acid Lab' then
            r[i]=switch('Fast Production Acid Lab','prod:Acid Lab',function() return m.produce(find('Acid Lab')) end,function() return 0.25 end)
        end
    end
    r[#r+1]=info('Stock bar',jobs['acid:bar'] and (m.bar_status or 'Queued') or (m.bar_status or 'Idle'))
    r[#r+1]=action('Cancel Acid Lab Stock Bar',function() jobs['acid:bar']=nil; m.bar_status='Cancelled'; return 'Acid Lab stock bar cancelled' end)
    local cycle=switch('Auto Source Acid Lab (Keep Stock Full)','acid:cycle',m.cycle_step,function() return 0.25 end)
    local original=cycle.change
    cycle.change=function()
        if not jobs['acid:cycle'] then
            local ok,c=pcall(context)
            if not ok or c~=M.char_slot or d.owned~=true or d.setup~=1 then notice('Acid Lab unavailable; refresh report','error'); return end
            m.cycle_reset()
            -- Combine Acid Lab automation only. Do not touch any other job.
            auto_restock['Acid Lab']=nil; jobs['prod:Acid Lab']=nil; jobs['acid:bar']=nil; m.bar_status=nil
        end
        original()
        if not jobs['acid:cycle'] then m.cycle_state=nil end
    end
    cycle.action=cycle.change
    table.insert(r,1,cycle)
    r[#r+1]=info('Automation status',jobs['acid:cycle'] and m.cycle_state and m.cycle_state.status or 'Off')
    r[#r+1]=action('Stop Acid Lab automation',function() jobs['acid:cycle']=nil; jobs['acid:finish']=nil; jobs['prod:Acid Lab']=nil; jobs['acid:bar']=nil; auto_restock['Acid Lab']=nil; m.cycle_state=nil; m.finish_pending=nil; m.bar_status=nil; return 'Acid Lab automation stopped' end)
    local a,b=m.source_mission(),m.sell_mission()
    r[#r+1]=info('Source mission',m.mission_text(a))
    r[#r+1]=info('Sell mission',m.mission_text(b))
    if b.count==1 then r[#r+1]=info('Sale deliveries (HUD)',ntext(b.delivered)..' / '..ntext(b.required)) end
    r[#r+1]=action('Log Acid Lab source / sale diagnostics',m.mission_diagnostics)
    r[#r+1]=action('Finish Acid Lab Deliveries (experimental)',m.finish_sale)
    local auto=switch('Auto Finish Acid Lab Deliveries (experimental)','acid:finish',m.auto_finish_step,function() return 2 end)
    local toggle=auto.change
    auto.change=function() m.finish_pending=nil; toggle() end; auto.action=auto.change
    r[#r+1]=auto
    r[#r+1]=info('Mission completion','10-drop / single-cargo variants; launch manually; payout unverified')
    if b.count==1 then
        r[#r+1]=info('Sale subtype / phase',ntext(b.subtype)..' / '..ntext(b.phase))
        if b.subtype==1 then
            r[#r+1]=info('Single cargo count / flags',ntext(b.cargo_count)..' / '..ntext(b.cargo_flags))
        else
            r[#r+1]=info('Internal completed deliveries',ntext(b.completed)..' / '..ntext(b.target))
            r[#r+1]=info('Raw drop index (zero-based)',ntext(b.progress))
        end
    end
    r[#r+1]=info('Production timer (ms)',d.production_timer)
    r[#r+1]=info('Fooligan jobs',amount(d.jobs,d.required))
    r[#r+1]=info('Base unit value',money(d.base_unit))
    r[#r+1]=info('Effective unit value',money(d.unit))
    r[#r+1]=info('Dax timer (raw)',d.dax_timer)
    r[#r+1]=action('Read Acid Lab Equipment and Value',m.read_diagnostics)
    r[#r+1]=action('Reset Dax Work Timer (Zero)',function() return m.reset_dax(0) end)
    r[#r+1]=action('Clear Dax Fooligan cooldown',function() return m.reset_dax(-1) end)
    return r
end
modules['Warehouse 1'].controls=function(d)
    return cargo_controls(d)
end
modules['Warehouse 2'].controls=function(d)
    return cargo_controls(d)
end
modules['Warehouse 3'].controls=function(d)
    return cargo_controls(d)
end
modules['Warehouse 4'].controls=function(d)
    return cargo_controls(d)
end
modules['Warehouse 5'].controls=function(d)
    return cargo_controls(d)
end
modules['Hangar'].controls=function(d)
    return cargo_controls(d)
end
modules['Arcade'].safe_controls=function()
    return safe_controls('Arcade')
end
modules['Agency'].safe_controls=function()
    return safe_controls('Agency')
end
modules['Bail Office'].safe_controls=function()
    return safe_controls('Bail Office')
end
modules['Garment Factory'].safe_controls=function()
    return safe_controls('Garment Factory')
end
modules['Salvage Yard'].safe_controls=function()
    return safe_controls('Salvage Yard')
end
modules['Nightclub'].safe_controls=function()
    return safe_controls('Nightclub')
end
modules['MC Clubhouse'].safe_controls=function()
    return safe_controls('MC Clubhouse')
end
modules['Hands On Car Wash'].safe_controls=function()
    return safe_controls('Hands On Car Wash')
end
function settings_row(label,key,choices,suffix)
    local current=1; for i,v in ipairs(choices) do if v==cfg[key] then current=i end end
    return {label=label,value=cfg[key]..suffix,named=true,slider={min=1,max=#choices,step=1,value=current,set=function(i) cfg[key]=choices[i] end,format=function(i) return tostring(choices[i])..suffix end}}
end
function owned_now(name)
    local c=context(); local d=find(name); assert(d and d.owned and c==M.char_slot,'Property unavailable; refresh report')
    local key=name=='Nightclub' and 'NIGHTCLUB_OWNED' or name=='Hangar' and 'HANGAR_OWNED' or nil
    for _,def in ipairs(props) do if def[1]==name then key=def[2]; break end end
    if key then assert(stat(key,c)==d.property and d.property>0,'Property ownership changed') end
    return c,d
end
function cooldown_action(label,name,keys,stat_keys)
    return action(label,function()
        local c=owned_now(name)
        for _,k in ipairs(keys or {}) do tracked_tunable(k,0,false) end
        for _,k in ipairs(stat_keys or {}) do write_stat(c,k,0) end
        return label
    end)
end
function easy_sale(cat_idx)
    local cat=sale_categories[cat_idx]; local key='easy:'..cat[1]
    local row=switch('Easy '..cat[1]..' Sell Missions',key,function()
        for _,k in ipairs(cat[3]) do sale_filter(cat,k,true) end
    end,function() return 10 end)
    local change=row.change; row.change=function()
        if jobs[key] then
            jobs[key]=nil
            for _,k in ipairs(cat[3]) do local ok,e=pcall(sale_filter,cat,k,false); if not ok then log(tostring(e)) end end
        else change() end
    end; row.action=row.change; return row
end
function finish_source()
    local _,pid=context(); local old=active_script('gb_contraband_buy'); local new=active_script('fm_content_cargo')
    assert(integer(old) and integer(new) and old+new==1,'Exactly one cargo sourcing mission required')
    local n=old==1 and 'gb_contraband_buy' or 'fm_content_cargo'
    local hosted,detail=business_script_host(n,pid); log('Cargo source host check: '..detail); assert(hosted,'Not verified script host: '..detail)
    local h=g_util.joaat(n)
    local function get(i) local v=SCRIPT.GET_LOCAL_I(h,i); assert(math.tointeger(v),'Invalid local'); return v end
    local function put(i,v) assert(active_script(n)==1,'Source mission ended'); assert(SCRIPT.SET_LOCAL_I(h,i,v)~=false,'Local write rejected'); assert(get(i)==v,'Local readback mismatch') end
    if old==1 then get(637); get(823); get(824); put(637,1); put(823,6); put(824,4) else local b=get(6031); local stage=get(7328); local result=get(7329); assert(stage==1 and result==0,'Cargo mission not in active sourcing phase'); put(6031,b|(1<<11)); put(7329,3) end
    return 'Cargo source completion requested'
end
function hub_controls(i)
    local name=hub_names[i+1]; local d=find('Nightclub'); local h=d and d.goods and d.goods[i+1] or {}
    return {info('Stock',amount(h.stock,h.cap),h.stock,h.cap),info('Live stock',h.live),
        info('Stock sync',h.sync or 'Unavailable',nil,nil,h.sync=='Mismatch' and 'warning' or nil),
        action('Log cargo diagnostics',function()
            local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report')
            log(('Nightclub diagnostics: player=%d MP%d owned=%s hub=%s'):format(pid,char,tostring(stat('NIGHTCLUB_OWNED',char)),tostring(stat('BUSINESSHUB_OWNED',char))))
            for j=0,6 do
                local saved,live,sync,index=modules['Nightclub'].read_pair(char,pid,j)
                local timer=read(SCRIPT.GET_GLOBAL_I,2709062+1+j)
                log(('Nightclub %s: saved=%s live=%s sync=%s global=%d timer=%s'):format(hub_names[j+1],tostring(saved),tostring(live),sync,index,tostring(timer)))
            end
            return 'Cargo diagnostics logged'
        end),info('Technician',h.tech~=nil and (h.tech>=0 and ('Technician '..(h.tech+1)) or 'Unassigned') or '--'),info('Production timer (ms)',h.timer),
        action('Accelerate '..name..' Production',function() return modules['Nightclub'].nightclub_produce(i,false) end),action('Fill '..name,function() return modules['Nightclub'].nightclub_produce(i,true) end),
        switch('Fast Production '..name,'hub:'..i,function() return modules['Nightclub'].nightclub_produce(i,false) end,function() return cfg.production end)}
end
staged_shop=1; staged_salvage={}; shop_names={'None',table.unpack(contracts)}
function named_choice(label,choices,i,fn)
    return {label=label,value=choices[i] or '--',named=true,slider={min=1,max=#choices,step=1,value=i,set=fn,format=function(n) return tostring(choices[n]) end}}
end
function redraw_board(n,index,required)
    local count=active_script(n); assert(integer(count),'Planning thread status unavailable')
    if count==0 then assert(not required,'Open the planning board first'); return end
    assert(count==1,'Multiple planning threads')
    local h=g_util.joaat(n); assert(math.tointeger(SCRIPT.GET_LOCAL_I(h,index)),'Planning local unavailable')
    assert(SCRIPT.SET_LOCAL_I(h,index,2)~=false,'Redraw rejected')
end
modules['Auto Shop'].shop_apply=function(preps)
    local c=owned_now('Auto Shop'); local id=staged_shop-2; assert(not preps or id>=0,'Select a contract')
    write_stat(c,'TUNER_CURRENT',id); if preps then write_stat(c,'TUNER_GEN_BS',id==1 and 4351 or 12543) end
    redraw_board('tuner_planning',416,false); return 'Contract updated'
end
modules['Salvage Yard'].salvage_preps=function(v)
    local c=owned_now('Salvage Yard'); for _,k in ipairs({'GEN_BS','SCOPE_BS','FM_PROG','INST_PROG'}) do write_stat(c,'SALV23_'..k,v) end
    redraw_board('vehrob_planning',545,false); return 'Salvage preps updated'
end
function M.controls(which)
    if which=='autoshop' then return {named_choice('Select Auto Shop contract',shop_names,staged_shop,function(i) staged_shop=i end),
        action('Read current contract',function() local _,d=owned_now('Auto Shop'); return d.contract or 'No current contract' end),action('Apply selected contract',function() return modules['Auto Shop'].shop_apply(false) end),action('Apply contract and complete preps',function() return modules['Auto Shop'].shop_apply(true) end),
        action('Reset Auto Shop preps',function() local c=owned_now('Auto Shop'); write_stat(c,'TUNER_GEN_BS',12467); redraw_board('tuner_planning',416,false); return 'Preps reset' end),action('Redraw Auto Shop planning board',function() owned_now('Auto Shop'); redraw_board('tuner_planning',416,true); return 'Board refreshed' end)} end
    if which=='salvageplanning' then return {action('Complete Salvage preps',function() return modules['Salvage Yard'].salvage_preps(-1) end),action('Reset Salvage preps',function() return modules['Salvage Yard'].salvage_preps(0) end),action('Make all Salvage vehicles available',function() local c=owned_now('Salvage Yard'); for i=0,2 do write_stat(c,'SALV23_VEHROB_STATUS'..i,0) end; redraw_board('vehrob_planning',545,false); return 'Availability updated' end),action('Redraw Salvage planning board',function() owned_now('Salvage Yard'); redraw_board('vehrob_planning',545,true); return 'Board refreshed' end),cooldown_action('Reset Salvage Robbery Timer (Stat)','Salvage Yard',nil,{'SALV23_VEHROB_CD'})} end
    if which=='salvagestatus' then local r={}; for i,n in ipairs(salvage.missions) do local count=active_script(n); r[#r+1]=info(salvage.robberies[i],integer(count) and (count>0 and 'Active' or 'Inactive') or '--') end; return r end
    local si=which:match('^salvage_slot:(%d+)$'); if si then
        local i=tonumber(si); local d=find('Salvage Yard'); local v=d and d.salvage and d.salvage[i] or {}; local choices=staged_salvage[i] or {}; staged_salvage[i]=choices
        local versions={'Version 1','Version 2','Version 3','Version 4','Version 5'}; local keeps={'Unclaimable','Claimable'}
        local vals={100000,200000,300000,400000,500000,600000,750000,1000000}; local labels={}; for j,x in ipairs(vals) do labels[j]=money(x) end
        local vi=1; for j,x in ipairs(vals) do if x==v.value then vi=j end end
        return {info('Vehicle',salvage.names[v.model or 0]),info('Variant',v.variant),info('Robbery',salvage.robberies[(v.robbery or -1)+1]),info('Value',money(v.value)),info('Claimability',v.keep==1 and 'Claimable' or v.keep==0 and 'Unclaimable' or '--'),info('Availability',v.status==0 and 'Available' or v.status and ('State '..v.status) or '--'),
            named_choice('Vehicle',salvage.names,choices.model or v.model or 1,function(x) choices.model=x end),named_choice('Variant',versions,choices.variant or v.variant or 1,function(x) choices.variant=x end),named_choice('Robbery',salvage.robberies,choices.robbery or (v.robbery or 0)+1,function(x) choices.robbery=x end),named_choice('Claimability',keeps,choices.keep or (v.keep or 0)+1,function(x) choices.keep=x end),named_choice('Value',labels,choices.value or vi,function(x) choices.value=x end),
            action('Apply Slot '..i..' changes',function() owned_now('Salvage Yard'); assert(next(choices),'Stage a change first'); local k=salvage.slots[i]; if choices.model or choices.variant then local model=choices.model or v.model; local variant=choices.variant or v.variant; assert(model and variant,'Existing vehicle encoding unavailable'); tracked_tunable(k.vehicle,(variant-1)*100+model,false) end; if choices.robbery then tracked_tunable(k.robbery,choices.robbery-1,false) end; if choices.keep then tracked_tunable(k.keep,choices.keep-1,false) end; if choices.value then tracked_tunable(k.value,vals[choices.value],false) end; staged_salvage[i]={}; redraw_board('vehrob_planning',545,false); return 'Slot changes applied' end),
            action('Discard staged changes',function() staged_salvage[i]={}; return 'Staged changes discarded' end),action('Make Slot '..i..' available',function() local c=owned_now('Salvage Yard'); write_stat(c,'SALV23_VEHROB_STATUS'..(i-1),0); redraw_board('vehrob_planning',545,false); return 'Slot available requested' end)}
    end
    local hub=which:match('^hub:(%d+)$'); if hub then return hub_controls(tonumber(hub)) end
    if which=='factory' then local d=find(state.business_detail); if not d then return {info('Business','Unavailable')} end; local r=modules[d.name].controls(d); if d.name=='Bunker' then r[#r+1]=easy_sale(2) elseif d.name~='Acid Lab' then r[#r+1]=easy_sale(1) end; return r end
    if which=='nightclub' then
        local r={action('Set Max Popularity',function() local c=context(); assert((stat('NIGHTCLUB_OWNED',c) or 0)>0,'Nightclub not owned'); write_stat(c,'CLUB_POPULARITY',1000); return 'Popularity set to 100%' end),switch('Maintain Nightclub Popularity','popularity',modules['Nightclub'].popularity,function() return 60 end),subpage('Safe Management','safe:Nightclub')}
        for i,n in ipairs(hub_names) do r[#r+1]=subpage(n,'hub:'..(i-1)) end; r[#r+1]=easy_sale(5); r[#r+1]=cooldown_action('Remove Nightclub Management Timer','Nightclub',{'BB_CLUB_MANAGEMENT_CLUB_MANAGEMENT_MISSION_COOLDOWN'}); r[#r+1]=cooldown_action('Disable Nightclub VIP Event Chance','Nightclub',{'NC_TROUBLEMAKER_CHANCE_IS_VIP_EVENT'}); return r
    end
    if which=='settings' then
        local allowed={threshold={20,10,30,50},production={5,10,15,30},supply={60,120,300},cargo={300,600,900}}
        local filename='AuroraLegacy_automation_settings.txt'
        return {settings_row('Resupply Threshold','threshold',allowed.threshold,'%'),settings_row('Production Interval','production',allowed.production,'s'),settings_row('Resupply Interval','supply',allowed.supply,'s'),settings_row('Cargo Interval','cargo',allowed.cargo,'s'),
            action('Save Automation Settings',function() local f=assert(io.open(filename,'w')); for _,k in ipairs({'threshold','production','supply','cargo'}) do f:write(k,'=',cfg[k],'\n') end; f:close(); return 'Settings saved' end),
            action('Load Automation Settings',function() local f=assert(io.open(filename,'r')); local content=f:read('*a'); f:close(); for k,v in content:gmatch('([%w_]+)=(%d+)') do for _,valid in ipairs(allowed[k] or {}) do if valid==tonumber(v) then cfg[k]=valid end end end; return 'Settings loaded' end)}
    end
    if which=='automation' then
        local function group(label,prefix,group,enable)
            local on=false; for _,d in ipairs(M.entries) do if group(d) and (prefix=='supply' and auto_restock[d.name] or jobs[prefix..':'..d.name]) then on=true end end
            return {label=label,kind='toggle',value=on and 'On' or 'Off',change=function() local ok,e=pcall(function() for _,d in ipairs(M.entries) do if group(d) then enable(d,not on) end end end); if not ok then notice(tostring(e),'error') end end}
        end
        local factory=function(d) return d.group=='Production' and d.slot~=nil and d.owned and d.setup==1 end
        return {switch('Maintain Nightclub Popularity','popularity',modules['Nightclub'].popularity,function() return 60 end),
            group('Auto Resupply All','supply',factory,function(d,on) if on then local c,p=context(); assert(c==M.char_slot,'Refresh report'); if auto_character~=c or auto_pid~=p then auto_restock={} end; auto_character=c; auto_pid=p; auto_restock[d.name]={slot=d.slot,property=d.property}; next_auto=0 else auto_restock[d.name]=nil end end),
            group('Fast Production All','prod',factory,function(d,on) local n,property,slot=d.name,d.property,d.slot; set_job('prod:'..n,'Fast Production '..n,function() local live=find(n); assert(live and live.property==property and live.slot==slot,'Factory ownership changed'); return produce(live) end,function() return cfg.production end,on) end),
            group('Auto Source All Special Cargo','cargo',function(d) return d.group=='Cargo' and d.name~='Hangar' and d.owned end,function(d,on) local n,property=d.name,d.property; set_job('cargo:'..n,'Auto source '..n,function() local live=find(n); assert(live and live.property==property,'Cargo ownership changed'); return source(live) end,function() return cfg.cargo end,on) end),
            switch('Auto Source Hangar','cargo:Hangar',function() return source(find('Hangar')) end,function() return cfg.cargo end),
            {label='Notify When Stock Full',kind='toggle',value=cfg.full_notice and 'On' or 'Off',change=function() cfg.full_notice=not cfg.full_notice; full_seen={} end},
            action('Resupply All Businesses',function() local n=0; for _,d in ipairs(M.entries) do if factory(d) then local ok,v=pcall(request_supplies,d,false); if ok and v=='Supplies requested' then n=n+1 end end end; return n..' supply requests' end),
            action('Read All Business Status',function() for _,d in ipairs(M.entries) do log(d.name..': '..display(d)) end; return 'Business status written to console' end),
            action('Read Active Automation',function() for _,j in pairs(jobs) do log(j.label) end; for n in pairs(auto_restock) do log(n..' auto resupply') end; return M.count()..' active jobs' end),action('Stop All Automation',stop_jobs),subpage('Automation Settings','settings')}
    end
    if which=='sales' then
        local r={action('Finish Active Sale',function() return finish_sale(false) end),action('Finish Hangar Air Sale',function() return finish_sale(true) end)}
        -- Explicit opt-in; delay prevents immediate completion on mission startup.
        r[#r+1]=switch('Auto Finish Supported Sales','sale',function()
            local n=sale_active(); if not n then M.sale_seen=nil; M.sale_done=nil; return end
            if n=='gb_gunrunning' or n=='gb_smuggler' or n=='fm_content_smuggler_sell' or n=='fm_content_acid_lab_sell' then M.sale_seen=nil; M.sale_done=nil; return end
            if M.sale_seen~=n then M.sale_seen=n; M.sale_due=now()+20000; M.sale_done=false; notice('Sale detected; 20s countdown'); return end
            if not M.sale_done and now()>=M.sale_due then finish_sale(false); M.sale_done=true; notice('Sale completion requested') end
        end,function() return 2 end)
        for i,cat in ipairs(sale_categories) do r[#r+1]=subpage(cat[1]..' mission filters','filter:'..i) end
        r[#r+1]=action('Restore Tracked Sale Tunables',function() assert(restore_sales(),'Some filters could not be restored'); return 'Sale filters restored' end)
        r[#r+1]=action('Inspect Sale Script Host',function() local n=sale_active(); if not n then return 'No sale active' end; local _,pid=context(); local ok,detail; if n=='fm_content_acid_lab_sell' then ok,detail=modules['Acid Lab'].sale_host(pid) else ok,detail=business_script_host(n,pid) end; log('Sale host diagnostics: '..detail); return ok and 'Local sale host verified' or 'Sale host unverified; see log' end)
        r[#r+1]=action('Inspect Nightclub / Hangar Mission',function() local n=assert(sale_active(),'No sale active'); return business_mission_diagnostics(n) end)
        return r
    end
    local f=which:match('^filter:(%d+)$'); if f then local cat=sale_categories[tonumber(f)]; local r={}; for _,k in ipairs(cat[3]) do local key=k; r[#r+1]={label=key:gsub('^BIKER_DISABLE_SELL_',''):gsub('^EXEC_DISABLE_SELL_',''):gsub('^BB_SELL_MISSIONS_WEIGHTING_',''):gsub('_WEIGHTING$',''):gsub('_',' '),kind='toggle',value=originals[key] and 'On' or 'Off',change=action('Sale filter',function() return sale_filter(cat,key,not originals[key]) end).action} end; return r end
    if which=='safes' then local r={}; for _,n in ipairs({'Arcade','Agency','Bail Office','Garment Factory','Salvage Yard','Nightclub','MC Clubhouse','Hands On Car Wash'}) do r[#r+1]=subpage(n,'safe:'..n) end; return r end
    local safe=which:match('^safe:(.+)$'); if safe then return modules[safe].safe_controls() end
    if which=='vehiclewarehouse' then local d=find('Vehicle Warehouse'); return {info('Ownership',d and (d.owned and 'Owned' or 'Not owned') or 'Unknown'),info('Property ID',d and d.property),info('Stored vehicles',d and d.vehicle_count),cooldown_action('Remove CEO Vehicle Steal Timer','Vehicle Warehouse',{'IMPEXP_STEAL_COOLDOWN'}),cooldown_action('Remove CEO Vehicle Sell Timer','Vehicle Warehouse',{'IMPEXP_SELL_COOLDOWN','IMPEXP_SELL_1_CAR_COOLDOWN','IMPEXP_SELL_2_CAR_COOLDOWN','IMPEXP_SELL_3_CAR_COOLDOWN','IMPEXP_SELL_4_CAR_COOLDOWN'})} end
    if which=='warehouse' then return {easy_sale(3),action('Instant Finish Cargo Sale',finish_cargo_sale),action('Finish Active Cargo Source Mission',finish_source),action('Inspect Modern Cargo Source',function() return business_mission_diagnostics('fm_content_cargo') end),action('Remove CEO Crate Source Timer',function() context(); for _,k in ipairs({'EXEC_BUY_COOLDOWN','EXEC_BUY_FAIL_COOLDOWN'}) do tracked_tunable(k,0,false) end; return 'Source timer removed' end),action('Remove CEO Crate Sell Timer',function() context(); for _,k in ipairs({'EXEC_SELL_COOLDOWN','EXEC_SELL_FAIL_COOLDOWN'}) do tracked_tunable(k,0,false) end; return 'Sale timer removed' end),action('Read All Cargo',function() for _,d in ipairs(M.entries) do if d.group=='Cargo' then log(d.name..': '..display(d)) end end; return 'Cargo report written to console' end),action('Cancel all pending fills',function() for k in pairs(jobs) do if k:match('^fill:') or k:match('^cargo:') then jobs[k]=nil end end; return 'Cargo requests cancelled' end)} end
    if which=='remote' then return {action('Open Master Control Terminal',function() M.mct_request() end),action('Cancel Terminal Request',cancel_mct),info('Terminal status',mct.status)} end
    return {subpage('Business Automation','automation'),subpage('Sell Mission Settings','sales'),subpage('Safe Management','safes'),subpage('Remote Computers','remote'),info('Active automation',M.count()),action('Stop All Automation',stop_jobs)}
end
end
