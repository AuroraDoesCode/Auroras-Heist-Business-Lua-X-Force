 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'kortz','Kortz Center','Auto Complete Preps','Inspect Kortz Planning Progress',
        {'Kortz Mission Diagnostics','Refresh Status'},'Difficulty',{'Normal','Hard'},false)

    local A=require('auroraui_enhanced.heists.runtime_api')
    local controller='fm_mission_controller_v3'
    h.connected=true; h.last='Ready; no actions performed'; h.live_actions={}
    h.mission_status={controller=controller,checked=false}
    local function run(fn,...)
        local ok,result=pcall(fn,...)
        h.last=ok and (type(result)=='string' and result or 'Action requested; verify in game') or ('Error: '..tostring(result):gsub('^.-:%d+: ',''))
        note(h.title..': '..h.last); return ok,result
    end
    h.run=run
    local function ready(activity)
        A.ready(activity)
        local owned=false; for _,n in ipairs({'AJ','MD','TH'}) do if A.getstat('MPX_MANSION_'..n..'_PLANNING_ROOM')>0 then owned=true end end; assert(owned,'Mansion planning room required')
    end
    local function batch(values)
        for _,v in ipairs(values) do A.setstat(v[1],type(v[2])=='function' and v[2]() or v[2]) end
    end
    local trace_log=require('auroraui_enhanced.mission_trace')
     
     
    local function reload_board(message)
        local ok,status=pcall(function()
            local name='kortz_planning'
            local count=A.threads(name)
            if count==0 then return 'Board closed; open it to see changes' end
            assert(count==1,'Planning board instance unavailable or ambiguous')
            ready(nil)
            for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do
                assert(A.threads(n)==0,'Mission running or thread query unavailable')
            end
            assert(A.global_read(1980570+1092)==PLAYER.PLAYER_ID(),'Planning board belongs to another player or owner unavailable')
            local hash=A.hash(name)
            local state=A.local_read(hash,599)
            if state==2 then return 'Board already closing; reopen to see changes' end
            assert(state==1,'Planning board not ready')
            assert(A.threads(name)==1,'Planning board context changed')
            A.local_write(name,hash,599,2)
            return 'Board reload requested; reopen to see changes'
        end)
        if not ok then status='Board reload skipped: '..tostring(status):gsub('^.-:%d+: ','') end
        trace_log.event('KORTZ BOARD RELOAD',message..' | '..status)
        return message..'; '..status
    end
    local function mission_hash(name)
        A.ready(nil); name=name or controller
        assert(A.active(name),'Mission controller inactive: '..name)
        local own,host,reason=A.host(name)
        assert(own~=nil,'Mission host unavailable: '..tostring(reason)); assert(own,'Mission hosted by player '..tostring(host))
        return A.hash(name)
    end
    local function write_mission(fields,name)
        name=name or controller; local hash=mission_hash(name); local values={}
        for i,f in ipairs(fields) do local v=A.local_read(hash,f[1]); values[i]=assert(math.tointeger(type(f[2])=='function' and f[2](v) or f[2]),'Invalid local value') end
        for i,f in ipairs(fields) do
            assert(A.threads(name)==1 and mission_hash(name)==hash,'Mission context changed')
            A.local_write(name,hash,f[1],values[i])
            assert(A.local_read(hash,f[1])==values[i],'Mission local readback mismatch: '..f[1])
        end
    end
    local identity_snapshot
    function h.refresh_mission()
        local status={controller=controller,checked=true}
        local ok,err=pcall(function()
            status.threads=assert(A.threads(controller),'Thread query unavailable')
            if status.threads>0 then
                status.owned,status.host,status.reason=A.host(controller,true)
                local info=identity_snapshot()
                status.identity=info.variant; status.identity_id=info.id
                trace_log.event('KORTZ IDENTITY',info.detail)
                status.reason=info.variant and ('Variant '..info.variant) or 'Unrecognised mission ID; see log'
            end
        end)
        if not ok then status.error=tostring(err) end
        h.mission_status=status; h.last=status.error and 'Controller status unavailable' or ('Controller threads: '..status.threads..(status.identity_id and ('; ID: '..status.identity_id..'; variant: '..tostring(status.identity or 'unknown')) or ''))
        note(h.title..': '..h.last); return ok,status
    end
    local function action(label,fn) h.actions[#h.actions+1]=label; h.live_actions[label]=fn end
    local function planning(label,fn) h.planning_actions=h.planning_actions or {}; h.planning_actions[#h.planning_actions+1]=label; h.live_actions[label]=fn end
    h.actions={}; action('Mission Diagnostics',h.refresh_mission)
    local context
    local function cutscene()
        context('cutscene')
        assert(assert(A.binding('CUTSCENE','IS_CUTSCENE_PLAYING',CUTSCENE and CUTSCENE.IS_CUTSCENE_PLAYING))(),'No cutscene playing')
        assert(A.binding('CUTSCENE','STOP_CUTSCENE_IMMEDIATELY',CUTSCENE and CUTSCENE.STOP_CUTSCENE_IMMEDIATELY))()
        return 'Cutscene skip requested'
    end
    h.add_field('painting','Painting target',{'La Derniere Debauche','Hare Oneself Think','The Downfall of Rome','Brother Brother','A Cast of Characters','Gone To Seed','True Love','Breathless','Consumato','I Hear Voices','Winter, Nowhere in Particular','The Girl With the Pearl Necklace','Chat on Fruit','Pumpkin','Twindifference','Stacks Study V','I, Fruit','To Beat About the Bush','In Excess of Success','Juiced','A Winding Road Home','Teckels','Trust','Until Death','What Are Melons?','The Outcome of Endeavour','Mi O Melee'})
    h.reset='Reset Kortz Planning'
    local function plan() ready(nil); for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do assert(A.threads(n)==0,'Mission running or thread query unavailable') end end
    local function target() return assert(math.tointeger(A.getstat('MPX_K26_HEIST_TARGET')),'Target unavailable') end
    local function prepare_preps() plan(); local t=target(); local old=A.getstat('MPX_K26_GENERAL_BS'); batch({{'MPX_K26_GENERAL_BS2',-1},{'MPX_K26_ROBBERY_PROG',65535},{'MPX_K26_SCOPING_BS',-1},{'MPX_K26_POI_BS',-1},{'MPX_K26_GENERAL_BS',(~(1<<28))|(old&(1<<28))},{'MPX_K26_HEIST_TARGET',t}}); return 'Preps updated' end
    h.live_actions[h.prep]=function() return reload_board(prepare_preps()) end
    function h.reset_planning() plan(); local t=target(); batch({{'MPX_K26_GENERAL_BS2',0},{'MPX_K26_ROBBERY_PROG',1},{'MPX_K26_SCOPING_BS',-1},{'MPX_K26_POI_BS',-1},{'MPX_K26_GENERAL_BS',0},{'MPX_K26_HEIST_TARGET',t}}); local i=1985024+1+PLAYER.PLAYER_ID()*149+137; A.global_write(i,A.global_read(i)&~(1<<28)); return reload_board('Planning reset') end
    local function apply_target_and_difficulty() plan(); A.setstat('MPX_K26_HEIST_TARGET',h.field_values.painting-1); local i=1985024+1+PLAYER.PLAYER_ID()*149+137; local mask=1<<28; local function change(v) return h.choice==2 and (v|mask) or (v&~mask) end; A.setstat('MPX_K26_GENERAL_BS',change(A.getstat('MPX_K26_GENERAL_BS'))); A.global_write(i,change(A.global_read(i))); return 'Planning selections applied' end
    planning('Apply target and difficulty',apply_target_and_difficulty)
    planning('Inspect planning progress',function() ready(nil); return 'Target: '..target()..' / progress: '..A.getstat('MPX_K26_ROBBERY_PROG') end)
    local function signed32(v) v=v&0xffffffff; return v>=0x80000000 and v-0x100000000 or v end
     
     
     
    local static_ids={97645458,-1784228215,1207616054,-1792579181,-425660339,-1938166757,2029245399}
    local function read_id(index)
        local ok,v=pcall(A.global_read,index)
        if ok and math.tointeger(v) then return signed32(v) end
    end
    local function variant_of(id,registered)
        if not id or id==0 or id==-1 then return nil end
        for i,v in ipairs(static_ids) do if v==id then return i+15 end end
        for i=3,9 do if registered[i]==id then return i+13 end end
    end
    identity_snapshot=function()
        local registered,parts={},{}
        for i=3,9 do registered[i]=read_id(262145+37988+1+i); parts[#parts+1]=i..':'..tostring(registered[i]) end
        local id=read_id(4718592+139431)
        local secondary=read_id(1951218+4304)
        local variant=variant_of(id,registered)
        local secondary_variant=variant_of(secondary,registered)
        local ok,phase=pcall(function() return A.local_read(A.hash(controller),57250) end)
        local detail='v3_threads='..tostring(A.threads(controller))..' planning_threads='..tostring(A.threads('kortz_planning'))..' id='..tostring(id)..' variant='..tostring(variant)..' secondary='..tostring(secondary)..' secondary_variant='..tostring(secondary_variant)..' phase='..tostring(ok and phase or 'unavailable')..' registered=['..table.concat(parts,',')..']'
        return {id=id,variant=variant,detail=detail}
    end
    local last_identity_error
    context=function(scope)
        A.ready(nil); assert(A.threads(controller)==1,'Exactly one Kortz controller required')
        for _,other in ipairs({'fm_mission_controller','fm_mission_controller_2020'}) do assert(A.threads(other)==0,'Other controller active or unavailable') end
         
        local id=read_id(4718592+139431)
        local variant=variant_of(id,{})
        if not variant and id and id~=0 and id~=-1 then
            for i=3,9 do if read_id(262145+37988+1+i)==id then variant=i+13;break end end
        end
         
        local extended_scope=(scope=='bag' or scope=='finish' or scope=='cutscene') and variant and variant>=16 and variant<=22
        if variant~=21 and variant~=22 and not extended_scope and not (scope=='interaction' and (variant==19 or variant==20)) then
            local info=identity_snapshot()
            if info.detail~=last_identity_error then last_identity_error=info.detail; trace_log.event('KORTZ IDENTITY REJECTED',info.detail) end
            error((scope=='bag' and 'Recognised Kortz bag mission required (ID ' or scope=='interaction' and 'Recognised Kortz interaction mission required (ID ' or 'Recognised Kortz finale required (ID ')..tostring(id)..', variant '..tostring(variant or 'unknown')..'; see KORTZ IDENTITY REJECTED)',2)
        end
        last_identity_error=nil
        return (scope=='bag' or scope=='cutscene') and A.hash(controller) or mission_hash(),id,variant
    end
    local function completion_snapshot(hash,id,variant)
        local out={'id='..id,'variant='..variant}
        local fields={{'phase',57250},{'flags1',57251},{'flags3',57253},{'flags4',57254},{'team count',57250+1499},{'team state count',57250+1501},{'active team index count',57250+1500},{'additional loot',60737+1376+60},{'fingerprint state',26866},{'vault state',27914},{'collection state',29366},{'hack interaction',31114},{'team result bits',57250+1577},{'team score 0',57250+1776+1},{'team outcome 0',57250+3068+1},{'team result pending 0',57250+3276+1},{'team participant count 0',57250+1510+1}}
        local phase
        for _,f in ipairs(fields) do local ok,v=pcall(A.local_read,hash,f[2]);if not ok then v='Unavailable' end;if f[1]=='phase' then phase=v end;out[#out+1]=f[1]..'='..tostring(v) end
        return table.concat(out,' | '),phase
    end
    local completion_trace={enabled=false}
    action('Inspect completion state',function() local hash,id,variant=context('finish');local s,phase=completion_snapshot(hash,id,variant);trace_log.event('KORTZ COMPLETION SNAPSHOT',s);return 'Phase: '..tostring(phase)..'; details in trace' end)
    action('Start Kortz Completion Trace',function() ready(nil); completion_trace={enabled=true,next=0,armed=A.now()};trace_log.event('KORTZ TRACE START','Waiting for finale');return 'Read-only completion trace armed' end)
    local function stop_completion(reason) completion_trace.enabled=false;trace_log.event('KORTZ TRACE STOP',reason) end
    action('Stop Kortz Completion Trace',function()stop_completion('Manual stop');return 'Completion trace stopped' end)
    action('Inspect Completion Trace',function()return completion_trace.enabled and 'Read-only completion trace armed / active' or 'Completion trace off' end)
     
     
     
    action('Instant Finish (Experimental)',function()
        local hash,id,variant=context('finish')
        local function r(i) return A.local_read(hash,i) end
        assert(r(57250)==6,'Finale not active')
        assert(r(57250+1499)==1 and r(57250+1500)==1 and r(57250+1501)==1,'Experimental finish requires one team and one player')
        assert(r(57250+1510+1)==1,'Team zero participant count is not one')
        local f=r(57251)
        assert((f & ((1<<17)|(1<<19)))==((1<<17)|(1<<19)) and (f & (1<<16))==0,'Finale settlement not ready or already started')
        assert(r(57250+3276+1)==0 and r(57250+3068+1)==0,'Existing team result must not be overwritten')
        assert((r(57254)&(1<<11))==0,'End request already active')
        local h2,id2,v2=context('finish'); assert(hash==h2 and id==id2 and variant==v2 and r(57250)==6,'Finale context changed')
         
        local pending=((51 | (255<<8) | (255<<16))<<2)|3
        trace_log.event('KORTZ FINISH REQUEST',string.format('variant=%d phase=6 pending=%d; native settlement path; payout unverified',variant,pending))
        A.local_write(controller,hash,57250+3276+1,pending)
        assert(r(57250+3276+1)==pending,'Queued result readback failed; inspect before retrying')
        local h3,id3,v3=context('finish'); assert(hash==h3 and id==id3 and variant==v3 and r(57250)==6,'Finale context changed after queueing; inspect trace')
        A.local_write(controller,hash,57254,r(57254)|(1<<11))
        completion_trace={enabled=true,next=0,armed=A.now(),id=id}
        return 'Experimental solo result queued; game handles settlement; verify payout'
    end)
    action('Skip Cutscene',cutscene)


    local backup=A.backups(); local ticks={}; local stops={}
    ticks[#ticks+1]=function(now)
        local t=completion_trace;if not t.enabled or now<t.next then return end;t.next=now+1000
        if now-t.armed>=300000 and not t.id then stop_completion('Launch timeout');return end
        local ok,hash,id,variant=pcall(context,'finish')
        if not ok then if t.id then stop_completion('Finale context lost') end;return end
        if t.id and t.id~=id then stop_completion('Mission changed');return end;t.id=id
        local s=completion_snapshot(hash,id,variant);if s~=t.last then t.last=s;trace_log.detail('KORTZ COMPLETION TRACE',s) end
    end
    stops[#stops+1]=function()if completion_trace.enabled then stop_completion('Cleanup')end end
    function h.tick(now) for _,fn in ipairs(ticks) do fn(now) end end
    function h.shutdown()
        local errors={}; for _,fn in ipairs(stops) do local ok,e=pcall(fn); if not ok then errors[#errors+1]=tostring(e) end end
        local ok,e=pcall(backup.restore_all); if not ok then errors[#errors+1]=tostring(e) end
        assert(#errors==0,table.concat(errors,'; ')); return 'Temporary values restored; automation stopped'
    end
    planning('Restore temporary values',function() ready(nil); return h.shutdown() end)
    local function option(key,title,labels,values,default)
        h.add_field(key,title,labels,default,true)
        return function() return assert(values[h.field_values[key]],'Invalid selection: '..title) end
    end

    local kbase={481250,304500,305000,305500,306000,306500,307000,307500,308000,308500,309000,309500,310000,310500,311000,311500,312000,312500,313000,313500,314000,314500,315000,315500,316000,365000,317000}
    local mult=option('target_mult','Target multiplier',{'1x','1.25x','1.5x','2x','3x','4x'},{1,1.25,1.5,2,3,4})
    local custom=option('target_payout','Target payout',{'$250k','$500k','$750k','$1m','$1.5m','$2m'},{250000,500000,750000,1000000,1500000,2000000})
    local bag=option('bag_capacity','Bag capacity',{'100','500','1000','2500','5000','10000','50000','99999'},{100,500,1000,2500,5000,10000,50000,99999})
    local weekly=option('weekly_mult','Weekly multiplier',{'1x','2x','3x','4x'},{1.0,2.0,3.0,4.0})
    local take=option('loot_take','Additional loot',{'$0','$250k','$500k','$1m','$1.5m','$2m'},{0,250000,500000,1000000,1500000,2000000})
    local lives=option('team_lives','Team lives',{'1','2','3','5','10','25','50','100'},{1,2,3,5,10,25,50,100},3)
    local function target_index() local i=target()+1; assert(kbase[i],'Select valid target'); return i end
    planning('Apply target multiplier',function() plan(); local i=target_index(); backup.write('i',262145+38004+i,math.floor(kbase[i]*mult())); return 'Target multiplier applied' end)
    planning('Apply custom target payout',function() plan(); backup.write('i',262145+38004+target_index(),custom()); return 'Target payout applied' end)
    planning('Inspect target payout',function() ready(nil); return 'Payout: '..A.global_read(262145+38004+target_index()) end)
    planning('Restore target payout',function() ready(nil); backup.restore('i',262145+38004+target_index()); return 'Target payout restored' end)
    planning('Reset target to base payout',function() plan(); local i=target_index(); backup.write('i',262145+38004+i,kbase[i]); return 'Base payout applied' end)
     
    local bag_key=262145+38037
    local bag_hold
    local function restore_bag(reason)
        local b=bag_hold; bag_hold=nil
        if backup.has('i',bag_key) then
            backup.restore('i',bag_key)
            trace_log.event('KORTZ BAG RESTORE',tostring(reason or 'manual restore')..' | id='..tostring(b and b.id)..' | current='..tostring(A.global_read(bag_key)))
            return 'Original bag capacity restored'
        end
        return 'No bag capacity override active'
    end
    local function apply_and_hold_bag()
        A.ready(nil)
        local slot=A.getstat('MPPLY_LAST_MP_CHAR'); assert(slot==0 or slot==1,'Invalid character slot')
        local n=A.threads(controller); assert(n==0 or n==1,'Kortz controller unavailable or ambiguous')
        local id,variant,phase
        if n==1 then local hash; hash,id,variant=context('bag'); phase=A.local_read(hash,57250); assert(phase>=0 and phase<=6,'Kortz mission already ending')
        else plan() end
        local now=A.now(); local value=bag()
        local ok,e=pcall(backup.write,'i',bag_key,value)
        if not ok then local restored,re=pcall(restore_bag,'apply failed'); error(tostring(e)..(restored and '' or ('; restoration failed: '..tostring(re)))) end
        bag_hold={value=value,slot=slot,armed=now,next=0,last_ready=now,seen=phase==6,id=id,missing=0,unknown=0}
        trace_log.event('KORTZ BAG ARMED','value='..value..' id='..tostring(id)..' variant='..tostring(variant)..' phase='..tostring(phase))
        return 'Bag capacity applied; hold through finale armed'
    end
    h.live_actions['Apply Bag Capacity']=apply_and_hold_bag
    action('Restore Bag Capacity',restore_bag)
    action('Hold Bag Through Finale',apply_and_hold_bag)
    ticks[#ticks+1]=function(now)
        local b=bag_hold; if not b or now<b.next then return end; b.next=now+1000
        local ok,err=pcall(function()
            if not A.online() or A.transition() then if now-b.last_ready>60000 then restore_bag('session unavailable') end; return end
            b.last_ready=now
            if A.getstat('MPPLY_LAST_MP_CHAR')~=b.slot then restore_bag('character changed'); return end
            local n=A.threads(controller)
            if n~=0 and n~=1 then b.unknown=b.unknown+1; if b.unknown>=3 then restore_bag('controller unavailable or ambiguous') end; return end
            b.unknown=0
            local valid,hash,id,variant=false,nil,nil,nil
            if n==1 then valid,hash,id,variant=pcall(context,'bag') end
            local phase=valid and A.local_read(hash,57250) or nil
            if valid and b.id and b.id~=id then restore_bag('mission changed'); return end
            if valid and phase==6 then
                if not b.seen then trace_log.event('KORTZ BAG ACTIVE','id='..id..' variant='..variant..' phase='..phase) end
                b.id=id; b.seen=true; b.missing=0
                local current=A.global_read(bag_key)
                if current~=b.value then
                    backup.write('i',bag_key,b.value)
                    trace_log.event('KORTZ BAG REAPPLY','id='..id..' variant='..variant..' previous='..current..' value='..b.value)
                end
            elseif valid and phase and phase>=0 and phase<6 then
                b.missing=0
            elseif b.seen then
                b.missing=b.missing+1; if b.missing>=2 then restore_bag('mission inactive | threads='..n..' phase='..tostring(phase)..' context='..tostring(valid and id or hash)) end
            elseif now-b.armed>=300000 then restore_bag('launch timeout') end
        end)
        if not ok then
            local restored,e=pcall(restore_bag,'hold error: '..tostring(err))
            h.last='Bag hold stopped: '..tostring(err)..(restored and '' or ('; restore failed: '..tostring(e)))
            trace_log.event('KORTZ BAG ERROR',h.last)
        end
    end
    stops[#stops+1]=function() if bag_hold then trace_log.event('KORTZ BAG STOP','cleanup') end; bag_hold=nil end
    planning('Apply weekly multiplier',function() ready(nil); backup.write('f',262145+38199,weekly()); return 'Weekly multiplier applied' end)
    planning('Inspect weekly multiplier',function() ready(nil); return 'Multiplier: '..assert(SCRIPT.GET_GLOBAL_F)(262145+38199) end)
    planning('Restore weekly multiplier',function() ready(nil); backup.restore('f',262145+38199); return 'Weekly multiplier restored' end)
    planning('Unlock all paintings',function() plan(); A.setstat('MPX_K26_TARGETS_OWNED_BS',-1); return 'Paintings unlocked' end)
    local function k_write(fields,scope) context(scope); write_mission(fields) end
    action('Apply Team Lives',function() k_write({{64049+1109+1,lives()}}); return 'Team lives requested' end)
    action('Read Team Lives',function() return 'Team lives: '..A.local_read(context(),64049+1109+1) end)
     
     
     
    local function puzzle_snapshot(hash)
        local function r(i) return A.local_read(hash,i) end
        local p={phase=r(57250),data=r(1363),header=r(1388),phone=r(31114),object=r(29355),fp=r(26866),door=r(27914),code=r(32817),code_header=r(32819)}
        p.detail=string.format('phase=%d phone=%d object=%d fingerprint=%d vault=%d data=%d array=%d code=%d code_array=%d',p.phase,p.phone,p.object,p.fp,p.door,p.data,p.header,p.code,p.code_header)
        p.data_active=p.phase==6 and p.data==8 and p.header==8
        local interaction=p.phase==6 and (p.phone==3 or p.object==7)
        p.fp_active=interaction and p.fp==4
        p.door_active=interaction and p.door==4
        return p
    end
    local function require_puzzle(hash,key,label)
        local p=puzzle_snapshot(hash)
        if not p[key] then
            trace_log.event('KORTZ PUZZLE REJECTED',label..' | '..p.detail)
            error(label..' not active | '..p.detail,2)
        end
        return p
    end
    action('Data Crack',function() local hash=context('interaction'); require_puzzle(hash,'data_active','Data crack puzzle'); local f={}; for i=0,7 do f[#f+1]={1388+1+i*4,1} end; k_write(f,'interaction'); return 'Data crack requested' end)
    action('Fingerprint',function() local hash=context('interaction'); require_puzzle(hash,'fp_active','Fingerprint interaction'); k_write({{26866,5}},'interaction'); return 'Fingerprint requested' end)
    action('Vault Door',function() local hash=context('interaction'); require_puzzle(hash,'door_active','Vault door interaction'); k_write({{27914,5}},'interaction'); return 'Vault door requested' end)
    action('Disable Lasers',function() context('interaction'); assert(A.threads('fmmc_lasers')==1,'Laser script unavailable'); local old=A.global_read(1935711); backup.write('i',1935711,signed32((old|1)&~(1<<4))); return 'Laser shutdown requested via game command' end)
    action('Restore Laser Global',function() ready(nil); if backup.has('i',1935711) then backup.restore('i',1935711) end; if backup.has('f',1935711+3) then backup.restore('f',1935711+3) end; return 'Saved laser globals restored' end)
    local cases={"Venus d'Algernon",'Gemstone','Horse','Coquard Carcanet','Memento Non Mori'}
    local function cut_glass(first,last) local hash,id=context(); assert(A.local_read(hash,32855)==5,'Glass case array unavailable'); for i=first,last do local h2,id2=context(); assert(h2==hash and id2==id,'Finale changed'); A.float_local(controller,hash,32855+1+i*13+3,100.0) end; return 'Glass progress requested; verify interaction' end
    for i,n in ipairs(cases) do action('Cut '..n,function() return cut_glass(i-1,i-1) end) end
    action('Cut All Glass',function() return cut_glass(0,4) end)
    action('Apply Additional Loot Take',function() k_write({{60737+1376+60,take()}}); return 'Loot take requested' end)
    action('Inspect Additional Loot Take',function() return 'Loot: '..A.local_read(context(),60737+1376+60) end)

    h.locations={}; for _,v in ipairs({{'Kortz Center Entrance',-2244.1245,262.4036,173.6154,false,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    h.locations[#h.locations+1]='Teleport: Vault Door'; h.live_actions['Teleport: Vault Door']=function() context(); local ped=assert(A.binding('PLAYER','PLAYER_PED_ID',PLAYER and PLAYER.PLAYER_PED_ID,true))(); local interior=assert(A.binding('INTERIOR','GET_INTERIOR_FROM_ENTITY',INTERIOR and INTERIOR.GET_INTERIOR_FROM_ENTITY,true))(ped); local targetInterior=assert(A.binding('INTERIOR','GET_INTERIOR_AT_COORDS',INTERIOR and INTERIOR.GET_INTERIOR_AT_COORDS,true))(2634.33,5862.16,-61); assert(interior and interior~=0 and interior==targetInterior,'Enter the loaded Kortz vault interior first'); A.teleport(2634.33,5862.16,-61,false,false); return 'Vault approach teleport requested (candidate; verify position)'  end
    local prep_groups={{'High Priority',{{'Unmarked Weapons','K26_ROBBERY_PROG',128},{'Getaway Vehicle','K26_ROBBERY_PROG',256},{'Guard Routes','K26_GENERAL_BS',32},{'Glass Cutter','K26_GENERAL_BS',64},{'Power Drills','K26_GENERAL_BS',128}}},
            {'Required',{{'Scope Out','K26_ROBBERY_PROG',1},{'Alpha Mail Disguise','K26_ROBBERY_PROG',2},{'Staff Key Card','K26_ROBBERY_PROG',8},{'Hacking Device','K26_ROBBERY_PROG',32},{'Access Code','K26_ROBBERY_PROG',64}}},
            {'Optional',{{'Hazmat Suit','K26_ROBBERY_PROG',4},{'Tactical Equipment','K26_ROBBERY_PROG',16},{'Annihilator Stealth','K26_ROBBERY_PROG',512},{'Manchez','K26_ROBBERY_PROG',1024},{'EMP Charges','K26_ROBBERY_PROG',2048},{'Guard Shipments','K26_ROBBERY_PROG',4096}}},
            {'Upgrades',{{'Vault Keypad','K26_GENERAL_BS',16},{'EMP Upgrade','K26_GENERAL_BS',256},{'Street Loadout','K26_GENERAL_BS',512},{'Security Loadout','K26_GENERAL_BS',1024},{'Military Loadout','K26_GENERAL_BS',2048},{'Staff Entrance','K26_GENERAL_BS',4096},{'Sewer','K26_GENERAL_BS',32768},{'Manhole Key Location','K26_GENERAL_BS',65536},{'Red Manchez','K26_GENERAL_BS',131072},{'Blue Manchez','K26_GENERAL_BS',262144},{'Green Manchez','K26_GENERAL_BS',524288},{'Yellow Manchez','K26_GENERAL_BS',1048576},{'Advanced Avionics','K26_GENERAL_BS',8388608},{'Manhole Key','K26_GENERAL_BS',134217728},{'Weak Guards','K26_GENERAL_BS',0x80000000}}}}
    local prep_fields={}
    for gi,g in ipairs(prep_groups) do for fi,f in ipairs(g[2]) do local key='prep_'..gi..'_'..fi; h.add_field(key,f[1],{'Auto','Off','On'},1,true); prep_fields[#prep_fields+1]={key,f[2],f[3]} end end
    for _,f in ipairs({{'poi','Points of Interest','MPX_K26_POI_BS'},{'scope','Secondary Targets','MPX_K26_SCOPING_BS'}}) do h.add_field(f[1],f[2],{'Auto','Off','On'},1,true) end
    local function apply_individual_preps()
        plan(); for _,f in ipairs(prep_fields) do local selection=h.field_values[f[1]]; if selection~=1 then local key='MPX_'..f[2]; local v=A.getstat(key); A.setstat(key,signed32(selection==3 and (v|f[3]) or (v&~f[3]))); if f[2]=='K26_ROBBERY_PROG' and f[3]==1 and selection==3 then A.setstat('MPX_K26_SCOPING_BS',-1); A.setstat('MPX_K26_POI_BS',-1) end end end
        for _,f in ipairs({{'poi','MPX_K26_POI_BS'},{'scope','MPX_K26_SCOPING_BS'}}) do local n=h.field_values[f[1]]; if n~=1 then A.setstat(f[2],n==3 and -1 or 0) end end; return 'Selected preps applied'
    end
    h.live_actions['Apply individual preps']=apply_individual_preps
    h.live_actions['Apply & Complete Preps']=function()
        prepare_preps(); apply_target_and_difficulty(); apply_individual_preps()
        return reload_board('Selected settings and preps applied')
    end
    planning('Read individual preps',function() ready(nil); for _,f in ipairs(prep_fields) do h.field_values[f[1]]=(A.getstat('MPX_'..f[2])&f[3])~=0 and 3 or 2 end; for _,f in ipairs({{'poi','MPX_K26_POI_BS'},{'scope','MPX_K26_SCOPING_BS'}}) do h.field_values[f[1]]=A.getstat(f[2])==-1 and 3 or 2 end; return 'Prep selections read' end)
    planning('Clear Kortz cooldown',function() plan(); A.setstat('MPX_K26_HEIST_COOLDOWN',0); A.setstat('MPX_K26_HEIST_COOLDOWN_HARD',0); backup.write('i',262145+38102,0); backup.write('i',262145+38103,0); backup.write('ti',1182453353,0); return 'Cooldown updated' end)
    planning('Adjust weekly reset',function() plan(); local week=A.getstat('MPX_K26_WEEK_ID'); backup.write('ti',1372139704,week>=6 and 0 or week+1); return 'Weekly value updated' end)
    local function solo_b2() for _,i in ipairs({0,1,5,6,7,20,21}) do local b=4980736+1+29174+i*333; backup.write('i',b+68,0); backup.write('i',b+143,0) end end
    planning('Prepare Solo Run',function() prepare_preps(); solo_b2(); return 'Solo preparation applied' end)
    action('Enable Solo B2 Targets',function() if A.active(controller) then context() else plan() end; solo_b2(); return 'B2 access requested' end)
    action('Inspect Solo B2 Access',function() ready(nil); local count=0; for _,i in ipairs({0,1,5,6,7,20,21}) do local b=4980736+1+29174+i*333; if A.global_read(b+68)==0 and A.global_read(b+143)==0 then count=count+1 end end; return 'B2 access: '..count..'/7' end)
    action('Restore Solo B2 Access',function() ready(nil); local count=0; for _,i in ipairs({0,1,5,6,7,20,21}) do local b=4980736+1+29174+i*333; for _,j in ipairs({b+68,b+143}) do if backup.has('i',j) then backup.restore('i',j); count=count+1 end end end; return 'Restored '..count..' B2 values' end)
    local function press(key) local f=assert(A.binding('PAD','SET_CONTROL_VALUE_NEXT_FRAME',PAD and PAD.SET_CONTROL_VALUE_NEXT_FRAME,true),'Control API unavailable'); assert(f(0,key,1.0)~=false,'Control rejected') end
    action('Enter Access Code',function()
        local hash,id=context('interaction'); assert(A.local_read(hash,32817)==3 and A.local_read(hash,32819)==3,'Access code interaction not active')
        local expected={}; for i=0,2 do local v=A.local_read(hash,32821+i*2); assert(v>=1 and v<=98,'Access code not initialised'); expected[i+1]=v end
        for i=0,2 do local h2,id2=context('interaction'); assert(h2==hash and id2==id and A.local_read(hash,32817)==3,'Access code context changed'); A.float_local(controller,hash,32820+i*2,expected[i+1]) end
        return 'Access code populated; confirm in game'
    end)
    action('Take Primary Target',function() k_write({{29366,15}}); k_write({{29366,17}}); press(237); return 'Primary target requested' end)
    action('Take Secondary Target',function() k_write({{29366,3}}); press(219); return 'Secondary target requested' end)
    for _,s in ipairs({{'Easy',205229},{'Hard',205230}}) do action('Laser Mode: '..s[1],function()
        context('interaction'); assert(A.threads('fmmc_lasers')==1,'Laser interaction unavailable'); local speed=assert(SCRIPT.GET_GLOBAL_F)(4718592+s[2]); assert(type(speed)=='number' and speed>0 and speed<10000,'Laser speed unavailable'); backup.write('f',1935711+3,speed); return 'Laser speed requested; verify in game'
    end) end
    h.live_actions['No Laser Damage']=function() error('Disabled: previous local 1062 is a laser object array, not a damage flag') end
    action('Inspect Glass Cases',function() local hash=context(); local vals={}; for i=0,4 do local v=SCRIPT.GET_LOCAL_F(hash,32855+1+i*13+3); vals[#vals+1]=type(v)=='number' and string.format('%.1f',v) or '--' end; return 'Glass cases: '..table.concat(vals,' / ') end)
    local auto={enabled=false,next=0,seen=false,attempted={},count=0}
    local function auto_stop(reason)
        auto.enabled=false; auto.next=0; auto.seen=false; auto.id=nil; auto.attempted={}
        h.last='Auto hack stopped: '..reason; trace_log.event('KORTZ AUTO HACK STOP',reason)
    end
    h.live_actions['Start Auto Hack']=function() A.ready(nil); auto={enabled=true,next=0,seen=false,attempted={},count=0,armed=A.now()}; return 'Auto hack armed' end
    h.live_actions['Stop Auto Hack']=function() auto_stop('disabled'); return h.last end
    h.tool_toggles={{key='kortz_auto_hack',title='Auto Hack',category=4,get=function() return auto.enabled end,set=function(v) return h.live_actions[v and 'Start Auto Hack' or 'Stop Auto Hack']() end}}
    action('Inspect Auto Hack',function() local hash,id,variant=context('interaction'); local p=puzzle_snapshot(hash); local message=(auto.enabled and 'Armed' or 'Off')..' | requests: '..auto.count..' | variant='..variant..' '..p.detail; trace_log.event('KORTZ PUZZLE SNAPSHOT',message); return message end)
    local function auto_status(now,message)
        auto.status=message
        if message~=auto.logged and (not auto.log_at or now>=auto.log_at) then
            auto.logged=message; auto.log_at=now+5000; trace_log.event('KORTZ AUTO HACK STATE',message)
        end
    end
    ticks[#ticks+1]=function(now)
        if not auto.enabled or now<auto.next then return end; auto.next=now+150
        local ok,hash,id,variant=pcall(context,'interaction')
        if not ok then
            auto_status(now,'Waiting: '..tostring(hash))
            if auto.seen and A.threads(controller)==0 then auto_stop('mission ended') elseif not auto.seen and auto.armed and now-auto.armed>=300000 then auto_stop('mission identification timeout') end
            return
        end
        if auto.id and auto.id~=id then auto_stop('mission changed'); return end; auto.seen=true; auto.id=id
        local p=puzzle_snapshot(hash)
        auto_status(now,'variant='..variant..' '..p.detail)
        if p.phase==9 then auto_stop('settlement started'); return end
        local candidates={}
        if p.data_active then candidates[#candidates+1]={'Data Crack','data'} else auto.attempted.data=nil end
        if p.fp_active then candidates[#candidates+1]={'Fingerprint','fp'} else auto.attempted.fp=nil end
        if p.door_active then candidates[#candidates+1]={'Vault Door','door'} else auto.attempted.door=nil end
         
        if #candidates~=1 then return end
        local name,key=candidates[1][1],candidates[1][2]
        if auto.attempted[key] then return end
        local h2,id2,v2=context('interaction'); if h2~=hash or id2~=id or v2~=variant or A.local_read(hash,57250)~=6 then return end
        local success,result=pcall(h.live_actions[name])
        if not success then auto_stop(tostring(result)); return end
        auto.attempted[key]=true; auto.count=auto.count+1; h.last='Auto hack requested: '..name
        trace_log.event('KORTZ AUTO HACK REQUEST','variant='..variant..' id='..id..' puzzle='..name..' count='..auto.count..' | '..p.detail)
    end
    stops[#stops+1]=function() if auto.enabled then auto_stop('restore or unload') end end

     
     
    for _,label in ipairs({
        'Apply target and difficulty','Apply individual preps','Prepare Solo Run',
        'Apply target multiplier','Apply custom target payout','Restore target payout',
        'Reset target to base payout',
        'Apply weekly multiplier','Restore weekly multiplier','Unlock all paintings',
        'Clear Kortz cooldown','Adjust weekly reset','Restore temporary values'
    }) do
        local apply=assert(h.live_actions[label],label)
        h.live_actions[label]=function(...) return reload_board(apply(...)) end
    end
    planning('Reload Kortz board',function() plan(); return reload_board('Manual board reload') end)

     
    h.live_actions['Apply bag capacity']=h.live_actions['Apply Bag Capacity']
    h.live_actions['Restore bag capacity']=h.live_actions['Restore Bag Capacity']
    h.live_actions['Inspect bag capacity']=function() ready(nil); return 'Bag: '..A.global_read(bag_key) end
     
    local preferred={'Instant Finish (Experimental)','Enable Solo B2 Targets','Enter Access Code','Data Crack','Fingerprint','Vault Door','Disable Lasers','Restore Bag Capacity','Hold Bag Through Finale','Cut All Glass','Take Primary Target','Take Secondary Target','Apply Team Lives','Skip Cutscene','Apply Additional Loot Take','Restore Solo B2 Access','Restore Laser Global'}
    local rank={}; for i,n in ipairs(preferred) do rank[n]=i end
    local old_order={}; for i,n in ipairs(h.actions) do old_order[n]=i end
    table.sort(h.actions,function(a,b) return (rank[a] or (#preferred+old_order[a])) < (rank[b] or (#preferred+old_order[b])) end)
     
    h.experimental_actions={['Apply Additional Loot Take']=true,['Take Primary Target']=true,['Take Secondary Target']=true,['Cut All Glass']=true}
    for _,n in ipairs(cases) do h.experimental_actions['Cut '..n]=true end
    local hide={['Hold Bag Through Finale']=true,['Inspect Auto Hack']=true,['Inspect Glass Cases']=true,['Inspect Additional Loot Take']=true,['Inspect Solo B2 Access']=true,['Inspect completion state']=true,['Start Kortz Completion Trace']=true,['Stop Kortz Completion Trace']=true,['Inspect Completion Trace']=true}
    for i=#h.actions,1,-1 do if hide[h.actions[i]] then table.remove(h.actions,i) end end
    local hide_plan={['Inspect target payout']=true,['Inspect weekly multiplier']=true,['Inspect planning progress']=true}
    for i=#h.planning_actions,1,-1 do if hide_plan[h.planning_actions[i]] then table.remove(h.planning_actions,i) end end
    return h
end
