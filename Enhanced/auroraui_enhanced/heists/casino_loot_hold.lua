 
 
local T=require('auroraui_enhanced.heists.casino_loot_trace')
return function(A,log)
    local h={enabled=true,plan=nil,next=0,last=nil}
    local runtime=1973728+1
    local function report(tag,msg) log('CASINO LOOT HOLD '..tag,msg) end
    local function wait(msg) if h.last~=msg then h.last=msg;report('WAIT',msg) end end
    local function valid(v,lo,hi) return type(v)=='number' and math.tointeger(v) and v>=lo and v<=hi end
    local function pid()
        local fn=A.binding('PLAYER','PLAYER_ID',PLAYER and PLAYER.PLAYER_ID,true)
        return fn and T.read(fn)
    end
    function h.stop(reason)
        if h.plan then report('STOP',reason..' | target='..T.name(h.plan.target)) end
        h.plan=nil;h.last=nil;h.next=0;h.key=nil;h.stage=nil
    end
    function h.capture()
        h.stop('new selection')
        if not h.enabled then return end
        local player,slot=pid(),T.read(A.getstat,'MPPLY_LAST_MP_CHAR')
        local target,approach=T.read(A.getstat,'MPX_H3OPT_TARGET'),T.read(A.getstat,'MPX_H3OPT_APPROACH')
        assert(valid(player,0,31) and valid(slot,0,1) and valid(target,0,3) and valid(approach,1,3),'Saved loot/approach or character unavailable')
        assert(T.read(A.getstat,'MPX_H3OPT_TARGET')==target and T.read(A.getstat,'MPX_H3OPT_APPROACH')==approach,'Planning readback changed')
        h.plan={pid=player,slot=slot,target=target,approach=approach}
        report('CAPTURE',('target=%s(%d) approach=%d player=%d slot=%d'):format(T.name(target),target,approach,player,slot))
    end
    local function verified_write(i,target,label,ctx)
        local old=T.read(A.global_read,i)
        assert(valid(old,0,3),label..' value unavailable/out of range')
        if old==target then return end
        A.global_write(i,target)
        assert(T.read(A.global_read,i)==target,label..' readback mismatch')
        report('VERIFIED',('%s %s(%d) -> %s(%d) | root=%u phase=%s'):format(label,T.name(old),old,T.name(target),target,ctx.root,tostring(ctx.phase)))
    end
    function h.tick(s,active,id,now)
        if not h.enabled or not h.plan or not s.enabled or not s.group then return end
        local p=h.plan
        if p.approach~=s.group then wait('original approach differs from captured plan');return end
        local stage=tostring(id)..':'..tostring(active)
        if now<h.next and h.stage==stage then return end
        h.stage=stage
        local ctx=T.context(A)
        if not ctx or ctx.root~=id or ctx.controller~=(active~=nil) then wait('waiting for matching stage identity');return end
        local key=tostring(id)..':'..tostring(active)..':'..tostring(ctx.phase)
        h.next=now+100;h.key=key
        local player,slot=pid(),T.read(A.getstat,'MPPLY_LAST_MP_CHAR')
        if not A.online() or not valid(player,0,31) or not valid(slot,0,1) then wait('session or character temporarily unavailable');return end
        if player~=p.pid or slot~=p.slot then h.stop('session/character changed');return end
        local target,approach=T.read(A.getstat,'MPX_H3OPT_TARGET'),T.read(A.getstat,'MPX_H3OPT_APPROACH')
        if not valid(target,0,3) or not valid(approach,1,3) then wait('saved plan temporarily unavailable');return end
        if target~=p.target or approach~=p.approach then h.stop('saved plan changed; rearm to capture');return end
        if T.read(A.global_read,4718592+3772)~=1 or T.read(A.global_read,4718592+3773)~=1 then wait('single-team topology unavailable');return end
        if not active then
            if T.read(A.threads,'fm_mission_controller')~=0 or T.read(A.threads,'fm_mission_controller_2020')~=0 or T.read(A.threads,'fm_mission_controller_v3')~=0 then return end
            local owner=T.read(A.global_read,1973762+4356)
            local launcher=T.read(A.local_read,A.hash('fmmc_launcher'),17871+2280)
            local source=owner==-1 and launcher or owner
            if source~=p.pid or T.read(A.global_read,1978125)~=32 then wait('launcher source player not verified');return end
            verified_write(1978125+1+p.pid*68+18+7,p.target,'replicated target',ctx)
        else
            if active~='fm_mission_controller' or A.host(active)~=true then wait('controller host not verified');return end
            local initial=T.read(A.local_read,A.hash(active),20412+1777)
            if initial and initial>1 then wait('more than one initial participant');return end
            local phase=ctx.phase
            if not valid(phase,0,11) then return end
            local flags,chosen=T.flags(A,ctx)
             
             
            if chosen~=nil and (chosen~=p.target or flags~=T.name(p.target)) then
                wait('controller already resolved '..flags..'; wanted '..T.name(p.target)..'; no late rewrite');return
            end
            if chosen==nil and not (phase==0 and flags=='unset') then wait('waiting for controller target initialization');return end
        end
        verified_write(runtime,p.target,'runtime target',ctx)
        if h.last~='holding '..key then h.last='holding '..key;report('ACTIVE',('target=%s(%d) root=%u phase=%s'):format(T.name(p.target),p.target,id,tostring(ctx.phase))) end
    end
    return h
end
