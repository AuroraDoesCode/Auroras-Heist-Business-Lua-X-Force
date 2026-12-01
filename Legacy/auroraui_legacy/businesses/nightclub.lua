-- AuroraUI Legacy business module; private business context.
return function(_ENV)
modules['Nightclub'].popularity=function()
    local char=context(); assert((stat('NIGHTCLUB_OWNED',char) or 0)>0,'Nightclub not owned')
    local p=stat('CLUB_POPULARITY',char); assert(p~=nil,'Popularity unavailable')
    if p<900 then write_stat(char,'CLUB_POPULARITY',1000) end
    return 'Popularity checked'
end
function technician(pid,i)
    local b=base(pid)+321; local found=-1
    for tech=0,4 do
        local offset=tech<4 and 2 or 3; local bit=tech<4 and tech*7+i or i
        if (global(b+offset)&(1<<bit))~=0 then if found~=-1 then return -1 end; found=tech end
    end
    return found
end
modules['Nightclub'].nightclub_produce=function(i,fill)
    local char,pid=context(); assert(char==M.char_slot,'Character changed; refresh report'); local d=find('Nightclub'); assert(d and d.owned and (stat('NIGHTCLUB_OWNED',char) or 0)>0,'Nightclub not owned')
    local goods=d.goods and d.goods[i+1]; assert(goods and goods.cap and goods.cap>0,'Goods capacity unavailable')
    assert(stat('BUSINESSHUB_OWNED',char)==stat('NIGHTCLUB_OWNED',char),'Nightclub warehouse not set up')
    local stock,live,sync,live_index=modules['Nightclub'].read_pair(char,pid,i)
    if sync~='Equal' then
        local message=('Nightclub %s: %s saved=%s live=%s global=%d player=%d character=%d'):format(tostring(goods.name),sync,tostring(stock),tostring(live),live_index,pid,char)
        local module=modules['Nightclub']; module.last_sync=module.last_sync or {}
        if module.last_sync[i]~=message then log(message); module.last_sync[i]=message end
        M.next_refresh=0
        return 'Nightclub stock '..sync:lower()..'; waiting for sync'
    end
    if modules['Nightclub'].last_sync then modules['Nightclub'].last_sync[i]=nil end
    if stock>=goods.cap then return 'Stock full' end
    local tech=technician(pid,i); if tech<0 then return 'No technician assigned' end
    local timer=2709062+1+i; if global(timer)<1000 then return 'Production timer inactive' end
    local target=math.min(fill and goods.cap or stock+1,goods.cap)
    local staged=math.min(target,goods.cap-1)
    if staged>stock then
        -- Nightclub only: never advance the live stock without a confirmed stat update.
        local key='HUB_PROD_TOTAL_'..i
        local ok,result=pcall(STATS.STAT_SET_INT,g_util.joaat('MP'..char..'_'..key),staged,true)
        local saved_after=raw_stat(key,char)
        local live_after=read(SCRIPT.GET_GLOBAL_I,live_index)
        M.next_refresh=0
        if not ok or result==false or result==0 or saved_after~=staged then
            log(('Nightclub %s: saved stock update unconfirmed; requested=%d saved=%s live=%s setter=%s'):format(goods.name,staged,tostring(saved_after),tostring(live_after),tostring(result)))
            return 'Nightclub saved stock update unconfirmed; live stock untouched'
        end
        -- If freemode already updated the live counter, do not write it again.
        if live_after~=staged then
            if live_after~=stock then
                log(('Nightclub %s: live stock changed during update; saved=%s live=%s'):format(goods.name,tostring(saved_after),tostring(live_after)))
                return 'Nightclub live stock changed; waiting for sync'
            end
            local c,p=context()
            assert(c==char and p==pid,'Nightclub context changed')
            write_global(live_index,staged)
        end
        local confirmed_saved,confirmed_live,confirmed_sync=modules['Nightclub'].read_pair(char,pid,i)
        if confirmed_sync~='Equal' or confirmed_saved~=staged or confirmed_live~=staged then
            log(('Nightclub %s: readback failed; requested=%d saved=%s live=%s sync=%s'):format(goods.name,staged,tostring(confirmed_saved),tostring(confirmed_live),confirmed_sync))
            return 'Nightclub stock update unconfirmed; waiting for sync'
        end
    end
    if target==goods.cap then
        -- Preserve the existing final-unit path; never claim capacity before readback.
        write_global(2709062-19+1+tech*2,0); write_global(timer,0)
        M.next_refresh=0
        return 'Nightclub final unit requested; awaiting game update'
    end
    M.next_refresh=0
    return ('Nightclub %s stock confirmed: %d/%d'):format(goods.name,staged,goods.cap)
end
end
