 
 
local Registry=require('auroraui_enhanced.native_registry')
return function(A,player,log)
    local h={next=0,seen={},last=nil,last_board=nil,failed=false,native_errors={}}
    local c='fm_mission_controller'
    local B=20412; local O=29326; local V=23626+834+81
    local function report(tag,msg) log('BOGDAN AVENGER '..tag,msg) end
    local function wait(msg) if h.last~=msg then h.last=msg;report('WAIT',msg) end end
    local function range(v,a,b) return type(v)=='number' and math.tointeger(v) and v>=a and v<=b end
    local function read(i) return A.local_read(A.hash(c),i) end
    local function write(i,v,label)
        local old=read(i); if old==v then return end
        A.local_write(c,A.hash(c),i,v)
        assert(read(i)==v,label..' readback mismatch')
        report('VERIFIED',('%s local=%d %d -> %d'):format(label,i,old,v))
    end
     
     
    local function call(ns,name,...)
        local key=ns..'.'..name
        local scope=_G[ns]
        local wrapper=scope and scope[name]
        local fn=A.binding(ns,name,wrapper,true)
        local ok,v=false,'binding unavailable'
        if type(fn)=='function' then ok,v=pcall(fn,...) end
        if not ok or v==nil then
            if Registry.has(key) then ok,v=pcall(Registry.call,key,...) end
        end
        if ok and v~=nil then
            if h.native_errors[key] then
                h.native_errors[key]=nil;report('NATIVE RECOVERED',key)
            end
            return v
        end
        if not h.native_errors[key] then
            h.native_errors[key]=true
            report('NATIVE WAIT',key..' | '..tostring(v)..' | retrying; no objective writes')
        end
        return nil
    end
    local function boarded(count)
        local ped=call('PLAYER','PLAYER_PED_ID')
        if not range(ped,1,0x7fffffff) then return nil,'player ped unavailable' end
        if call('ENTITY','DOES_ENTITY_EXIST',ped)~=true then return nil,'player ped not verified' end
        if call('PED','IS_PED_INJURED',ped)~=false then return nil,'player health not verified' end
        local veh=call('PED','GET_VEHICLE_PED_IS_IN',ped,false)
        if not range(veh,1,0x7fffffff) then return nil,'not seated in a vehicle' end
        if call('ENTITY','DOES_ENTITY_EXIST',veh)~=true then return nil,'vehicle not verified' end
        local model=call('ENTITY','GET_ENTITY_MODEL',veh)
        if not range(model,-0x80000000,0xffffffff) then return nil,'vehicle model unavailable' end
        if (model&0xffffffff)~=(A.hash('avenger')&0xffffffff) then return nil,('not mission Avenger model=%u'):format(model&0xffffffff) end
        if call('PED','IS_PED_IN_VEHICLE',ped,veh,false)~=true then return nil,'Avenger seat not verified' end
        if call('VEHICLE','IS_VEHICLE_DRIVEABLE',veh,false)~=true then return nil,'Avenger not verified driveable' end
        local net=call('NETWORK','NETWORK_GET_NETWORK_ID_FROM_ENTITY',veh)
        if range(net,1,65535) then
            if call('NETWORK','NETWORK_DOES_NETWORK_ID_EXIST',net)~=true or call('NETWORK','NET_TO_VEH',net)~=veh then return nil,('Avenger network identity not verified | vehicle=%s direct=%s'):format(veh,net) end
            return net,'direct'
        end
         
         
        local found,foundslot;local entries={}
        for j=0,count-1 do
            local candidate=read(V+1+j)
            if range(candidate,1,65535) then
                local exists=call('NETWORK','NETWORK_DOES_NETWORK_ID_EXIST',candidate)
                local entity=exists==true and call('NETWORK','NET_TO_VEH',candidate) or nil
                entries[#entries+1]=('%d:%s/%s'):format(j,tostring(candidate),tostring(entity))
                if entity==veh then
                    if found then return nil,('ambiguous mission Avenger | vehicle=%d slots=%d,%d'):format(veh,foundslot,j) end
                    found,foundslot=candidate,j
                end
            end
        end
        if not found then return nil,('Avenger network ID unavailable | vehicle=%d direct=%s slots=%s'):format(veh,tostring(net),table.concat(entries,',')) end
        return found,'mission-list'
    end
    local function state(base,slot,t) return read(O+base+1+slot*5+1+t) end
    local function task(slot,t,step)
        return state(1186,slot,t)==4 and state(1347,slot,t)==step
    end
     
    local tables={{10,96,17,241},{182,283,20,242},{384,785,80,243},{1186,1347,32,244},{1508,1669,32,245}}
    local function sole_task(slot,t,step)
        for _,a in ipairs(tables) do
            local count=read(B+a[4]); if not range(count,0,a[3]) or read(O+a[1])~=a[3] or read(O+a[2])~=a[3] then return false end
            for j=0,count-1 do
                if not (a[1]==1186 and j==slot) then
                    local typ=state(a[1],j,t)
                    if typ~=0 and state(a[2],j,t)==step then return false end
                end
            end
        end
        return true
    end
    function h.reset() h.next=0;h.seen={};h.last=nil;h.last_board=nil;h.failed=false;h.native_errors={} end
    local function update(s,now)
        if not s.enabled or not s.in_finale or not s.root then h.reset();return end
        if h.failed or now<h.next then return end
        h.next=now+100
        if not A.online() or A.transition() or A.threads(c)~=1 or A.threads('fm_mission_controller_2020')~=0 or A.threads('fm_mission_controller_v3')~=0 then wait('online/controller context not verified');return end
        local root=A.global_read(4718592+139431)&0xffffffff
        if root==0 or root==0xffffffff or root~=s.root or root~=(A.global_read(262145+4708+1+8)&0xffffffff) then wait('Bogdan root not verified');return end
        local pid,n=player(); if pid==nil or n~=1 or A.host(c)~=true then wait('solo player/host not verified');return end
        if read(B)~=9 then h.seen={}; h.last_board=nil;wait('waiting for active gameplay');return end
        if read(B+993)~=2 or read(B+1777)~=1 or read(B+1004)~=4 or read(32785)~=32 or read(O)~=4 or read(V)~=32 or read(O+1186)~=32 or read(O+1347)~=32 then wait('controller arrays not initialized');return end
        local p=read(3284);if not range(p,0,31) or p~=read(3285) then wait('participant row not verified');return end
        local row=32785+1+p*294; local t=read(row+1)
        if t~=0 and t~=1 then wait('participant team not verified');return end
        local e=1-t
        if read(B+1004+1+t)~=1 or read(B+1004+1+e)~=0 then wait('real team populations not one/zero');return end
        local f=read(B+1)
         
         
         
        if (f&((1<<16)|(1<<20)|(1<<(9+t))))~=0 then wait(('occupied team/mission terminal flags=%u'):format(f&0xffffffff));return end
        if call('CUTSCENE','IS_CUTSCENE_PLAYING')~=false then wait('cutscene or cutscene state unavailable');return end
        local count=read(B+244); if not range(count,1,32) then wait('vehicle count unavailable');return end
        local net,reason=boarded(count); if not net then h.last_board=nil;wait(reason);return end
        local slot
        for j=0,count-1 do if read(V+1+j)==net then if slot then wait('ambiguous mission vehicle');return end;slot=j end end
        if slot==nil then wait('Avenger not registered to mission vehicle list');return end
        local own,empty=read(O+1+t),read(O+1+e)
        local detail=('net=%d slot=%d team=%d ownStep=%d emptyStep=%d ownType=%d emptyType=%d'):format(net,slot,t,own,empty,state(1186,slot,t),state(1186,slot,e))
        if h.last_board~=detail then h.last_board=detail;report('BOARDED',detail..(' flags=%u ownRegistration=%d identity=%s'):format(f&0xffffffff,read(row+7),reason)) end
         
        if range(own,0,16) and task(slot,t,own) and read(row+7)==-1 then
            write(row+7,slot,'actual participant vehicle registration')
        end
         
         
        if (f&(1<<(9+e)))~=0 then wait(('vacant team %d already retired; boarding observed, no vacant advance | %s'):format(e,detail));return end
        if not range(empty,0,16) or not task(slot,e,empty) then wait('vacant team not on matching boarding task | '..detail);return end
        if not sole_task(slot,e,empty) then wait('vacant team has other tasks or task arrays unverified | '..detail);return end
        if read(B+1057+1+e)~=-1 or read(B+11)~=4 or read(B+1549)~=4 or read(O+5)~=4 then wait('vacant stage override or objective array unverified | '..detail);return end
        local key=('%u:%d:%d:%d:%d'):format(root,net,e,empty,read(O+5+1+e))
        if h.seen[key] then return end
        local advance=1<<(17+e)
        if (read(B+2)&advance)~=0 then h.seen[key]=true;return end
         
        if read(O+1+e)~=empty or not task(slot,e,empty) or read(B+1004+1+e)~=0 or (read(B+1)&((1<<16)|(1<<20)|(1<<(9+t))|(1<<(9+e))))~=0 or boarded(count)~=net then wait('boarding context changed before write');return end
        h.seen[key]=true
        local bit=1<<empty
        write(B+1549+1+e,read(B+1549+1+e)|bit,'vacant boarding started')
        write(B+11+1+e,read(B+11+1+e)|bit,'vacant boarding completion')
        write(B+2,read(B+2)|advance,'vacant team objective advance request')
        report('TRIGGERED',detail..' | key='..key)
    end
    function h.tick(s,now)
        local ok,err=pcall(update,s,now)
        if not ok then h.failed=true;report('STOP',tostring(err)..' | solo minimum hold unaffected') end
    end
    return h
end
