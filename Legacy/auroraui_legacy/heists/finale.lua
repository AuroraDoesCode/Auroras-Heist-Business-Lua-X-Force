-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
-- Legacy heist parity extension. Keep edition data separate from UI/control logic.
-- Root classification: launcher/planning scripts and v3 functions 66-68; no Enhanced globals.
H={root=4718592+132931,cut={
    Cayo={board='heist_island_planning',roster=1979291+831+51,base=1979291+831+56,field=2686119+6791},
    Casino={board='gb_casino_heist_planning',roster=1972483+1497+736+87,base=1972483+1497+736+92,field=2686119+6791},
    Doomsday={board='gb_gang_ops_planning',roster=1968511+812+45,base=1968511+812+50,field=2686119+6791},
    Apartment={board='fmmc_launcher',roster=1935929+12,base=1937897+3008,field=2686119+6552},
},originals={}}
P.heist=H
function gi(i) return assert(math.tointeger(read(SCRIPT.GET_GLOBAL_I,i)),'Global unavailable: '..i) end
function gw(i,v) assert(SCRIPT.SET_GLOBAL_I(i,v)~=false,'Global write rejected: '..i); assert(gi(i)==v,'Global readback mismatch: '..i) end
function root_id() return signed(gi(H.root)) end
function match_array(root,offset,indices)
    for _,i in ipairs(indices) do local v=gi(262145+offset+1+i); if v~=0 and signed(v)==root then return i end end
end
function indices(n) local a={}; for i=0,n-1 do a[#a+1]=i end; return a end
function family(tag,root)
    if root==0 or root==-1 then return false end
    if tag=='Cayo' then return match_array(root,29498,indices(11))~=nil
    elseif tag=='Casino' then return match_array(root,6059,indices(21))~=nil
    elseif tag=='Doomsday' then return match_array(root,4708,{3,8,14,15})~=nil
    elseif tag=='Apartment' then for _,i in ipairs({9184,9189,9196,9202,9208,9209,9216}) do if signed(gi(262145+i))==root then return true end end
    elseif tag=='Kortz' then return root==-1938166757 or root==2029245399 or match_array(root,37389,{8,9})~=nil
    elseif tag=='Auto Shop' then return match_array(root,30436,indices(8))~=nil
    elseif tag=='Dr. Dre' then return match_array(root,31141,{5})~=nil end
    return false
end
function session_slot()
    assert(yes(read(NETWORK.IS_SESSION_STARTED)),'Online session required')
    for _,h in ipairs({0x68049AEFF83D8F0A,0xD9D2CFFF49FAB35F}) do local v=read(native,h,'call_bool'); assert(v==false or v==0,'Session transitioning') end
    local c=read(STATS.STAT_GET_INT,g_util.joaat('MPPLY_LAST_MP_CHAR')); assert(c==0 or c==1,'Character slot unavailable'); return c
end
function activity() return yes(read(native,0x05095437424397FA,'call_bool')) end
function controller()
    local found
    for _,n in ipairs(controllers) do local t=threads(n); assert(t==0 or t==1,'Unexpected controller thread count: '..n); if t==1 then assert(not found,'Multiple controllers active'); found=n end end
    return found
end
function finale(tag,expected,host)
    session_slot(); assert(activity(),'Start the relevant finale first'); local n=assert(controller(),'No active mission controller'); assert(not expected or n==expected,'Unexpected controller: '..n)
    local r=root_id(); assert(family(tag,r),'Active mission does not match '..tag)
    if host then
        -- Legacy controller caches populated by the game itself:
        -- original func_18562; 2020 func_23117 / func_3628;
        -- v3 func_23645 / func_3864. Do not use a name/-1 native query.
        local layouts={fm_mission_controller={player=3279,host=3288},
            fm_mission_controller_2020={player=20666,host=20675},
            fm_mission_controller_v3={player=20722,host=20731}}
        local layout=assert(layouts[n],'Unknown host layout')
        local pid=read(PLAYER.PLAYER_ID)
        assert(math.tointeger(pid) and pid>=0 and pid<32,'Local player unavailable')
        assert(threads(n)==1,'Controller no longer unique')
        local hash=g_util.joaat(n)
        local owner=read(SCRIPT.GET_LOCAL_I,hash,layout.player)
        local flag=read(SCRIPT.GET_LOCAL_I,hash,layout.host)
        local diag=n..' | mission player='..tostring(owner)..'; local player='..tostring(pid)..'; host flag='..tostring(flag)
        log('Finale host check: '..diag)
        assert(owner==pid and yes(flag),'Local player is not the verified script host: '..diag)
    end
    return n,r
end
-- Enhanced-style Fleeca detection: Legacy launcher mission key or player heist key.
function P.apartment_cut_context()
    local mission,key=0,0
    if threads('fmmc_launcher')==1 then
        mission=math.tointeger(read(SCRIPT.GET_LOCAL_I,g_util.joaat('fmmc_launcher'),20194+34)) or 0
    end
    local p=math.tointeger(read(PLAYER.PLAYER_ID))
    if p and p>=0 and p<32 then
        key=math.tointeger(read(SCRIPT.GET_GLOBAL_I,2686119+p*77+24+2)) or 0
    end
    return mission==1328892776 or key==1328892776
end
-- Scoped tunable overrides: keep the value through the matching activity, restore after unload.
function tget(h,f) local v=read(f and g_tunables.get_float or g_tunables.get_int,h); assert(type(v)=='number' and v==v,'Tunable unavailable: '..h); if not f then assert(math.tointeger(v),'Invalid integer tunable') end; return v end
function same(a,b,f) return f and math.abs(a-b)<0.0001 or a==b end
function twrite(h,v,f) assert((f and g_tunables.set_float or g_tunables.set_int)(h,v)~=false,'Tunable write rejected'); assert(same(tget(h,f),v,f),'Tunable readback mismatch') end
function restore_override(h)
    local o=H.originals[h]; if not o then return end
    local v=tget(h,o.float); if same(v,o.value,o.float) then twrite(h,o.original,o.float) elseif not same(v,o.original,o.float) then log('Tunable '..h..' externally changed; leaving it unchanged') end
    H.originals[h]=nil
end
function override(tag,h,v,f,c,keep)
    local o=H.originals[h]; local old=tget(h,f)
    if o then assert(o.float==f and o.tag==tag,'Conflicting override'); assert(same(old,o.value,f) or same(old,o.original,f),'Tunable changed externally; restore first')
    else o={original=old,float=f,tag=tag,slot=c,armed=now(),next=0,seen=false}; H.originals[h]=o end
    local ok,e=pcall(twrite,h,v,f); if not ok then pcall(twrite,h,old,f); if same(tget(h,f),o.original,f) then H.originals[h]=nil end; error(e) end
    o.value=v; o.keep=keep; o.armed=now(); o.next=0
end
function override_tick(t)
    if not next(H.originals) then return end
    local c=session_slot(); local n=controller(); local active=n and activity(); local r=active and root_id() or nil
    for hash,o in pairs(H.originals) do if t>=o.next then o.next=t+1000; local ok,e=pcall(function()
        if c~=o.slot then restore_override(hash); return end
        if o.keep then
            if active and family(o.tag,r) then o.seen=true; o.missing=nil; if not same(tget(hash,o.float),o.value,o.float) then twrite(hash,o.value,o.float) end
            elseif o.seen then if not n and not activity() then o.missing=o.missing or t; if t-o.missing>=5000 then restore_override(hash) end end
            elseif not active and t-o.armed>900000 then restore_override(hash) end
        end
    end); if not ok then log('Heist tunable '..hash..': '..tostring(e)); o.next=t+5000 end end end
end
function tuning_row(tag,label,hash,vals,owner,float,board,hold)
    local k='tunable:'..tostring(hash); local n=P.draft[k] or 1
    return child(label,function()
        return {info('Current',read(float and g_tunables.get_float or g_tunables.get_int,hash)),feature.named('Selection',P.draft[k] or n,1,#vals,function(v) P.draft[k]=v end,function(v) return tostring(vals[v]) end),
            safe_action('Apply '..label,function() local c=ready(owner); override(tag,hash,assert(vals[P.draft[k] or n]),float==true,c,hold==true); notice(label..' readback verified'); if board then maybe_reload(board,owner,c) end end),
            safe_action('Restore '..label,function() restore_override(hash); notice(label..' restored') end),info('Retention',hold and 'Through matching finale; restores after unload' or 'Until manually restored or script unload')}
    end)
end
function bitrow(label,k,mask,owner)
    local v=peek(k); local on=type(v)=='number' and (v&mask)~=0
    return toggle_row(label,on,function(w) local c=ready(owner); local a=get(k,c); apply(label,owner,{{k,signed(w and (a|mask) or (a&~mask))}}) end)
end
function reset_fields(keys) local a={}; for _,k in ipairs(keys) do a[#a+1]={k,0} end; return a end
function append(a,b) for _,v in ipairs(b) do a[#a+1]=v end; return a end
cayo_owner=function(c) return get('IH_SUB_OWNED',c)==signed(g_util.joaat('kosatka')) end
kortz_owner=function(c) for _,n in ipairs({'AJ','MD','TH'}) do if get('MANSION_'..n..'_PLANNING_ROOM',c)>0 then return true end end; return false end
-- Enhanced-style solo toggle and lifecycle; Legacy 1.73 launcher layout.
function solo_online() return yes(read(NETWORK.IS_SESSION_STARTED)) end
function solo_transition()
    return threads('maintransition')~=0 or yes(read(native,0x68049AEFF83D8F0A,'call_bool')) or yes(read(native,0xD9D2CFFF49FAB35F,'call_bool'))
end
function solo_phase(h,p)
    if h.phase~=p then h.phase=p; log(h.tag..' Solo: '..p) end
end
function solo_restore(reason)
    local h=H.solo; if not h then return end
    h.enabled=false; h.reason=reason
    if not solo_online() then H.solo=nil; log(h.tag..' Solo: session ended'); return end
    if not next(h.saved) and not h.local_min then H.solo=nil; log(h.tag..' Solo: '..reason); return end
    if solo_transition() then solo_phase(h,'Restore pending: '..reason); return end
    for i,v in pairs(h.saved) do
        local ok,e=pcall(function() if v.written and gi(i)==v.forced and v.original~=v.forced then gw(i,v.original) end end)
        if ok then h.saved[i]=nil else log('Solo restore '..i..': '..tostring(e)) end
    end
    if h.local_min then
        local ok,e=pcall(function()
            if h.local_written and threads('fmmc_launcher')==1 and local_int('fmmc_launcher',20194+34)==h.variation and local_int('fmmc_launcher',20194+15)==1 and h.local_min~=1 then
                assert(SCRIPT.SET_LOCAL_I(g_util.joaat('fmmc_launcher'),20194+15,h.local_min)~=false)
                assert(local_int('fmmc_launcher',20194+15)==h.local_min,'Solo local restore mismatch')
            end
        end)
        if ok then h.local_min=nil; h.local_written=nil else log('Solo local restore: '..tostring(e)) end
    end
    if next(h.saved) or h.local_min then solo_phase(h,'Restore pending: '..reason)
    else H.solo=nil; log(h.tag..' Solo: '..reason) end
end
function solo_update(h,t)
    if not solo_online() then solo_restore('session ended'); return end
    if t-h.armed>=300000 then solo_restore('five-minute timeout'); return end
    if solo_transition() then solo_phase(h,'Waiting for session transition'); return end
    if session_slot()~=h.slot then solo_restore('character changed'); return end
    local count=threads('fmmc_launcher'); assert(count==0 or count==1,'Unexpected launcher thread count')
    local v=count==1 and local_int('fmmc_launcher',20194+34) or nil
    if not v or v<=0 then
        if controller() then h.local_min=nil; h.local_written=nil; solo_restore('mission controller started'); return end
        if h.variation then
            h.local_min=nil; h.local_written=nil; h.missing=h.missing or t
            solo_phase(h,'Launcher closed; waiting for mission')
            if t-h.missing>=10000 then solo_restore('launcher closed without mission') end
        end
        return
    end
    if h.missing then solo_restore('launcher restarted; re-enable'); return end
    local r=root_id(); if r==0 or r==-1 then return end
    if not family(h.tag,r) then if h.variation then solo_restore('mission changed') end; return end
    assert(v<1500,'Mission header index outside expected range')
    if h.variation and h.variation~=v then solo_restore('variation changed'); return end
    local header=794989+4+1+v*95+75
    local fields={{4718592+3769,1},{4718592+3772,1},{4718592+3773,1},{4718592+3775+1,1},{4718592+190163+1,0},{header,1}}
    if not h.variation then
        local m=local_int('fmmc_launcher',20194+15); assert(m>=1 and m<=32 and gi(header)>=1 and gi(header)<=32,'Unexpected minimum players')
        for _,f in ipairs(fields) do local x=gi(f[1]); assert(x>=0 and x<=32,'Unexpected lobby participant field'); h.saved[f[1]]={original=x,forced=f[2]} end
        h.variation=v; h.local_min=m
    end
    for _,f in ipairs(fields) do
        local x=gi(f[1]); assert(x>=0 and x<=32,'Unexpected lobby participant field')
        if x~=f[2] then h.saved[f[1]].written=true; gw(f[1],f[2]) end
    end
    if local_int('fmmc_launcher',20194+15)~=1 then h.local_written=true; assert(SCRIPT.SET_LOCAL_I(g_util.joaat('fmmc_launcher'),20194+15,1)~=false); assert(local_int('fmmc_launcher',20194+15)==1,'Lobby minimum readback mismatch') end
    solo_phase(h,'Holding solo lobby settings; variation '..v)
end
-- Casino has a separate corona/board stage. Resolve its mission header using
-- the Rockstar header's own root hash, not only the possibly late global root.
-- Legacy launcher func_8654, func_8709, func_8711, func_8742, func_10415.
function P.casino_solo_update(h,t)
    local launcher='fmmc_launcher'
    local base=20194
    if not solo_online() then solo_restore('session ended'); return end
    if t-h.armed>=300000 then solo_restore('five-minute timeout'); return end
    local count=threads(launcher)
    if count~=1 then
        if count~=0 then solo_phase(h,'Waiting for unique Casino launcher'); return end
        if controller() then h.local_min=nil; h.local_written=nil; solo_restore('mission controller started'); return end
        if h.variation then
            h.local_min=nil; h.local_written=nil; h.missing=h.missing or t
            solo_phase(h,'Launcher closed; waiting for mission')
            if t-h.missing>=10000 then solo_restore('launcher closed without mission') end
        end
        return
    end
    -- Avoid unrelated lobbies; the planning owner is also checked by the game.
    local pid=math.tointeger(read(PLAYER.PLAYER_ID))
    if not pid or pid<0 or pid>=32 or gi(1972483+4356)~=pid then
        solo_phase(h,'Waiting for your Casino lobby'); return
    end
    local slot=read(STATS.STAT_GET_INT,g_util.joaat('MPPLY_LAST_MP_CHAR'))
    if slot~=h.slot then solo_restore('character changed'); return end
    local v=local_int(launcher,base+34)
    if v<0 or v>=1518 then solo_phase(h,'Waiting for valid Casino header index: '..v); return end
    local header=794989+4+1+v*95+75
    local header_root=signed(gi(794989+144215+1+v*14+1))
    local local_root=signed(local_int(launcher,base+18))
    local global_root=root_id()
    local function casino_start(r)
        if r==0 or r==-1 then return false end
        for _,i in ipairs({0,6,13}) do
            if signed(gi(262145+6059+1+i))==r then return true end
        end
        return false
    end
    -- Header root is independently stored in the companion Rockstar header
    -- array. Reject mismatched known roots; wait while the header is loading.
    if not casino_start(header_root) then
        solo_phase(h,'Waiting for Casino finale header; variation '..v..'; root '..header_root)
        return
    end
    if (local_root~=0 and local_root~=-1 and local_root~=header_root) or
       (global_root~=0 and global_root~=-1 and global_root~=header_root) then
        solo_phase(h,'Waiting for matching Casino roots; local '..local_root..'; global '..global_root..'; header '..header_root)
        return
    end
    if h.missing or (h.variation and (h.variation~=v or h.casino_root~=header_root)) then solo_restore('Casino launcher changed; re-enable'); return end
    local min=local_int(launcher,base+15)
    local header_min=gi(header)
    if min<1 or min>32 or header_min<1 or header_min>32 then
        solo_phase(h,'Waiting for Casino lobby minimum; local '..min..'; header '..header_min); return
    end
    -- Same fields as Enhanced/Legacy reference, scoped to the verified Casino
    -- finale. Retain the real maximum player count and other lobby fields.
    local fields={{4718592+3769,1},{4718592+3772,1},{4718592+3773,1},{4718592+3776,1},{4718592+190164,0},{header,1}}
    if not h.variation then
        for _,f in ipairs(fields) do local x=gi(f[1]); if x<0 or x>32 then solo_phase(h,'Waiting for initialized Casino participant fields'); return end end
        for _,f in ipairs(fields) do h.saved[f[1]]={original=gi(f[1]),forced=f[2]} end
        h.variation=v; h.casino_root=header_root; h.local_min=min
        log('Casino Solo: root '..header_root..'; variation '..v..'; local minimum '..min..'; header minimum '..header_min..'; global minimum '..gi(4718592+3769))
    end
    local changed=false
    for _,f in ipairs(fields) do
        local x=gi(f[1]); assert(x>=0 and x<=32,'Unexpected Casino lobby field: '..f[1])
        if x~=f[2] then h.saved[f[1]].written=true; gw(f[1],f[2]); changed=true end
    end
    if min~=1 then
        h.local_written=true
        assert(SCRIPT.SET_LOCAL_I(g_util.joaat(launcher),base+15,1)~=false,'Casino local write rejected')
        assert(local_int(launcher,base+15)==1,'Casino local minimum readback mismatch')
        changed=true
    end
    if changed and (not h.casino_log or t-h.casino_log>=1000) then
        h.casino_log=t
        log('Casino Solo readback: local min='..local_int(launcher,base+15)..'; header min='..gi(header)..'; global min='..gi(4718592+3769)..'; max='..gi(4718592+3768)..'; teams='..gi(4718592+3773))
    end
    solo_phase(h,'Holding Casino solo lobby; variation '..v)
end
function solo_tick(t)
    local h=H.solo; if not h or t<h.next then return end; h.next=t+(h.tag=='Casino' and 50 or 500)
    if not h.enabled then solo_restore(h.reason or 'disabled'); return end
    local ok,e=pcall(h.tag=='Casino' and P.casino_solo_update or solo_update,h,t)
    if not ok then log(h.tag..' Solo error: '..tostring(e)); solo_restore('API or readback failure') end
end
function solo_rows(tag,owner)
    local h=H.solo; local on=h and h.tag==tag and h.enabled or false
    local function status()
        local current=H.solo
        return current and (current.tag==tag and current.phase or ('Unavailable: '..current.tag..' solo active or restoring')) or 'Off'
    end
    return {feature.named(tag..' Solo Mode',on and 1 or 0,0,1,function(v)
        if v==1 then
            if H.solo and H.solo.tag==tag and H.solo.enabled then return end
            assert(not H.solo,'Previous solo mode active or restoring')
            local c=session_slot(); assert(not controller(),'A mission is already running')
            if type(owner)=='function' then assert(owner(c),'Required property not owned') elseif owner then assert(get(owner,c)>0,'Required property not owned') end
            H.solo={tag=tag,slot=c,armed=now(),next=0,saved={},enabled=true}
            solo_phase(H.solo,threads('fmmc_launcher')==1 and 'Armed in existing lobby' or 'Armed; launch finale normally')
        elseif H.solo and H.solo.tag==tag then solo_restore('disabled manually') end
        notice(status())
    end,function(v) return v==1 and 'On' or 'Off' end),info('Solo status',status()),safe_action('Inspect '..tag..' Solo Status',function() log(tag..' Solo: '..status()); notice(status()) end),safe_action('Stop '..tag..' Solo and Restore',function() if H.solo and H.solo.tag==tag then solo_restore('manual restore') end; notice(status()) end),info('Scope','Matching finale only; server launch acceptance unverified')}
end
-- Legacy reference-controller offsets: Ultimate Menu Legacy 1.73 and SSV2.
-- Legacy controller declarations and completion phases confirmed in supplied 1.73 C files.
-- Reference objective/score constants and actual mission results still require in-game validation.
function local_write(tag,expected,fields,host)
    local n,r=finale(tag,expected,host); local h=g_util.joaat(n); local a={}
    for _,f in ipairs(fields) do local old=local_int(n,f[1]); local v=type(f[2])=='function' and f[2](old) or f[2]; assert(math.tointeger(v),'Invalid local value'); a[#a+1]={f[1],v} end
    for _,f in ipairs(a) do local nn,rr=finale(tag,expected,host); assert(nn==n and rr==r,'Mission changed'); assert(SCRIPT.SET_LOCAL_I(h,f[1],f[2])~=false,'Local write rejected: '..f[1]); assert(local_int(n,f[1])==f[2],'Local readback mismatch: '..f[1]) end
    log(tag..' local writes verified; mission outcome unverified')
end
-- Verify active state before running the reference recipe; stage fields before terminal state.
function finish_mapped(tag,expected,base,active_phase,fields,terminal)
    local n=finale(tag,expected,true)
    assert(local_int(n,base)==active_phase,'Wait until the finale is fully active (phase '..active_phase..')')
    local staged={}
    for _,f in ipairs(fields) do staged[#staged+1]=f end
    if terminal then staged[#staged+1]={base,terminal} end
    local_write(tag,expected,staged,true)
    notice(tag..' completion requested; verify mission result and payout')
end
function local_float(tag,expected,i,v)
    local n=finale(tag,expected); local h=g_util.joaat(n); assert(type(read(SCRIPT.GET_LOCAL_F,h,i))=='number','Float local unavailable'); assert(SCRIPT.SET_LOCAL_F(h,i,v)~=false,'Float local write rejected'); local actual=read(SCRIPT.GET_LOCAL_F,h,i); assert(type(actual)=='number' and math.abs(actual-v)<0.01,'Float local mismatch')
end
function lf(tag,expected,label,fields,host) return safe_action(label,function() local_write(tag,expected,fields,host); notice(label..' requested') end) end
function live_num(tag,expected,label,index,values,host)
    local key=tag..':'..label
    return child(label,function() local n=controller(); return {info('Current',n==expected and read(SCRIPT.GET_LOCAL_I,g_util.joaat(n),index) or nil),feature.named('Selection',P.draft[key] or 1,1,#values,function(v) P.draft[key]=v end,function(v) return tostring(values[v]) end),safe_action('Apply '..label,function() local_write(tag,expected,{{index,assert(values[P.draft[key] or 1])}},host) end)} end)
end
function cutscene_row(tag)
    return safe_action('Skip active cutscene',function() finale(tag); assert(yes(read(CUTSCENE.IS_CUTSCENE_PLAYING)),'No cutscene active'); CUTSCENE.STOP_CUTSCENE_IMMEDIATELY(); notice('Cutscene skip requested') end)
end
function finale_rows(tag)
    local a={info('Scope','Matching root and active controller required'),info('Controller',controller()),info('Mission root',read(SCRIPT.GET_GLOBAL_I,H.root)),cutscene_row(tag)}
    local old='fm_mission_controller'; local c20='fm_mission_controller_2020'; local v3='fm_mission_controller_v3'
    local life={1,2,3,5,10,25,50,100}
    if tag=='Cayo' then
        append(a,{info('Controller offsets','Legacy source mapped; outcome requires game test'),safe_action('Instant finish (reference)',function() finish_mapped(tag,c20,56070,6,{{56070+1776+1,50}},9) end),live_num(tag,c20,'Team lives',62851+1109+1,life,true),live_num(tag,c20,'Loot take',59552+1376+60,{0,250000,500000,1000000,1500000,2000000},true),lf(tag,c20,'Take secondary target',{{28971+11,3}},false),lf(tag,c20,'Dual keycard bypass (reference)',{{68939+236,7},{20813,1}},true),safe_action('Complete plasma cutting (reference)',function() local_float(tag,c20,32349+3,100.0) end)})
    elseif tag=='Casino' then
        append(a,{info('Controller offsets','Legacy source mapped; outcome requires game test'),safe_action('Instant finish (reference)',function() finish_mapped(tag,old,19808,9,{{19808+1062,5},{19808+1740+1,80},{19808+2686,10000000},{28722+1,99999},{31981+1+68,99999}},12) end),live_num(tag,old,'Team lives',26234+1325+1,life,true),lf(tag,old,'Fingerprint hack (reference)',{{54118,5}},false),lf(tag,old,'Keypad hack (reference)',{{55188,5}},false),safe_action('Trolley grab (reference)',function() local n=finale(tag,old); local s=local_int(n,10311); if s==3 then local_write(tag,old,{{10311,4}},false) elseif s==4 then local_float(tag,old,10311+14,2.0) else error('No active trolley grab') end end)})
    elseif tag=='Doomsday' then
        append(a,{info('Controller offsets','Legacy source mapped; outcome requires game test'),safe_action('Instant finish current act (reference)',function() local _,r=finale(tag,old,true); local act=match_array(r,4708,{3,8,14,15}); assert(act,'Unrecognised act'); local f={{28722+1,99999},{31981+1+68,99999}}; if act==14 or act==15 then append(f,{{19808+1740+1,150},{19808+1062,5}}) else append(f,{{31981+97,80}}) end; finish_mapped(tag,old,19808,9,f,12) end),live_num(tag,old,'Team lives',26234+1325+1,life,true),safe_action('Act III password (reference)',function() local _,r=finale(tag,old); assert(match_array(r,4708,{14,15}),'Act III required'); local_write(tag,old,{{1312+135,3}},false) end)})
    elseif tag=='Apartment' then
        append(a,{info('Controller offsets','Legacy source mapped; outcome requires game test'),safe_action('Instant finish (reference)',function() finish_mapped(tag,old,19808,9,{{19808+1062,5},{19808+1232+1,999999},{19808+1,function(v) return v|(1<<9)|(1<<16) end}}) end),live_num(tag,old,'Team lives',26234+1325+1,life,true)})
    elseif tag=='Kortz' then
        append(a,{info('Controller offsets','Legacy v3 source; actual mission result unverified'),safe_action('Instant finish (experimental)',function() local n=finale(tag,v3,true); assert(local_int(n,56716)==6,'Wait for active finale phase 6'); local_write(tag,v3,{{56716,9}},true) end),live_num(tag,v3,'Team lives',63515+1109+1,life,true),live_num(tag,v3,'Additional loot take',60203+1376+60,{0,250000,500000,1000000,1500000,2000000},true),safe_action('Complete active fingerprint',function() local n=finale(tag,v3); assert(local_int(n,26464)==4,'Fingerprint not active'); local_write(tag,v3,{{26464,5}},false) end),safe_action('Complete active vault hack',function() local n=finale(tag,v3); assert(local_int(n,27512)==4,'Vault hack not active'); local_write(tag,v3,{{27512,5}},false) end),safe_action('Complete active data crack',function() local n=finale(tag,v3); assert(local_int(n,1386)==8,'Unexpected data crack array'); local f={}; for i=0,7 do f[#f+1]={1386+1+i*4,1} end; local_write(tag,v3,f,false) end),safe_action('Cut all glass cases',function() local n=finale(tag,v3); assert(local_int(n,32453)==5,'Unexpected glass case array'); for i=0,4 do local_float(tag,v3,32453+1+i*13+3,100.0) end end),lf(tag,v3,'Take primary target (experimental)',{{28953+11,15}},false),lf(tag,v3,'Take secondary target (experimental)',{{28953+11,3}},false)})
    elseif tag=='Auto Shop' or tag=='Dr. Dre' then
        a[#a+1]=info('Finale completion','2020 reference recipe; v3 mapping experimental')
        a[#a+1]=safe_action('Instant finish (reference / experimental)',function()
            local running=finale(tag,nil,true)
            local base=running==c20 and 56070 or running==v3 and 56716
            assert(base,'Unsupported controller')
            local mask=tag=='Auto Shop' and 51338977 or 51338752
            local score=tag=='Auto Shop' and 101 or 50
            finish_mapped(tag,running,base,6,{{base+1776+1,score},{base+1,mask}})
        end)
    end
    return a
end
-- All new helpers are attached through P, preserving existing business and player/vehicle code.
base_cayo,base_diamond,base_doomsday,base_apartment,base_kortz,base_dre,base_shop=P.cayo,P.diamond,P.doomsday,P.apartment,P.kortz,P.dre,P.shop
function P.cayo()
    local a=base_cayo(); return append(a,{child('Finale tools',function() return finale_rows('Cayo') end),child('Additional Cayo planning',function()
        local o=cayo_owner; return {bitrow('Hard mode','H4_PROGRESS',1<<12,o),P.batch('Reset Cayo planning',o,reset_fields({'H4CNF_TARGET','H4CNF_WEAPONS','H4CNF_TROJAN','H4LOOT_CASH_I','H4LOOT_CASH_I_SCOPED','H4LOOT_CASH_C','H4LOOT_CASH_C_SCOPED','H4LOOT_COKE_I','H4LOOT_COKE_I_SCOPED','H4LOOT_COKE_C','H4LOOT_COKE_C_SCOPED','H4LOOT_GOLD_I','H4LOOT_GOLD_I_SCOPED','H4LOOT_GOLD_C','H4LOOT_GOLD_C_SCOPED','H4LOOT_WEED_I','H4LOOT_WEED_I_SCOPED','H4LOOT_WEED_C','H4LOOT_WEED_C_SCOPED','H4LOOT_PAINT','H4LOOT_PAINT_SCOPED','H4_MISSIONS','H4CNF_BS_GEN','H4CNF_BS_ENTR','H4CNF_BS_ABIL'})),tuning_row('Cayo','Bag capacity',1859395035,{1800,3600,5400,9000,10000},o,false,'heist_island_planning',true),tuning_row('Cayo','Pavel cut',-1135949374,{-.02,0},o,true,nil,true),tuning_row('Cayo','Fencing fee',902085532,{-.1,0},o,true,nil,true),safe_action('Clear cooldown tunables',function() local c=ready(o); for _,k in ipairs({'H4_COOLDOWN_TIME','H4_COOLDOWN_HARD_TIME','H4_SOLO_COOLDOWN'}) do override('Cayo',g_util.joaat(k),0,false,c,false) end; apply('Cayo cooldown',o,{{'H4_COOLDOWN',0},{'H4_COOLDOWN_HARD',0},{'MPPLY_H4_COOLDOWN',0}}) end)} end)})
end
function P.diamond()
    local a=base_diamond(); local o='ARCADE_OWNED'; return append(a,{child('Finale tools',function() return finale_rows('Casino') end),child('Solo launch',function() return solo_rows('Casino',o) end),child('Additional Casino planning',function() return {P.choice('Masks','H3OPT_MASKS',{'Unselected','Geometric','Hunter','Oni Half Mask','Emoji','Ornate Skull','Lucky Fruit','Gorilla','Clown','Animal','Riot','Oni','Hockey'},o),P.choice('Weapon loadout','H3OPT_WEAPS',{'Loadout 1','Loadout 2'},o),P.choice('Getaway vehicle','H3OPT_VEHS',{'Vehicle 1','Vehicle 2','Vehicle 3','Vehicle 4'},o),P.batch('Reset Casino planning',o,reset_fields({'H3OPT_APPROACH','H3OPT_TARGET','H3OPT_CREWHACKER','H3OPT_MASKS','H3OPT_CREWWEAP','H3OPT_CREWDRIVER','H3OPT_WEAPS','H3OPT_VEHS','H3OPT_BITSET0','H3OPT_BITSET1','H3OPT_ACCESSPOINTS','H3OPT_POI','H3OPT_BODYARMORLVL','H3OPT_DISRUPTSHIP','H3OPT_KEYLEVELS','H3_LAST_APPROACH','H3_HARD_APPROACH','CAS_HEIST_FLOW'})),tuning_row('Casino','Lester cut',g_util.joaat('CH_LESTER_CUT'),{5,0},o,false,nil,true)} end)})
end
function P.doomsday()
    local a=base_doomsday(); local o='DBASE_OWNED'; return append(a,{child('Finale tools',function() return finale_rows('Doomsday') end),child('Solo launch',function() return solo_rows('Doomsday',o) end),safe_action('Complete current act preps and setups',function() local c=ready(o); local s=get('GANGOPS_HEIST_STATUS',c); local v=({[229383]=503,[229378]=240,[229380]=16368})[s]; assert(v,'Select a specific act first'); apply('Current Doomsday act',o,{{'GANGOPS_FLOW_MISSION_PROG',v},{'GANGOPS_HEIST_STATUS',s},{'GANGOPS_FLOW_NOTIFICATIONS',1557},{'GANGOPS_FM_MISSION_PROG',-1}}) end)})
end
function P.apartment()
    return append(base_apartment(),{child('Finale tools',function() return finale_rows('Apartment') end),child('Solo launch',function() return solo_rows('Apartment') end)})
end
paintings={1970582788,1734973678,1078512301,-202362375,483197878,1312351885,-1422319476,-1653832461,-392684727,419494938,705676890,1556097982,635452923,932143449,587544649,364027300,-24973499,-248130389,-589321217,-829878416,-1570784160,-1335011205,-14027273,-1933602528,1770015394,2134144522,1173193597}
prep_groups={{'High priority',{{'Unmarked weapons','K26_ROBBERY_PROG',128},{'Getaway vehicle','K26_ROBBERY_PROG',256},{'Guard routes','K26_GENERAL_BS',32},{'Glass cutter','K26_GENERAL_BS',64},{'Power drills','K26_GENERAL_BS',128}}},{'Required',{{'Scope out','K26_ROBBERY_PROG',1},{'Alpha Mail disguise','K26_ROBBERY_PROG',2},{'Staff key card','K26_ROBBERY_PROG',8},{'Hacking device','K26_ROBBERY_PROG',32},{'Access code','K26_ROBBERY_PROG',64}}},{'Optional',{{'Hazmat suit','K26_ROBBERY_PROG',4},{'Tactical equipment','K26_ROBBERY_PROG',16},{'Annihilator Stealth','K26_ROBBERY_PROG',512},{'Manchez','K26_ROBBERY_PROG',1024},{'EMP charges','K26_ROBBERY_PROG',2048},{'Guard shipments','K26_ROBBERY_PROG',4096}}},{'Upgrades',{{'Vault keypad','K26_GENERAL_BS',16},{'EMP upgrade','K26_GENERAL_BS',256},{'Street loadout','K26_GENERAL_BS',512},{'Security loadout','K26_GENERAL_BS',1024},{'Military loadout','K26_GENERAL_BS',2048},{'Staff entrance','K26_GENERAL_BS',4096},{'Sewer','K26_GENERAL_BS',32768},{'Manhole key location','K26_GENERAL_BS',65536},{'Red Manchez','K26_GENERAL_BS',131072},{'Blue Manchez','K26_GENERAL_BS',262144},{'Green Manchez','K26_GENERAL_BS',524288},{'Yellow Manchez','K26_GENERAL_BS',1048576},{'Advanced avionics','K26_GENERAL_BS',8388608},{'Manhole key','K26_GENERAL_BS',134217728},{'Weak guards','K26_GENERAL_BS',0x80000000}}}}
function P.kortz()
    local a=base_kortz(); local o=kortz_owner
    append(a,{child('Finale tools',function() return finale_rows('Kortz') end),child('Individual preparations',function() local out={}; for _,g in ipairs(prep_groups) do out[#out+1]=child(g[1],function() local r={}; for _,f in ipairs(g[2]) do r[#r+1]=bitrow(f[1],f[2],f[3],o) end; return r end) end; return out end),bitrow('Hard mode','K26_GENERAL_BS',1<<28,o),P.batch('Unlock all Kortz paintings',o,{{'K26_TARGETS_OWNED_BS',-1}}),safe_action('Clear Kortz cooldown',function() local c=ready(o); override('Kortz',1182453353,0,false,c,false); override('Kortz',1772906164,0,false,c,false); apply('Kortz cooldown',o,{{'K26_HEIST_COOLDOWN',0},{'K26_HEIST_COOLDOWN_HARD',0}}) end),safe_action('Bypass weekly reset',function() local c=ready(o); local v=get('K26_WEEK_ID',c); assert(v>=0 and v<=6,'Unexpected week'); override('Kortz',1372139704,v>=6 and 0 or v+1,false,c,false); maybe_reload('kortz_planning',o,c) end),child('Payout and capacity',function()
        local r={tuning_row('Kortz','Bag capacity',6971439,{100,500,1000,2500,5000,10000},o,false,'kortz_planning',true),tuning_row('Kortz','Weekly multiplier',1715374538,{1,2,3,4},o,true,'kortz_planning',true)}; local id=peek('K26_HEIST_TARGET'); local h=type(id)=='number' and paintings[id+1]; if h then r[#r+1]=tuning_row('Kortz','Selected painting reward',h,{250000,500000,750000,1000000,1500000,2000000},o,false,'kortz_planning',true) end; return r end)})
    return a
end
function P.dre()
    local a=base_dre(); return append(a,{child('Finale tools',function() return finale_rows('Dr. Dre') end),tuning_row('Dr. Dre','Finale payout',g_util.joaat('FIXER_FINALE_LEADER_CASH_REWARD'),{1000000,1250000,1500000,2000000,2500000},'FIXER_HQ_OWNED',false,nil,true),safe_action('Clear Dre cooldown tunable',function() local c=ready('FIXER_HQ_OWNED'); override('Dr. Dre',g_util.joaat('FIXER_STORY_COOLDOWN_POSIX'),0,false,c,false); apply('Dre cooldown','FIXER_HQ_OWNED',{{'FIXER_STORY_COOLDOWN',0}}) end)})
end
function P.shop() return append(base_shop(),{child('Finale tools',function() return finale_rows('Auto Shop') end)}) end
old_tick,old_shutdown=P.tick,P.shutdown
function P.tick(t)
    old_tick(t)
    for _,entry in ipairs({{'tunable',override_tick},{'solo',solo_tick}}) do
        local ok,e=pcall(entry[2],t); if not ok then
            if H[entry[1]..'_error']~=tostring(e) then log('Heist '..entry[1]..': '..tostring(e)); H[entry[1]..'_error']=tostring(e) end
        else H[entry[1]..'_error']=nil end
    end
end
function P.shutdown()
    solo_restore('script unload'); for h in pairs(H.originals) do local ok,e=pcall(restore_override,h); if not ok then log('Heist restore failed '..h..': '..tostring(e)) end end; old_shutdown()
end
end
