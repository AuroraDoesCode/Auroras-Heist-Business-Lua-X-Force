-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
P=feature.parity
function signed(v) v=assert(math.tointeger(v),'Integer unavailable'); v=v&0xffffffff; return v>=0x80000000 and v-0x100000000 or v end
function slot()
    assert(yes(read(NETWORK.IS_SESSION_STARTED)),'Online session required')
    for _,h in ipairs({0x68049AEFF83D8F0A,0xD9D2CFFF49FAB35F,0x05095437424397FA}) do
        local v=read(native,h,'call_bool'); assert(v==false or v==0,'Freemode unavailable or transitioning')
    end
    local n=read(STATS.STAT_GET_INT,g_util.joaat('MPPLY_LAST_MP_CHAR')); assert(n==0 or n==1,'Character slot unavailable'); return n
end
function key(k,c) return k:sub(1,6)=='MPPLY_' and k or 'MP'..c..'_'..k end
function get(k,c) local v=read(STATS.STAT_GET_INT,g_util.joaat(key(k,c))); return signed(v) end
function peek(k)
    P.cache=P.cache or {}; local t=now(); local a=P.cache[k]; if a and t<a.until_ms then return a.value end
    local ok,v=pcall(function() return get(k,slot()) end); P.cache[k]={value=ok and v or nil,until_ms=t+750}; if ok then return v end
end
function threads(n) local v=read(native,0x2C83A9DA6BFFC4F9,'call_int',g_util.joaat(n)); return math.tointeger(v or -1) end
function thread_info(n) P.thread_cache=P.thread_cache or {}; local t=now(); local a=P.thread_cache[n]; if a and t<a.until_ms then return a.value end; local v=threads(n); P.thread_cache[n]={value=v,until_ms=t+750}; return v end
controllers={'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}
function ready(owner)
    local c=slot(); for _,n in ipairs(controllers) do assert(threads(n)==0,'Mission active or controller status unavailable: '..n) end
    if type(owner)=='function' then assert(owner(c),'Required property not owned') elseif owner then assert(get(owner,c)>0,'Required property not owned') end
    return c
end
function write(k,v,c)
    local h=g_util.joaat(key(k,c)); v=signed(v)
    assert(STATS.STAT_SET_INT(h,v,true)~=false,'Stat write rejected: '..k)
    assert(get(k,c)==v,'Stat readback mismatch: '..k)
end
function apply(label,owner,fields)
    local c=ready(owner); local originals={}; for _,a in ipairs(fields) do originals[#originals+1]={a[1],get(a[1],c)} end
    local ok,err=pcall(function() for _,a in ipairs(fields) do assert(slot()==c,'Character changed'); write(a[1],a[2],c) end end)
    if not ok then log(label..': partial writes possible; originals:'); for _,a in ipairs(originals) do log(a[1]..'='..a[2]) end; error(err) end
    P.cache={}; notice(label..' verified','success')
    if P.after_planning then P.after_planning(c,owner,fields) end
end
function P.batch(label,owner,fields) return safe_action(label,function() apply(label,owner,fields) end) end
function P.choice(label,k,choices,owner)
    local id=label..':'..k
    return child(label,function() local v=peek(k); local d=P.draft[id]; if d==nil then d=v and choices[v+1] and v or 0 end; return {info('Saved value',v and (choices[v+1] or v) or 'Unavailable'),feature.named('Selection',d,0,#choices-1,function(n) P.draft[id]=n end,function(n) return choices[n+1] end),safe_action('Apply selection',function() local c=ready(owner); local value=P.draft[id]; if value==nil then value=get(k,c) end; assert(math.tointeger(value) and choices[value+1],'Stage a valid selection first'); apply(label,owner,{{k,value}}) end),safe_action('Log current value',function() log(k..'='..get(k,slot())) end)} end)
end
function report(keys)
    local out={}; for _,k in ipairs(keys) do out[#out+1]=info(k,peek(k)) end
    out[#out+1]=safe_action('Log readings',function() local c=slot(); for _,k in ipairs(keys) do log(key(k,c)..'='..get(k,c)) end end); return out
end
-- Raw Legacy planning scripts: state 2 is normal cleanup, not a live redraw.
board_data={
    heist_island_planning={state=1578,owner=1979291+1092},
    gb_casino_heist_planning={state=217,owner=1972483+4356},
    kortz_planning={state=597,owner=1979291+1092},
    tuner_planning={state=416,owner=1979291+1092},
    gb_gang_ops_planning={owner=1968511+812+41},
}
function local_int(name,index)
    assert(threads(name)==1,'Expected one active '..name..' thread')
    return assert(math.tointeger(read(SCRIPT.GET_LOCAL_I,g_util.joaat(name),index)),'Local unavailable: '..name..':'..index)
end
function board_context(name)
    local b=assert(board_data[name],'Board layout unavailable')
    assert(threads(name)==1,'Open your planning board first')
    local pid=read(PLAYER.PLAYER_ID)
    assert(math.tointeger(pid) and pid>=0 and pid<32,'Player identity unavailable')
    assert(read(SCRIPT.GET_GLOBAL_I,b.owner)==pid,'Local player is not the planning board owner')
    if b.state then assert(local_int(name,b.state)==1,'Board not in active state') end
    return b
end
function request_board_reload(name,owner,expected_slot)
    local c=ready(owner); assert(expected_slot==nil or expected_slot==c,'Character changed')
    local b=board_context(name); assert(b.state,'Board cleanup state not verified')
    assert(slot()==c,'Character changed'); board_context(name)
    local h=g_util.joaat(name)
    assert(SCRIPT.SET_LOCAL_I(h,b.state,2)~=false,'Board cleanup request rejected')
    local count=threads(name)
    assert(count==0 or (count==1 and read(SCRIPT.GET_LOCAL_I,h,b.state)==2),'Board cleanup request not confirmed')
    log(name..': cleanup state 2 requested; reopen board to refresh')
    notice('Board close requested; reopen to refresh','success')
end
function reload_board(name,owner)
    return safe_action('Reload planning board (close and reopen)',function() request_board_reload(name,owner) end)
end
function maybe_reload(name,owner,c)
    if not P.auto_reload or threads(name)~=1 then return end
    local ok,e=pcall(request_board_reload,name,owner,c)
    if not ok then log(name..': changes saved; auto reload skipped: '..tostring(e)) end
end
function P.after_planning(c,owner,fields)
    -- Refresh saved planning edits using the existing optional cleanup route.
    -- Live cut edits use a separate non-closing redraw path.
    local names={}
    for _,field in ipairs(fields) do
        local k=field[1]
        if k:match('^H4') or k=='MPPLY_H4_COOLDOWN' then names.heist_island_planning=true
        elseif k:match('^H3') or k=='CAS_HEIST_FLOW' or k=='MPPLY_H3_COOLDOWN' then names.gb_casino_heist_planning=true
        elseif k:match('^K26_') then names.kortz_planning=true
        elseif k:match('^TUNER_') then names.tuner_planning=true end
    end
    for name in pairs(names) do maybe_reload(name,owner,c) end
end
function auto_reload_row()
    return toggle_row('Auto reload planning boards',P.auto_reload,function(v) P.auto_reload=v end)
end
function board_diagnostics(name)
    local b=board_data[name]; local n=threads(name); local a={info('Script threads',n)}
    if b and n==1 then
        a[#a+1]=info('Board owner',read(SCRIPT.GET_GLOBAL_I,b.owner))
        if b.state then a[#a+1]=info('Board state',local_int(name,b.state)) end
    end
    a[#a+1]=safe_action('Log board diagnostics',function()
        local parts={name,'threads='..tostring(threads(name))}
        if b and threads(name)==1 then parts[#parts+1]='owner='..tostring(read(SCRIPT.GET_GLOBAL_I,b.owner)); if b.state then parts[#parts+1]='state='..local_int(name,b.state) end end
        log(table.concat(parts,' | '))
    end); return a
end
-- Planning-board cut workflow follows Enhanced. Drafts are Lua-only; apply
-- to the matching open board. Let the launcher transfer the selected cuts.
P.cut_max=400
P.cut_step=5
function P.valid_cut(v)
    return math.tointeger(v) and v>=0 and v<=P.cut_max and v%P.cut_step==0
end
function P.cut_text(label,value,set)
    local v=math.max(0,math.min(P.cut_max,math.floor(value/P.cut_step+.5)*P.cut_step))
    local r=feature.named(label,v,0,P.cut_max,function(n)
        assert(P.valid_cut(n),'Cut outside 0-400% in 5% increments'); set(n)
    end,function(n) return n..'%' end)
    r.slider.step=P.cut_step
    return r
end
-- Direct planning-global edits, as requested: no board/ownership/activity gate.
-- Validate only the selected percentages and actual read/write results.
function read_board_cuts(bases)
    local actual={}
    for i=1,4 do
        local v=math.tointeger(read(SCRIPT.GET_GLOBAL_I,bases[#bases]+i))
        if not v then return nil end
        actual[i]=v
    end
    return actual
end
-- Force the next native board draw after successful cut edits, without
-- closing an active finale board or touching its actual cut arrays again.
P.board_refresh={}
-- Separate board-specific helpers. No cut writes are performed here.
function P.board_refresh.Cayo()
    local name='heist_island_planning'
    if threads(name)~=1 then return false,'board not open (no redraw needed)' end
    board_context(name)
    -- func_876 / func_891: mark crew display dirty and allow the next pass.
    local h=g_util.joaat(name)
    assert(SCRIPT.SET_LOCAL_I(h,1465,1)~=false,'Crew refresh rejected')
    assert(SCRIPT.SET_LOCAL_I(h,1462,0)~=false,'Crew draw request rejected')
    return true,'live redraw requested'
end
function P.board_refresh.Casino()
    local name='gb_casino_heist_planning'
    if threads(name)~=1 then return false,'board not open (no redraw needed)' end
    board_context(name)
    -- func_787 / func_882: bit 5 requests crew presentation refresh.
    local index=1972483+1497+1015
    local old=assert(math.tointeger(read(SCRIPT.GET_GLOBAL_I,index)),'Crew refresh flags unavailable')
    assert(SCRIPT.SET_GLOBAL_I(index,old|(1<<5))~=false,'Crew refresh rejected')
    return true,'live redraw requested'
end
function P.board_refresh.Doomsday()
    local name='gb_gang_ops_planning'
    if threads(name)~=1 then return false,'board not open (no redraw needed)' end
    board_context(name)
    -- func_257 sets f_708; func_283 consumes it for cash distribution redraw.
    assert(local_int(name,216)==3,'Doomsday finale board not active')
    assert(SCRIPT.SET_GLOBAL_I(1968511+708,1)~=false,'Cash distribution refresh rejected')
    return true,'live redraw requested'
end
function P.board_refresh.Apartment()
    if threads('fmmc_launcher')~=1 then return false,'board not open (no redraw needed)' end
    -- func_8188 compares cached piechart reward; func_8187 refreshes it.
    -- No finale-root or leader requirement for this cache invalidation.
    local state=read(SCRIPT.GET_GLOBAL_I,1937897+190)
    if state~=3 and state~=4 then return false,'piechart not displayed (no redraw needed)' end
    assert(SCRIPT.SET_GLOBAL_I(1937897+3033+63,-1)~=false,'Piechart cache invalidation rejected')
    return true,'piechart redraw requested'
end
function P.board_refresh.AutoShop(owner,c)
    if threads('tuner_planning')~=1 then return false,'board not open (no redraw needed)' end
    request_board_reload('tuner_planning',owner,c)
    return true,'board close requested; reopen to refresh'
end
function refresh_cut_board(tag)
    return assert(P.board_refresh[tag],'No verified redraw route')()
end
function apply_board_cuts(tag,bases,d)
    local values={table.unpack(d)}
    for i=1,4 do assert(P.valid_cut(values[i]),'Invalid player cut: '..i) end
    if tag=='Apartment' then
        -- Enhanced only edits the leader's editable cuts. The synced array is
        -- monitored by launcher func_8230 and totals >100 cause a zero reset.
        assert(#bases==1 and bases[1]==1937897+3008,'Incorrect Apartment cut layout')
        local two=P.apartment_cut_context()
        if two then values[3],values[4]=0,0 end
        log('Apartment cut layout: '..(two and 'Fleeca (2 players)' or '4 player slots'))
    end
    local original={}
    for _,base in ipairs(bases) do for i=1,4 do
        local old=math.tointeger(read(SCRIPT.GET_GLOBAL_I,base+i))
        assert(old,'Planning global unavailable: '..(base+i))
        original[#original+1]={base+i,old,values[i]}
    end end
    local applied={}
    local ok,e=pcall(function()
        for _,v in ipairs(original) do
            applied[#applied+1]=v
            assert(SCRIPT.SET_GLOBAL_I(v[1],v[3])~=false,'Cut write rejected')
            assert(SCRIPT.GET_GLOBAL_I(v[1])==v[3],'Cut readback mismatch')
        end
        for _,v in ipairs(original) do
            assert(SCRIPT.GET_GLOBAL_I(v[1])==v[3],'Cut arrays changed during apply')
        end
    end)
    if not ok then
        for i=#applied,1,-1 do local v=applied[i]; pcall(function()
            if SCRIPT.GET_GLOBAL_I(v[1])==v[3] then SCRIPT.SET_GLOBAL_I(v[1],v[2]) end
        end) end
        error(e)
    end
    log(tag..' planning cuts verified: '..table.concat(values,' / '))
    local ok,requested,detail=pcall(refresh_cut_board,tag)
    if ok then
        log(tag..': '..tostring(detail))
        notice('Cuts applied; '..tostring(detail),'success')
    else
        log(tag..': cuts verified; redraw unavailable: '..tostring(requested))
        notice('Cuts applied; redraw unavailable (see log)')
    end
end
function cut_editor(tag,owner,script,bases)
    return child(tag..' player cuts',function()
        local actual=read_board_cuts(bases)
        local k='cuts:'..tag
        if not P.draft[k] then
            P.draft[k]=(tag=='Apartment' and P.apartment_cut_context()) and {50,50,25,25} or {25,25,25,25}
            if actual and actual[1]+actual[2]+actual[3]+actual[4]>0 then
                for i=1,4 do P.draft[k][i]=math.max(0,math.min(P.cut_max,math.floor(actual[i]/P.cut_step+.5)*P.cut_step)) end
            end
        end
        local d=P.draft[k]
        local a={info('Scope','Direct cuts; force redraw if your board is open')}
        local count=(tag=='Apartment' and P.apartment_cut_context()) and 2 or 4
        if tag=='Apartment' then a[#a+1]=info('Layout',count==2 and 'Fleeca (2 players)' or '4 player slots') end
        local total=0
        for i=1,count do
            a[#a+1]=info('Live player '..i,actual and (actual[i]..'%') or 'Unavailable')
            a[#a+1]=P.cut_text('Player '..i,d[i],function(v) d[i]=v end)
            total=total+d[i]
        end
        a[#a+1]=info('Draft total',total..'%')
        a[#a+1]=safe_action('Apply cuts',function() apply_board_cuts(tag,bases,d) end)
        a[#a+1]=safe_action('Reset cuts',function()
            local reset={25,25,25,25}
            -- Preserve the two-player reset only when the active Fleeca context is confirmed.
            if tag=='Apartment' and P.apartment_cut_context then
                local ok,two=pcall(P.apartment_cut_context)
                if ok and two then reset={50,50,25,25} end
            end
            apply_board_cuts(tag,bases,reset); P.draft[k]=reset
        end)
        a[#a+1]=safe_action('Read cuts',function()
            local v=assert(read_board_cuts(bases),'Cut unavailable')
            local values={}; for i=1,4 do values[i]=tostring(v[i]) end
            log(tag..' planning cuts: '..table.concat(values,' / ')); notice(table.concat(values,' / '))
        end)
        a[#a+1]=safe_action('Refresh draft',function() P.draft[k]=nil end); return a
    end)
end
function P.cayo()
    local owner=function(c) return get('IH_SUB_OWNED',c)==signed(g_util.joaat('kosatka')) end
    return {P.choice('Primary Target','H4CNF_TARGET',{
            "Tequila",
            "Ruby Necklace",
            "Bearer Bonds",
            "Pink Diamond",
            "Madrazo Files",
            "Panther Statue"
        },owner),
P.choice('Weapon Loadout','H4CNF_WEAPONS',{
            "Unselected",
            "Aggressor",
            "Conspirator",
            "Crackshot",
            "Saboteur",
            "Marksman"
        },owner),
P.choice('Supply Truck','H4CNF_TROJAN',{
            "Unselected",
            "Airport",
            "North Dock",
            "Main Dock East",
            "Main Dock West",
            "Compound"
        },owner),
P.batch('Apply Secondary Loot Layout',owner,{
        {"H4LOOT_CASH_I", 16711680},
        {"H4LOOT_CASH_I_SCOPED", 16711680},
        {"H4LOOT_CASH_C", 0},
        {"H4LOOT_CASH_C_SCOPED", 0},
        {"H4LOOT_COKE_I", 255},
        {"H4LOOT_COKE_I_SCOPED", 255},
        {"H4LOOT_COKE_C", 0},
        {"H4LOOT_COKE_C_SCOPED", 0},
        {"H4LOOT_GOLD_I", 0},
        {"H4LOOT_GOLD_I_SCOPED", 0},
        {"H4LOOT_GOLD_C", 255},
        {"H4LOOT_GOLD_C_SCOPED", 255},
        {"H4LOOT_WEED_I", 65280},
        {"H4LOOT_WEED_I_SCOPED", 65280},
        {"H4LOOT_WEED_C", 0},
        {"H4LOOT_WEED_C_SCOPED", 0},
        {"H4LOOT_PAINT", 127},
        {"H4LOOT_PAINT_SCOPED", 127},
        {"H4LOOT_CASH_V", 83250},
        {"H4LOOT_COKE_V", 202500},
        {"H4LOOT_GOLD_V", 333333},
        {"H4LOOT_WEED_V", 135000},
        {"H4LOOT_PAINT_V", 180000},
    }),
P.batch('Complete Cayo Preps',owner,{
        {"H4CNF_BS_GEN", 262143},
        {"H4CNF_BS_ENTR", 63},
        {"H4CNF_BS_ABIL", 63},
        {"H4CNF_WEP_DISRP", 3},
        {"H4CNF_ARM_DISRP", 3},
        {"H4CNF_HEL_DISRP", 3},
        {"H4CNF_APPROACH", -1},
        {"H4CNF_BOLTCUT", 4424},
        {"H4CNF_UNIFORM", 5256},
        {"H4CNF_GRAPPEL", 5156},
        {"H4_MISSIONS", -1},
        {"H4_PLAYTHROUGH_STATUS", 100}
    }),cut_editor('Cayo',owner,'heist_island_planning',{1979291+831+56}),P.batch('Clear saved Cayo cooldown',owner,{{'H4_COOLDOWN',0},{'H4_COOLDOWN_HARD',0},{'MPPLY_H4_COOLDOWN',0}}),child('Planning diagnostics',function() return report({'IH_SUB_OWNED','H4CNF_TARGET','H4CNF_WEAPONS','H4CNF_TROJAN','H4_MISSIONS','H4_PROGRESS','H4_PLAYTHROUGH_STATUS'}) end),reload_board('heist_island_planning',owner),child('Live board diagnostics',function() return board_diagnostics('heist_island_planning') end)}
end
function P.diamond()
    local owner='ARCADE_OWNED'
    return {P.choice('Vault Target','H3OPT_TARGET',{
            "Money",
            "Gold",
            "Artwork",
            "Diamonds"
        },owner),
P.choice('Approach','H3OPT_APPROACH',{"Unselected","Silent & Sneaky","The Big Con","Aggressive"},owner),
P.choice('Last Approach','H3_LAST_APPROACH',{"Unselected","Silent & Sneaky","The Big Con","Aggressive"},owner),
P.choice('Hard Approach','H3_HARD_APPROACH',{"Unselected","Silent & Sneaky","The Big Con","Aggressive"},owner),
P.choice('Gunman','H3OPT_CREWWEAP',{
            "Unselected",
            "Karl Abolaji",
            "Gustavo Mota",
            "Charlie Reed",
            "Chester McCoy",
            "Patrick McReary"
        },owner),
P.choice('Driver','H3OPT_CREWDRIVER',{
            "Unselected",
            "Karim Deniz",
            "Taliana Martinez",
            "Eddie Toh",
            "Zach Nelson",
            "Chester McCoy"
        },owner),
P.choice('Hacker','H3OPT_CREWHACKER',{
            "Unselected",
            "Rickie Lukens",
            "Christian Feltz",
            "Yohan Blair",
            "Avi Schwartzman",
            "Paige Harris"
        },owner),
P.batch('Complete Casino Preps',owner,{
        {"H3OPT_BITSET0", -1},
        {"H3OPT_BITSET1", -1},
        {"H3OPT_ACCESSPOINTS", -1},
        {"H3OPT_POI", -1},
        {"H3OPT_BODYARMORLVL", 3},
        {"H3OPT_DISRUPTSHIP", 3},
        {"H3OPT_KEYLEVELS", 2},
        {"CAS_HEIST_FLOW", -1}
    }),cut_editor('Casino',owner,'gb_casino_heist_planning',{1972483+1497+736+92}),P.batch('Clear saved Casino cooldown',owner,{{'MPPLY_H3_COOLDOWN',0},{'H3_COMPLETEDPOSIX',0}}),child('Planning diagnostics',function() return report({'ARCADE_OWNED','H3OPT_TARGET','H3OPT_APPROACH','H3OPT_BITSET0','H3OPT_BITSET1','CAS_HEIST_FLOW'}) end),reload_board('gb_casino_heist_planning',owner),child('Live board diagnostics',function() return board_diagnostics('gb_casino_heist_planning') end)}
end
function P.doomsday()
    local owner='DBASE_OWNED'; local out={}
    for _,a in ipairs({{'Act I - Data Breaches',229383,503},{'Act II - Bogdan Problem',229378,240},{'Act III - Doomsday Scenario',229380,16368}}) do
        out[#out+1]=P.batch(a[1]..' - Complete preps',owner,{{'GANGOPS_FLOW_MISSION_PROG',a[3]},{'GANGOPS_HEIST_STATUS',a[2]},{'GANGOPS_FLOW_NOTIFICATIONS',1557},{'GANGOPS_FM_MISSION_PROG',-1}})
    end
    out[#out+1]=cut_editor('Doomsday',owner,'gb_gang_ops_planning',{1968511+812+50}); out[#out+1]=safe_action('Clear Doomsday cooldown',function() apply('Doomsday cooldown',owner,{{'GANGOPS_LAUNCH_TIME',os.time()-2629743}}) end)
    out[#out+1]=child('Planning diagnostics',function() return report({'DBASE_OWNED','GANGOPS_HEIST_STATUS','GANGOPS_FLOW_MISSION_PROG','GANGOPS_FLOW_NOTIFICATIONS','GANGOPS_FM_MISSION_PROG'}) end); out[#out+1]=child('Live board diagnostics',function() return board_diagnostics('gb_gang_ops_planning') end); return out
end
function P.apartment()
    local names={'THE_FLECCA_JOB','THE_PRISON_BREAK','THE_HUMANE_LABS_RAID','SERIES_A_FUNDING','THE_PACIFIC_STANDARD_JOB'}
    return {safe_action('Unlock all apartment heists',function() local f={}; ready(); for i,k in ipairs(names) do local h=assert(math.tointeger(read(g_tunables.get_int,g_util.joaat('ROOT_ID_HASH_'..k)) or 0)); assert(h~=0,'Heist hash unavailable'); local n='HEIST_SAVED_STRAND_'..(i-1); f[#f+1]={n,h}; f[#f+1]={n..'_L',5}; f[#f+1]={n..'_M',5} end; apply('Apartment strands',nil,f) end),cut_editor('Apartment',nil,'fmmc_launcher',{1937897+3008}),P.batch('Complete apartment setups',nil,{{'HEIST_PLANNING_STAGE',-1}}),P.batch('Reset apartment planning',nil,{{'HEIST_PLANNING_STAGE',0}}),child('Planning diagnostics',function() return report({'HEIST_PLANNING_STAGE','CURRENT_HEIST_STRAND','HEIST_SAVED_STRAND_0','HEIST_SAVED_STRAND_1','HEIST_SAVED_STRAND_2','HEIST_SAVED_STRAND_3','HEIST_SAVED_STRAND_4'}) end)}
end
function P.kortz()
    local owner=function(c) for _,n in ipairs({'AJ','MD','TH'}) do if get('MANSION_'..n..'_PLANNING_ROOM',c)>0 then return true end end; return false end
    return {P.choice('Kortz target','K26_HEIST_TARGET',{'La Derniere Debauche','Hare Oneself Think','The Downfall of Rome','Brother Brother','A Cast of Characters','Gone To Seed','True Love','Breathless','Consumato','I Hear Voices','Winter, Nowhere in Particular','The Girl With the Pearl Necklace','Chat on Fruit','Pumpkin','Twindifference','Stacks Study V','I, Fruit','To Beat About the Bush','In Excess of Success','Juiced','A Winding Road Home','Teckels','Trust','Until Death','What Are Melons?','The Outcome of Endeavour','Mi O Melee'},owner),safe_action('Complete Kortz preps',function() local c=ready(owner); local target=get('K26_HEIST_TARGET',c); assert(target>=0 and target<=26,'Select a valid Kortz painting first'); local old=get('K26_GENERAL_BS',c); apply('Kortz preps',owner,{{'K26_GENERAL_BS2',-1},{'K26_ROBBERY_PROG',65535},{'K26_SCOPING_BS',-1},{'K26_POI_BS',-1},{'K26_GENERAL_BS',(~(1<<28))|(old&(1<<28))}}) end),safe_action('Reset Kortz planning',function() local c=ready(owner); local target=get('K26_HEIST_TARGET',c); assert(target>=0 and target<=26,'Select a valid Kortz painting first'); apply('Reset Kortz planning',owner,{{'K26_GENERAL_BS2',0},{'K26_ROBBERY_PROG',1},{'K26_SCOPING_BS',-1},{'K26_POI_BS',-1},{'K26_GENERAL_BS',0}}) end),child('Planning diagnostics',function() return report({'K26_HEIST_TARGET','K26_GENERAL_BS','K26_GENERAL_BS2','K26_ROBBERY_PROG','K26_SCOPING_BS','K26_POI_BS','K26_HEIST_COOLDOWN','K26_WEEK_ID'}) end),reload_board('kortz_planning',owner),child('Live board diagnostics',function() return board_diagnostics('kortz_planning') end)}
end
function P.dre()
    local owner='FIXER_HQ_OWNED'; local v=P.draft.dre or 0
    return {P.batch('Unlock Dr. Dre Contract',owner,{{'FIXER_COMPLETED_BS',-1},{'FIXER_GENERAL_BS',-1},{'FIXER_FIRST_TIME',1},{'FIXER_STORY_BS',3},{'FIXER_STORY_STRAND',0}}),control('Story stage',v+1,1,12,function(n) P.draft.dre=n-1 end),safe_action('Apply story stage',function() local i=P.draft.dre or 0; apply('Dr. Dre progress',owner,{{'FIXER_STORY_BS',(1<<(i+1))-1},{'FIXER_STORY_STRAND',i>=4 and i<=6 and 1 or i>=7 and i<=9 and 2 or 0}}) end),P.batch('Complete Dr. Dre preps',owner,{{'FIXER_STORY_BS',4095},{'FIXER_STORY_STRAND',0}}),P.batch('Reset Dr. Dre progress',owner,{{'FIXER_STORY_BS',3},{'FIXER_STORY_STRAND',0}}),P.batch('Clear saved Dr. Dre cooldown',owner,{{'FIXER_STORY_COOLDOWN',0}}),info('Finale payout tunable',read(g_tunables.get_int,g_util.joaat('FIXER_FINALE_LEADER_CASH_REWARD'))),child('Planning diagnostics',function() return report({'FIXER_STORY_BS','FIXER_STORY_STRAND','FIXER_COMPLETED_BS','FIXER_GENERAL_BS'}) end)}
end
-- Legacy tuneables_processing(1).c lines 2324-2331; tuner_planning.c func_21.
shop_payout_values={100000,200000,300000,500000,750000,1000000,1500000,2000000}
function shop_payout_field(c)
    local id=get('TUNER_CURRENT',c); assert(id>=0 and id<=7,'Select a valid Auto Shop contract first')
    local name='TUNER_ROBBERY_LEADER_CASH_REWARD'..id
    local h=g_util.joaat(name); local v=math.tointeger(read(g_tunables.get_int,h) or -1)
    assert(v and v>=0,'Reward tunable unavailable: '..name)
    return id,h,v,name
end
function restore_payouts()
    local count=0
    for h,o in pairs(P.payout_originals) do
        local ok,e=pcall(function()
            local current=assert(math.tointeger(g_tunables.get_int(h)),'Reward read unavailable')
            if current==o.last then
                assert(g_tunables.set_int(h,o.original)~=false,'Restore rejected')
                assert(g_tunables.get_int(h)==o.original,'Restore readback mismatch')
            elseif current~=o.original then log(o.name..': changed externally; leaving current value untouched') end
        end)
        if ok then P.payout_originals[h]=nil; count=count+1 else log(o.name..': restore failed: '..tostring(e)) end
    end
    return count
end
-- Legacy finale reward: fm_mission_controller_v3 func_3636/3637, contract lookup func_2730.
-- Match the active finale root against the registered contract root, not merely a running controller.
function stop_shop_hold(reason)
    P.shop_hold=nil
    restore_payouts()
    log('Auto Shop payout hold stopped: '..reason)
end
function P.shutdown() stop_shop_hold('feature shutdown') end
function P.tick(t)
    local h=P.shop_hold
    if not h or t<h.next then return end
    h.next=t+1000
    local ok,err=pcall(function()
        local session=read(NETWORK.IS_SESSION_STARTED)
        local transition=read(native,0x68049AEFF83D8F0A,'call_bool')
        local switching=read(native,0xD9D2CFFF49FAB35F,'call_bool')
        if not yes(session) or transition~=false and transition~=0 or switching~=false and switching~=0 then
            h.ended_at=nil
            if t-h.last_ready>60000 then stop_shop_hold('session or transition timeout') end
            return
        end
        h.last_ready=t
        local c=read(STATS.STAT_GET_INT,g_util.joaat('MPPLY_LAST_MP_CHAR'))
        if c~=h.slot then if c==0 or c==1 then stop_shop_hold('character changed') end; return end
        local activity=read(native,0x05095437424397FA,'call_bool')
        local n=threads('fm_mission_controller_v3')
        local root=read(SCRIPT.GET_GLOBAL_I,4718592+132931)
        local matching=n==1 and yes(activity) and math.tointeger(root) and signed(root)==h.root
        if matching then
            h.ended_at=nil
            if not h.seen then h.seen=true; log('Auto Shop payout hold: matching Legacy finale active') end
        elseif h.seen then
            -- Do not restore while the activity/controller or its payout screen is still present.
            if n==0 and (activity==false or activity==0) then
                h.ended_at=h.ended_at or t
                if t-h.ended_at>=5000 then stop_shop_hold('finale unloaded') end
            else h.ended_at=nil end
            return
        else
            if t-h.armed_at>=300000 then stop_shop_hold('finale launch timeout'); return end
            if n~=0 or not (activity==false or activity==0) then return end
            local id=get('TUNER_CURRENT',c)
            if id~=h.id then stop_shop_hold('contract changed'); return end
        end
        local actual=assert(math.tointeger(g_tunables.get_int(h.hash)),'Reward read unavailable')
        if actual~=h.amount then
            assert(g_tunables.set_int(h.hash,h.amount)~=false,'Reward hold rejected')
            assert(g_tunables.get_int(h.hash)==h.amount,'Reward hold readback mismatch')
            h.reapplied=h.reapplied+1
            log('Auto Shop payout hold reapplied: '..actual..' -> '..h.amount)
        end
    end)
    if not ok then
        h.errors=(h.errors or 0)+1; log('Auto Shop payout hold: '..tostring(err))
        if h.errors>=3 then stop_shop_hold('repeated read/write failure') end
    else h.errors=0 end
end
function P.shop_payouts()
    local owner='AUTO_SHOP_OWNED'; local selected=P.draft.shop_payout or 1
    local ok,id,h,current,name=pcall(function() local c=P.shop_hold and P.shop_hold.slot or ready(owner); return shop_payout_field(c) end)
    local hold=P.shop_hold
    local fee=read(g_tunables.get_float,g_util.joaat('TUNER_ROBBERY_CONTACT_FEE'))
    return {info('Scope','Leader reward, not a player percentage'),info('Current contract ID',ok and id or 'Unavailable'),info('Current gross reward',ok and ('$'..current) or 'Unavailable'),info('Contact fee (unchanged)',type(fee)=='number' and string.format('%.1f%%',fee*100) or 'Unavailable'),
        toggle_row('Hold payout through finale',P.shop_hold_mode,function(v) P.shop_hold_mode=v; if not v and P.shop_hold then stop_shop_hold('disabled') end end),
        info('Payout hold',hold and ((hold.seen and 'Finale active' or 'Waiting for finale')..' | $'..hold.amount..' | Reapplied: '..hold.reapplied) or 'Idle'),
        feature.named('Stage gross payout',selected,1,#shop_payout_values,function(n) P.draft.shop_payout=n end,function(n) return '$'..shop_payout_values[n] end),
        safe_action('Apply Auto Shop payout',function()
            local c=ready(owner); local amount=assert(shop_payout_values[P.draft.shop_payout or 1]); local contract,hash,old,k=shop_payout_field(c)
            local root
            if P.shop_hold_mode then
                local live=read(SCRIPT.GET_GLOBAL_I,262145+30436+1+contract)
                local named=read(g_tunables.get_int,g_util.joaat('TUNER_ROBBERY_FINALE_ROOT_CONTENT_ID'..contract))
                assert(math.tointeger(live) and live~=0 and math.tointeger(named) and signed(live)==signed(named),'Finale root mapping unavailable')
                root=signed(live)
            end
            if P.shop_hold then stop_shop_hold('new payout requested'); assert(not next(P.payout_originals),'Previous payout restoration failed'); contract,hash,old,k=shop_payout_field(c) end
            assert(slot()==c and get('TUNER_CURRENT',c)==contract,'Contract changed')
            local previous=P.payout_originals[hash]
            if previous then assert(old==previous.last or old==previous.original,'Reward changed externally; restore first') end
            local tracked=previous or {original=old,name=k,last=old}
            P.payout_originals[hash]=tracked
            local success,err=pcall(function()
                assert(g_tunables.set_int(hash,amount)~=false,'Reward write rejected')
                assert(g_tunables.get_int(hash)==amount,'Reward readback mismatch')
            end)
            if not success then
                local restored=pcall(function() assert(g_tunables.set_int(hash,old)~=false); assert(g_tunables.get_int(hash)==old) end)
                if restored and not previous then P.payout_originals[hash]=nil elseif not restored then tracked.last=amount; log(k..': rollback unconfirmed') end
                error(err)
            end
            tracked.last=amount
            if P.shop_hold_mode then local t=now(); P.shop_hold={id=contract,hash=hash,amount=amount,root=root,slot=c,armed_at=t,last_ready=t,next=0,seen=false,reapplied=0}; log('Auto Shop payout hold armed for Legacy finale root '..root) end
            log(k..': gross reward '..old..' -> '..amount..'; actual payout not verified')
            notice('Auto Shop reward readback verified','success'); local ok,e=pcall(P.board_refresh.AutoShop,owner,c); if not ok then log('Auto Shop: reward saved; refresh skipped: '..tostring(e)) end
        end),
        safe_action('Stop payout hold and restore',function() stop_shop_hold('manual stop'); assert(not next(P.payout_originals),'One or more restores failed') end),
        safe_action('Restore Auto Shop payouts',function() local c=ready(owner); P.shop_hold=nil; local count=restore_payouts(); assert(not next(P.payout_originals),'One or more restores failed'); notice('Restored '..count..' reward overrides'); if count>0 then local ok,e=pcall(P.board_refresh.AutoShop,owner,c); if not ok then log('Auto Shop: reward restored; refresh skipped: '..tostring(e)) end end end),
        info('Restore','After finale unload, manual stop or feature shutdown; gross reward only')}
end
function P.shop()
    local owner='AUTO_SHOP_OWNED'; local choices={'None','Union Depository','Superdollar Deal','Bank Contract','ECU Job','Prison Contract','Agency Deal','Lost Contract','Data Contract'}
    local saved=peek('TUNER_CURRENT'); local id=P.draft.shop; if id==nil then id=type(saved)=='number' and choices[saved+2] and saved or -1 end
    local function selected() local n=P.draft.shop; assert(math.tointeger(n) and choices[n+2],'Stage a contract first'); return n end
    return {info('Saved contract',type(saved)=='number' and (choices[saved+2] or saved) or 'Unavailable'),feature.named('Stage contract',id,-1,7,function(n) P.draft.shop=n end,function(n) return choices[n+2] end),safe_action('Apply contract',function() apply('Auto Shop contract',owner,{{'TUNER_CURRENT',selected()}}) end),safe_action('Apply contract and complete preps',function() local n=selected(); assert(n>=0,'Select a valid contract first'); apply('Auto Shop preps',owner,{{'TUNER_CURRENT',n},{'TUNER_GEN_BS',n==1 and 4351 or 12543}}) end),P.batch('Reset Auto Shop preps',owner,{{'TUNER_GEN_BS',12467}}),child('Edit Auto Shop cut / payout',P.shop_payouts),reload_board('tuner_planning',owner),child('Live board diagnostics',function() return board_diagnostics('tuner_planning') end)}
end
function P.launcher_diagnostics()
    local name='fmmc_launcher'; local n=threads(name); local out={info('Launcher threads',n)}
    if n==1 then
        out[#out+1]=info('Local minimum players',local_int(name,20194+15))
        out[#out+1]=info('Local mission variation',local_int(name,20194+34))
        out[#out+1]=info('Global minimum players',read(SCRIPT.GET_GLOBAL_I,4718592+3769))
    end
    out[#out+1]=safe_action('Log launcher diagnostics',function()
        slot(); assert(threads(name)==1,'Open the mission lobby first')
        log('Launcher | minimum='..local_int(name,20194+15)..' | variation='..local_int(name,20194+34)..' | global minimum='..tostring(read(SCRIPT.GET_GLOBAL_I,4718592+3769)))
    end); return out
end
function P.v3_diagnostics()
    local name='fm_mission_controller_v3'
    local fields={{'Data crack array length',1386},{'Fingerprint structure',26464},{'Vault door structure',27512},{'Target interaction state',28953+11},{'Laser state candidate',70472},{'Loot take field',60203+1376+60},{'Team lives slot 0',63515+1109+1}}
    local out={info('Controller threads',threads(name)),info('Scope','Raw v3 layout diagnostics; mission type must be established before writes')}
    if threads(name)==1 then for _,f in ipairs(fields) do out[#out+1]=info(f[1],local_int(name,f[2])) end end
    out[#out+1]=safe_action('Log controller v3 diagnostics',function() assert(threads(name)==1,'Start the relevant mission first'); for _,f in ipairs(fields) do log(name..' | '..f[1]..' ['..f[2]..']='..local_int(name,f[2])) end end)
    return out
end
function P.heists() return {child('Cayo Perico',P.cayo),child('Diamond Casino',P.diamond),child('Doomsday',P.doomsday),child('Apartment Heists',P.apartment),child('Kortz Center',P.kortz),child('Dr. Dre Contract',P.dre),child('Auto Shop',P.shop),child('Mission diagnostics',P.missions),auto_reload_row()} end
end
