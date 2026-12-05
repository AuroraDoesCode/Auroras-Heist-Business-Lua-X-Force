 
 
local Registry=require('auroraui_enhanced.native_registry')
return function(A,player,log)
    local h={next=0,last=nil,seen_inside=nil,candidate=nil,failed=false}
    local c='fm_mission_controller'
    local ownerIndex=2647287+1873
    local B=20412
    local function report(tag,msg) log('BOGDAN SUB EXIT '..tag,msg) end
    local function wait(msg) if h.last~=msg then h.last=msg;report('WAIT',msg) end end
    local function read(i) return A.local_read(A.hash(c),i) end
    local function int(v) return type(v)=='number' and math.tointeger(v) or nil end
    local function call(ns,name,...)
        local key=ns..'.'..name
        local scope=_G[ns]; local wrapper=scope and scope[name]
        local fn=A.binding(ns,name,wrapper,true)
        if type(fn)=='function' then local ok,v=pcall(fn,...);if ok and v~=nil then return v end end
        if Registry.has(key) then local ok,v=pcall(Registry.call,key,...);if ok then return v end end
    end
    local function bits(f) return string.unpack('<i4',string.pack('<f',f)) end
    local sig={bits(-3770),bits(2574),bits(48),0}
    local function signature(base)
        for k,v in ipairs(sig) do if (A.global_read(base+k)&0xffffffff)~=(v&0xffffffff) then return false end end
        return true
    end
    local function same_tag(v) return (v&0xffffffff)==(A.hash('xm_x17dlc_int_sub')&0xffffffff) end
    local function context(s)
        if not s.enabled or not s.in_finale or not s.root or not A.online() or A.transition() or A.threads(c)~=1 or A.threads('fm_mission_controller_2020')~=0 or A.threads('fm_mission_controller_v3')~=0 then return nil end
        local root=A.global_read(4718592+139431)&0xffffffff
        if root==0 or root==0xffffffff or root~=s.root or root~=(A.global_read(262145+4708+1+8)&0xffffffff) then return nil end
        local pid,n=player()
        if not int(pid) or pid<0 or pid>31 or n~=1 or A.host(c)~=true or read(B)~=9 or read(B+1777)~=1 then return nil end
        if (A.global_read(4718592+196223)&(1<<7))==0 then return nil end
        if (read(B+1)&((1<<16)|(1<<20)))~=0 then return nil end
        return pid,root
    end
    function h.reset() h.next=0;h.last=nil;h.seen_inside=nil;h.candidate=nil;h.failed=false;h.verified_exit=nil;h.exit_candidate=nil end
    local function update(s,now)
        if not s.enabled then h.reset();return end
        if h.failed or now<h.next then return end
        h.next=now+250
        local pid,root=context(s)
        if not pid then h.candidate=nil;h.exit_candidate=nil;wait('mission context not verified');return end
        if call('CUTSCENE','IS_CUTSCENE_PLAYING')~=false then h.candidate=nil;h.exit_candidate=nil;wait('cutscene active or unknown');return end
        local ped=int(call('PLAYER','PLAYER_PED_ID'))
        if not ped or ped<=0 or call('ENTITY','DOES_ENTITY_EXIST',ped)~=true or call('PED','IS_PED_INJURED',ped)~=false then h.candidate=nil;h.exit_candidate=nil;wait('ped not verified');return end
        local inside=int(call('INTERIOR','GET_INTERIOR_FROM_ENTITY',ped))
        local sub=int(call('INTERIOR','GET_INTERIOR_AT_COORDS',512.769,4851.98,-62.9025))
        if not inside or inside<0 or not sub or sub<0 then h.candidate=nil;h.exit_candidate=nil;wait('interior native unavailable');return end
        local base=2658296+1+pid*468+76+6
        local registered=A.global_read(base)
        local owner=A.global_read(ownerIndex)
        local latch=read(57771);local tag=read(57772)
        local desc=('root=%u ped=%d interior=%d subInterior=%d registered=%d owner=%d latch=%d tag=%u'):format(root,ped,inside,sub,registered,owner,latch,tag&0xffffffff)
        if sub>0 and inside==sub then
            h.verified_exit=nil;h.seen_inside={root=root,pid=pid,ped=ped,interior=sub};h.candidate=nil;h.exit_candidate=nil;wait('inside submarine | '..desc);return
        end
        if inside~=0 then h.candidate=nil;h.exit_candidate=nil;wait('not exterior | '..desc);return end
         
         
         
        local seen=h.seen_inside
        if not h.verified_exit and seen and seen.root==root and seen.pid==pid and seen.ped==ped then
            local coords=call('ENTITY','GET_ENTITY_COORDS',ped,true)
            local ok,x,y,z=pcall(function()return coords.x,coords.y,coords.z end)
            if ok and type(x)=='number' and type(y)=='number' and type(z)=='number' and x==x and y==y and z==z and math.abs(x)<=100000 and math.abs(y)<=100000 and math.abs(z)<=100000 and (x-512.769)^2+(y-4851.98)^2+(z+62.9025)^2>=150^2 then
                if not h.exit_candidate then h.exit_candidate=now
                elseif now-h.exit_candidate>=250 then
                    h.verified_exit={root=root,pid=pid,ped=ped,at=now,source='observed-exit'}
                    h.exit_candidate=nil
                    report('OBSERVED',('root=%u player=%d ped=%d | interior %d -> exterior | map registration=%d latch=%d'):format(root,pid,ped,seen.interior,registered,latch))
                end
            else h.exit_candidate=nil end
        else h.exit_candidate=nil end
        if registered==-1 and latch==0 then h.candidate=nil;wait('no stale submarine remap | '..desc);return end
         
        local expected=sub>0 and sub or (h.seen_inside and h.seen_inside.root==root and h.seen_inside.ped==ped and h.seen_inside.interior)
        if not expected or registered~=expected or registered<=0 or latch~=1 or not same_tag(tag) or not signature(base) then h.candidate=nil;wait('submarine remap signature not verified | '..desc);return end
        if owner<=0 or call('SCRIPT','IS_THREAD_ACTIVE',owner)~=true then h.candidate=nil;wait('remap owner not active | '..desc);return end
        local ownerName=call('SCRIPT','GET_NAME_OF_SCRIPT_WITH_THIS_ID',owner)
        if type(ownerName)=='string' and ownerName~='' and ownerName:lower()~=c then h.candidate=nil;wait('remap owned by another script: '..ownerName);return end
         
         
        local coords=call('ENTITY','GET_ENTITY_COORDS',ped,true)
        local ok,x,y,z=pcall(function()return coords.x,coords.y,coords.z end)
        if not ok or type(x)~='number' or type(y)~='number' or type(z)~='number' or x~=x or y~=y or z~=z or math.abs(x)>100000 or math.abs(y)>100000 or math.abs(z)>100000 then h.candidate=nil;wait('player coordinates unavailable');return end
        if (x-512.769)^2+(y-4851.98)^2+(z+62.9025)^2<150^2 then h.candidate=nil;wait('still near physical submarine interior');return end
        local key=('%u:%d:%d:%d:%d'):format(root,ped,registered,owner,pid)
        if not h.candidate or h.candidate.key~=key then h.candidate={key=key,at=now};wait('exterior with stale remap; confirming | '..desc);return end
        if now-h.candidate.at<250 then return end
         
        if context(s)~=pid or call('INTERIOR','GET_INTERIOR_FROM_ENTITY',ped)~=0 or A.global_read(ownerIndex)~=owner or A.global_read(base)~=registered or not signature(base) or read(57771)~=1 or not same_tag(read(57772)) then h.candidate=nil;wait('remap context changed');return end
        report('STALE',desc..(' xyz=%.2f,%.2f,%.2f ownerName=%s'):format(x,y,z,tostring(ownerName)))
        local function gw(i,v) A.global_write(i,v);assert(A.global_read(i)==v,'global readback mismatch '..i) end
        local function lw(i,v) A.local_write(c,A.hash(c),i,v);assert(read(i)==v,'local readback mismatch '..i) end
         
        gw(base,-1);for i=1,4 do gw(base+i,0) end;gw(ownerIndex,-1)
         
        lw(57771,0);lw(57772,-1)
        h.candidate=nil;h.seen_inside=nil;h.last=nil
        h.verified_exit=h.verified_exit or {root=root,pid=pid,ped=ped,at=now,source='verified-remap'}
        report('VERIFIED',('remap cleared for player=%d; registration=-1 position=0,0,0 rotation=0 owner=-1 latch=0 tag=-1'):format(pid))
    end
    function h.tick(s,now)
        local ok,err=pcall(update,s,now)
        if not ok then h.failed=true;report('STOP',tostring(err)..' | solo/Avenger unaffected') end
    end
    return h
end
