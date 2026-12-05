 
 
 
local Registry=require('auroraui_enhanced.native_registry')
return function(A,player,sub,log)
    local h={next=0,last=nil,exit=nil,step=nil,candidate=nil,done=false,failed=false}
    local c='fm_mission_controller';local B,O=20412,29326
    local function report(tag,msg) log('BOGDAN EXTRACTION '..tag,msg) end
    local function wait(msg) if h.last~=msg then h.last=msg;report('WAIT',msg) end end
    local function read(i) return A.local_read(A.hash(c),i) end
    local function int(v) return type(v)=='number' and math.tointeger(v) or nil end
    local function call(ns,name,...)
        local scope=_G[ns];local fn=A.binding(ns,name,scope and scope[name],true)
        if type(fn)=='function' then local ok,v=pcall(fn,...);if ok and v~=nil then return v end end
        local key=ns..'.'..name
        if Registry.has(key) then local ok,v=pcall(Registry.call,key,...);if ok then return v end end
    end
    local function context(s,e)
        if not s.enabled or not s.in_finale or not s.root then return nil,'solo finale not active' end
        if not A.online() or A.transition() then return nil,'online transition or offline' end
        if A.threads(c)~=1 or A.threads('fm_mission_controller_2020')~=0 or A.threads('fm_mission_controller_v3')~=0 then return nil,'unique classic controller not verified' end
        local root=A.global_read(4718592+139431)&0xffffffff
        if root~=3883215059 or root~=s.root or root~=(A.global_read(262145+4708+1+8)&0xffffffff) or e.root~=root then return nil,'mission root mismatch' end
        local pid,n=player(); if pid~=e.pid or n~=1 then return nil,('solo identity/count mismatch pid=%s count=%s'):format(tostring(pid),tostring(n)) end
        local host=A.host(c);if host~=true then return nil,'script host='..tostring(host) end
        for _,v in ipairs({{B,9,'phase'},{B+993,2,'team count'},{B+1777,1,'initial players'},{B+1004,4,'team array'},{B+1005,1,'team 0 players'},{B+1006,0,'team 1 players'},{32785,32,'participant array'},{O,4,'objective array'},{O+5,4,'sequence array'}}) do
            local actual=read(v[1]);if actual~=v[2] then return nil,('%s=%s expected=%d'):format(v[3],tostring(actual),v[2]) end
        end
        local f=read(B+1)
        if (f&((1<<16)|(1<<20)|(1<<9)))~=0 or (f&(1<<10))==0 then return nil,('team/terminal flags=%u'):format(f&0xffffffff) end
        local p=int(read(3284));if not p or p<0 or p>31 or p~=read(3285) then return nil,'participant index mismatch' end
        local team=read(32785+1+p*294+1);if team~=0 then return nil,'participant team='..tostring(team) end
        local override=read(B+1058);if override~=-1 then return nil,'stage override='..tostring(override) end
        if call('CUTSCENE','IS_CUTSCENE_PLAYING')~=false then return nil,'cutscene active or unknown' end
        local step=int(read(O+1));local seq=int(read(O+6));if not step or step<0 or step>16 or not seq or seq<0 then return nil,('invalid objective step=%s sequence=%s'):format(tostring(step),tostring(seq)) end
        return step,seq
    end
    local function occupied(e)
        local ped=int(call('PLAYER','PLAYER_PED_ID'))
        if ped~=e.ped or not ped or ped<=0 then return nil,'player ped changed' end
        if call('ENTITY','DOES_ENTITY_EXIST',ped)~=true or call('PED','IS_PED_INJURED',ped)~=false then return nil,'player ped not verified alive' end
        local interior=call('INTERIOR','GET_INTERIOR_FROM_ENTITY',ped);if interior~=0 then return nil,'not exterior interior='..tostring(interior) end
        local veh=int(call('PED','GET_VEHICLE_PED_IS_IN',ped,false))
        if not veh or veh<=0 or call('ENTITY','DOES_ENTITY_EXIST',veh)~=true then return nil,'not in verified vehicle' end
        local model=int(call('ENTITY','GET_ENTITY_MODEL',veh))
        if not model or (model&0xffffffff)~=(A.hash('avenger')&0xffffffff) then return nil,'not Avenger model='..tostring(model) end
        if call('PED','IS_PED_IN_VEHICLE',ped,veh,false)~=true then return nil,'Avenger seat not verified' end
        if call('VEHICLE','IS_VEHICLE_DRIVEABLE',veh,false)~=true then return nil,'Avenger not verified driveable' end
        return veh
    end
    local function signature()
         
         
        return read(B+1690)==13 and read(B+47)==1 and read(13595)==0 and read(64655)==0
    end
    function h.reset() h.next=0;h.last=nil;h.exit=nil;h.step=nil;h.seq=nil;h.candidate=nil;h.done=false;h.failed=false;h.request=nil end
    function h.manual(s)
         
        if s.enabled and s.in_finale then h.done=true;h.candidate=nil end
        if s.enabled and s.in_finale then
            local ok,msg=pcall(function()return ('step=%d sequence=%d advanceFlags=%u reason=%d swipeRequired=%d'):format(read(O+1),read(O+6),read(B+2)&0xffffffff,read(B+1690),read(B+47))end)
            if ok then report('MANUAL',msg) end
        end
    end
    local function update(s,now)
        if not s.enabled then h.reset();return end
        if h.failed or now<h.next then return end;h.next=now+250
        local e=sub.verified_exit
        if not e then h.candidate=nil;wait('waiting for observed or repaired submarine exit');return end
        local step,seq=context(s,e)
        if not step then h.candidate=nil;wait('context rejected: '..tostring(seq));return end
        if h.request then
            if step~=h.request.step or seq~=h.request.seq then report('ADVANCED',('step=%d -> %d sequence=%d -> %d'):format(h.request.step,step,h.request.seq,seq));h.request=nil
            elseif now-h.request.at>=10000 then report('UNCONFIRMED','controller has not advanced; no automatic retry');h.request=nil end
        end
        if h.done then return end
        if h.exit~=e then
            if now-e.at>1000 then h.done=true;wait("exit objective was not captured in time");return end
            h.exit=e;h.step=step;h.seq=seq;h.candidate=nil
            report('ARMED',('verified submarine exit source=%s | team=0 step=%d sequence=%d signature=%s'):format(tostring(e.source),step,seq,tostring(signature())))
        end
        if step~=h.step or seq~=h.seq then h.done=true;wait('objective advanced naturally or manually; no automatic skip');return end
        if not signature() then h.candidate=nil;wait(('stall signature not matched | step=%d sequence=%d reason=%d swipeRequired=%d swipeCount=%d swipeFlags=%d'):format(step,seq,read(B+1690),read(B+47),read(13595),read(64655)));return end
        if (read(B+2)&(1<<17))~=0 then h.done=true;wait('team 0 advance already requested');return end
        local veh,why=occupied(e)
        if not veh then h.candidate=nil;wait(('boarding rejected: %s | step=%d sequence=%d'):format(tostring(why),step,seq));return end
        if not h.candidate or h.candidate.veh~=veh then h.candidate={veh=veh,at=now};report('BOARDED',('vehicle=%d step=%d sequence=%d; confirming seat'):format(veh,step,seq));return end
        if now-h.candidate.at<750 then return end
        local checkStep,checkSeq=context(s,e)
        if checkStep~=step or checkSeq~=seq or sub.verified_exit~=e or not signature() or occupied(e)~=veh then h.candidate=nil;wait('boarding context changed');return end
        local old=read(B+2);if (old&(1<<17))~=0 then h.done=true;wait('team 0 advance already requested on final check');return end
        h.done=true  
        local value=old|(1<<17)
        A.local_write(c,A.hash(c),B+2,value)
        local actual=read(B+2)
        if (actual&(1<<17))==0 then report('UNCONFIRMED',('advance bit readback=%u; no retry'):format(actual&0xffffffff)) else report('VERIFIED',('team=0 step=%d sequence=%d local=%d %u -> %u'):format(step,seq,B+2,old&0xffffffff,actual&0xffffffff)) end
        h.request={step=step,seq=seq,at=now}
    end
    function h.tick(s,now) local ok,err=pcall(update,s,now);if not ok then h.failed=true;report('STOP',tostring(err)..' | solo and map fix unaffected') end end
    return h
end
