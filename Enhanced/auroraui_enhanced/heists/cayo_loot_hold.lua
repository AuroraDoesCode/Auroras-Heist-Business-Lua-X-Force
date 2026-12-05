return function(A,log)
    local h={}
    local plan
    local controller='fm_mission_controller_2020'
    local function pid()
        return assert(A.binding('PLAYER','PLAYER_ID',PLAYER and PLAYER.PLAYER_ID,true))()
    end
    function h.stop(reason)
        if plan then log('CAYO LOOT HOLD STOP',reason); plan=nil end
    end
    function h.status()
        return plan and 'Selected loot hold armed' or 'Loot hold off'
    end
    function h.capture(target,values)
        local fields={[9]=target}
        for i,key in ipairs({'CASH','WEED','COKE','GOLD'}) do
            local k='H4LOOT_'..key
            fields[10+i]=values[k..'_I']; fields[14+i]=values[k..'_I_SCOPED']
            fields[18+i]=values[k..'_C']; fields[22+i]=values[k..'_C_SCOPED']
            fields[28+i]=values[k..'_V']
        end
        fields[27]=values.H4LOOT_PAINT; fields[28]=values.H4LOOT_PAINT_SCOPED; fields[33]=values.H4LOOT_PAINT_V
        plan={pid=pid(),slot=A.getstat('MPPLY_LAST_MP_CHAR'),fields=fields,next=0,seen=false}
        log('CAYO LOOT HOLD ARM','target='..target..' player='..plan.pid)
    end
    local function hold(base,fields)
        local changed=0
        for offset,value in pairs(fields) do
            if A.global_read(base+offset)~=value then A.global_write(base+offset,value); changed=changed+1 end
        end
        return changed
    end
    function h.tick(now)
        local p=plan
        if not p or now<p.next then return end
        p.next=now+100
        if A.transition() then return end
        if not A.online() then h.stop('session ended');return end
        if pid()~=p.pid or A.getstat('MPPLY_LAST_MP_CHAR')~=p.slot then h.stop('player changed');return end
        local active=A.active(controller)
        if active then
            if A.global_read(2685155+25)~=1 then if p.seen then h.stop('finale ended') end;return end
            local phase=A.local_read(A.hash(controller),56504)
            if phase>=9 then h.stop('finale settlement');return end
            p.seen=true
            if A.host(controller)~=true then return end
        elseif p.seen then h.stop('finale ended');return
        elseif A.active('fm_mission_controller') or A.active('fm_mission_controller_v3') then return end
        if A.global_read(1982548)~=32 then return end
        local changed=hold(1982548+1+p.pid*53+5,p.fields)
        if active or A.active('heist_island_planning') or A.global_read(2685155+25)==1 then
            changed=changed+hold(1980446,p.fields)
        end
        if changed>0 then log('CAYO LOOT HOLD VERIFIED','fields='..changed..' finale='..tostring(active)) end
    end
    return h
end
