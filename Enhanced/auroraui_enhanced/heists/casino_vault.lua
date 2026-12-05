 
 
return function(A,trace,status)
    local M={}; local controller='fm_mission_controller'
    local root_index=4718592+139431
    local zone_count=4718592+230288
    local zone_base=4718592+230289
    local hash,root,seen_active,freeze,grab,held,next_scan,zone,previous_clock,clock_kind,scan_state
    local burst, blocked_cart, model_lookup, pickup_reason, pickup_at, pickup_state
    local function report(tag,msg) trace.event('CASINO '..tag,msg) end
    local function release(reason)
        if held then report('VAULT RELEASE',reason) end
        held=nil; previous_clock=nil; clock_kind=nil
    end
    local function stop(reason)
        release(reason); if freeze or grab then report('TOOLS STOP',reason) end
        freeze=false; grab=false; pickup_reason=nil;pickup_at=nil;pickup_state=nil; burst=nil; blocked_cart=nil; hash=nil; root=nil; seen_active=false; zone=nil; next_scan=nil; scan_state=nil
    end
    local function context(arming)
        A.ready(true)
        assert(not A.transition(),'Session transition in progress')
        assert(A.threads(controller)==1,'Exactly one classic mission controller required')
        assert(A.threads('fm_mission_controller_2020')==0 and A.threads('fm_mission_controller_v3')==0,'Ambiguous controller')
        local current=A.global_read(root_index)&0xffffffff
        assert(current~=0 and current~=0xffffffff,'Mission root unavailable')
        if root then assert(current==root,'Casino mission changed')
        else
            local found=false
            for i=0,20 do if (A.global_read(262145+6059+1+i)&0xffffffff)==current then found=true;break end end
            assert(found,'Not a mapped Casino finale')
        end
        if arming then assert(A.host(controller)==true,'Casino script host not verified') end
        local h=A.hash(controller); local phase=A.local_read(h,20412)
        assert(phase>=0 and phase<12,'Casino finale ended')
        return h,current,phase
    end
    local function solo(h)
        assert(A.local_read(h,20412+1777)==1 and A.local_read(h,20412+993)==1,'Vault freeze requires a solo finale')
    end
    local function signed32(x)
        x=x&0xffffffff; return x>=0x80000000 and x-0x100000000 or x
    end
    local function read_native(ns,name,...)
        local wrappers=_G[ns]; local f=A.binding(ns,name,wrappers and wrappers[name],true)
        if f then return f(...) end
        return require('auroraui_enhanced.native_registry').call(ns..'.'..name,...)
    end
    local function timer_clock()
        local network=read_native('NETWORK','NETWORK_IS_GAME_IN_PROGRESS')
        assert(network==true or network==false or network==0 or network==1,'Timer clock mode unavailable')
        local kind=(network==true or network==1) and 'network' or 'game'
        local n=kind=='network' and read_native('NETWORK','GET_NETWORK_TIME') or read_native('MISC','GET_GAME_TIMER')
        return signed32(assert(math.tointeger(n),'Timer clock unavailable')),kind
    end
    local function zone_field(i,field) return zone_base+1+i*194+field end
    local function scan(now)
        if not scan_state then
            if next_scan and now>=next_scan-250 and now<next_scan then return end
            local count=A.global_read(zone_count); assert(count>=0 and count<=32,'Unexpected vault zone count')
            scan_state={count=count,index=0}
        end
        local st=scan_state
         
        for _=1,4 do
            if st.index>=st.count then break end
            local i=st.index;st.index=i+1
            if A.global_read(zone_field(i,11))==45 then
                assert(st.found==nil,'Ambiguous Casino vault zone');st.found=i
            end
        end
        if st.index>=st.count then zone=st.found;scan_state=nil;next_scan=now+250 end
    end
    local function timer_tick(now)
        if not zone then scan(now) end
        if zone==nil then return end
        assert(A.global_read(zone_field(zone,11))==45,'Vault zone changed')
        assert(A.local_read(hash,62926)==32,'Unexpected stopwatch array')
        local addr=62926+1+zone*2
        local mask=1<<zone
        local flags=A.local_read(hash,62991)|A.local_read(hash,62992)
        local init=A.local_read(hash,addr+1)
        if (flags&mask)~=0 or init==0 then release('countdown inactive or vault exited');return end
        assert(init==1,'Unexpected stopwatch state')
        local duration=A.global_read(zone_field(zone,44))
        assert(duration>0 and duration<=3600000,'Invalid vault countdown duration')
        local clock,kind=timer_clock()
        local start=A.local_read(hash,addr)
        if held and (held.addr~=addr or held.duration~=duration or clock_kind~=kind or start~=held.last_start) then
             
            release('stopwatch changed')
        end
        local elapsed=math.abs(signed32(clock-start))
        if elapsed>=duration then release('countdown already expired');return end
        if not held then
            solo(hash); assert(A.host(controller)==true,'Casino script host lost')
            held={addr=addr,duration=duration,elapsed=elapsed,last_start=start};clock_kind=kind
            report('VAULT FREEZE',('zone=%d remaining=%dms'):format(zone,duration-elapsed))
        end
        if previous_clock and math.abs(signed32(clock-previous_clock))>2000 then
             
            release('clock discontinuity');return
        end
        previous_clock=clock
        local wanted=signed32(clock-held.elapsed)
        if wanted~=start then
            solo(hash); assert(A.host(controller)==true,'Casino script host lost')
            A.local_write(controller,hash,addr,wanted)
            assert(A.local_read(hash,addr)==wanted,'Vault stopwatch write mismatch')
            held.last_start=wanted
        end
    end
     
     
     
    local function truth(v) return v==true or v==1 end
    local function burst_context()
        if A.local_read(hash,32785)~=32 or A.local_read(hash,20412+1645)~=32
            or A.local_read(hash,20412+2619)~=32 or A.global_read(4980736+7128)~=32 then return nil,"table headers" end
        if A.local_read(hash,20412+1777)~=1 or A.local_read(hash,20412+993)~=1 then return nil,"not solo" end
        local p=A.local_read(hash,3284)
        if p<0 or p>=32 then return nil,"participant index" end
        local row=32785+1+p*294
        local cart=A.local_read(hash,row+27)
        if cart<0 or cart>=32 or (A.local_read(hash,row+28)&(1<<cart))==0
            or A.local_read(hash,20412+1645+1+cart)~=p or A.local_read(hash,row+26)~=-1 then return nil,"cart ownership/interaction" end
        if A.local_read(hash,11154)~=1 then return nil,"outer grab state" end
        local prop=4980736+7128+1+cart*668
        if not model_lookup then
            model_lookup={}
            for _,prefix in ipairs({'ch_prop_ch_cash_trolly_01','ch_prop_cash_low_trolly_01','ch_prop_gold_trolly_01','ch_prop_diamond_trolly_01'}) do
                for _,suffix in ipairs({'a','b','c'}) do
                    local h=A.hash(prefix..suffix)
                    if type(h)=='number' then model_lookup[h&0xffffffff]=prefix..suffix end
                end
            end
        end
        local model=model_lookup[A.global_read(prop+16)&0xffffffff]
        if not model then return nil,"not a recognized trolley model" end
         
         
        local unit=A.local_read(hash,10713+10)
        local other=A.local_read(hash,10713+11)
        if unit<=0 or unit>10000000 or unit~=other then return nil,('unequal/unavailable grab units %s/%s'):format(unit,other) end
        local step=A.local_read(hash,10713+6)
        if step<0 or step>=45 then return nil,"grab step outside trolley range" end
        local take=A.local_read(hash,20412+2686)
        local collected=A.local_read(hash,20412+2619+1+cart)
        if take<0 or collected<0 then return nil,"accounting unavailable" end
        return cart,model,unit,step,take,collected
    end
    local function pickup_wait(now,reason)
        if pickup_reason~=reason and (not pickup_at or now-pickup_at>=1000) then
            pickup_reason=reason;pickup_at=now;report('PICKUP WAIT',reason)
        end
    end
    local function burst_tick(now)
        local cart,model,unit,step,take,collected=burst_context()
        if cart==nil then burst=nil;pickup_wait(now,model or 'grab context unavailable');return end
        if blocked_cart==cart then return end
        if blocked_cart~=nil then blocked_cart=nil end
        local ped=read_native('PLAYER','PLAYER_PED_ID')
        if type(ped)~='number' or ped<=0 or truth(read_native('PED','IS_PED_INJURED',ped)) or truth(read_native('HUD','IS_PAUSE_MENU_ACTIVE')) then pickup_wait(now,'ped unavailable or pause menu');return end
        local net=A.local_read(hash,10713+9)
        if net<0 then pickup_wait(now,"network scene unavailable");return end
        local scene=read_native('NETWORK','NETWORK_GET_LOCAL_SCENE_FROM_NETWORK_ID',net)
        if type(scene)~='number' or scene<0 or not truth(read_native('PED','IS_SYNCHRONIZED_SCENE_RUNNING',scene)) then pickup_wait(now,'scene not running');return end
        local phase=read_native('PED','GET_SYNCHRONIZED_SCENE_PHASE',scene)
        if type(phase)~='number' or phase<0 or phase>=0.97 then pickup_wait(now,"scene phase unavailable or ending");return end
        if not burst or burst.cart~=cart or burst.net~=net then
            burst={cart=cart,net=net,step=step,take=take,collected=collected,at=now}
            report('PICKUP BURST START',('cart=%d model=%s unit=%d step=%d take=%d'):format(cart,model,unit,step,take))
        end
        local b=burst
        local function fallback(why)
            blocked_cart=cart;burst=nil
            report('PICKUP BURST FALLBACK',('cart=%d %s; normal auto pickup continues'):format(cart,why))
        end
        if step<b.step or collected<b.collected then fallback('accounting reset');return end
        if step>b.step or collected>b.collected then
             
            local delta=collected-b.collected
            if step>b.step and delta==(step-b.step)*unit and take>b.take then
                report('PICKUP BURST CREDIT',('cart=%d step=%d collected=%d take=%d delta=%d'):format(cart,step,collected,take,delta))
                b.step=step;b.take=take;b.collected=collected;b.at=now
            elseif now-b.at>1500 then fallback('unconfirmed credit');return
            else return end
        elseif now-b.at>1500 then fallback('no verified credit progress');return end
         
        local rate=model:find('gold',1,true) and 2.4 or 3.0
        read_native('PED','SET_SYNCHRONIZED_SCENE_RATE',scene,rate)
        local actual=read_native('PED','GET_SYNCHRONIZED_SCENE_RATE',scene)
        if type(actual)~='number' or math.abs(actual-rate)>0.05 then fallback('scene rate readback mismatch');return end
    end
    local function grab_tick(now)
        local state=A.local_read(hash,10713)
        if state~=pickup_state then pickup_state=state;if state>=1 and state<=5 then report('PICKUP STATE',tostring(state)) end end
        if state~=3 and state~=4 then burst=nil;blocked_cart=nil;return end
        if (A.local_read(hash,10713+12)&((1<<2)|(1<<3)))~=0 then burst=nil;return end
        assert(A.host(controller)==true,'Casino script host lost')
         
         
        if state==3 then A.local_write(controller,hash,10713,4); assert(A.local_read(hash,10713)==4,'Grab state readback mismatch')
        else
            A.float_local(controller,hash,10713+15,1.5)
            A.float_local(controller,hash,10713+14,1.5)
            if not blocked_cart then
                local ok,err=pcall(burst_tick,now)
                if not ok then
                    blocked_cart=-1;burst=nil;report('PICKUP BURST FALLBACK',tostring(err)..'; normal auto pickup continues')
                end
            end
        end
    end
    local function arm(which,value)
        if not value then
            if which=='freeze' then freeze=false;release('manual off') else grab=false;burst=nil;blocked_cart=nil end
            if not freeze and not grab then stop('both off') end
            return which=='freeze' and 'Vault freeze off' or 'Fast auto pickup off'
        end
        local h,r,phase=context(true)
        if which=='freeze' then solo(h) end
        hash=h;root=r;seen_active=seen_active or phase==9
        if which=='freeze' then freeze=true; zone=nil; next_scan=nil;scan_state=nil;release('rearmed')
        else grab=true;burst=nil;blocked_cart=nil;pickup_at=nil;pickup_reason=nil;pickup_state=nil end
        report('TOOLS ARM',which..' | root='..root)
        return which=='freeze' and 'Vault freeze armed; waiting for vault countdown (solo)' or 'Fast auto pickup armed; start grabbing normally'
    end
    M.toggles={
        {key='casino_vault_freeze',title='Freeze Vault Timer',category=4,get=function()return freeze==true end,set=function(v)return arm('freeze',v)end},
        {key='casino_fast_pickup',title='Fast Auto Pickup',category=5,get=function()return grab==true end,set=function(v)return arm('grab',v)end}
    }
    function M.tick(now)
        if not freeze and not grab then return end
        local ok,err=pcall(function()
            local h,_,phase=context(false)
            assert(h==hash,'Controller changed')
            if phase~=9 then
                release('not active gameplay');assert(not seen_active,'Casino active gameplay ended');return
            end
            seen_active=true
            if freeze then timer_tick(now) end
            if grab then grab_tick(now) end
        end)
        if not ok then stop(tostring(err));status('Casino tools stopped: '..tostring(err)) end
    end
    function M.shutdown() stop('shutdown') end
    return M
end
