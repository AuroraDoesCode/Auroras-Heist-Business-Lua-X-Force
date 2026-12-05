 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'casino','Diamond Casino','Apply & Complete Preps','Reset Casino Planning',
        {'Casino Skip Cutscene','Casino Mission Diagnostics','Refresh Status'},'Approach',{'Unselected','Silent & Sneaky','The Big Con','Aggressive'},true)
    h.add_field('vault','Vault Target',{'Money','Gold','Artwork','Diamonds'})
    h.add_field('gunman','Gunman',{'Unselected','Karl Abolaji','Gustavo Mota','Charlie Reed','Chester McCoy','Patrick McReary'})
    h.add_field('driver','Driver',{'Unselected','Karim Deniz','Taliana Martinez','Eddie Toh','Zach Nelson','Chester McCoy'})
    h.add_field('hacker','Hacker',{'Unselected','Rickie Lukens','Christian Feltz','Yohan Blair','Avi Schwartzman','Paige Harris'})
    h.add_field('last_approach','Last Approach', {'Unselected','Silent & Sneaky','The Big Con','Aggressive'})
    h.add_field('hard_approach','Hard Approach', {'Unselected','Silent & Sneaky','The Big Con','Aggressive'})

    local A=require('auroraui_enhanced.heists.runtime_api')
    local controller='fm_mission_controller'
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
        assert(A.getstat('MPX_ARCADE_OWNED')>0,'Required heist property not owned')
    end
    local function batch(values)
        for _,v in ipairs(values) do A.setstat(v[1],type(v[2])=='function' and v[2]() or v[2]) end
    end
     
     
    local function planning_ready()
        ready(nil)
        for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do
            assert(A.threads(n)==0,'Finish the active mission before editing Casino planning')
        end
    end
    local function close_board()
        planning_ready()
        local name='gb_casino_heist_planning'; assert(A.threads(name)==1,'Open the arcade planning board first')
        local hash=A.hash(name); assert(A.local_read(hash,219)==1,'Board is not in its normal active state'); A.local_write(name,hash,219,2)
        return 'Arcade board closed; reopen manually to read saved changes'
    end
    local function mission_hash(name)
        ready(nil); name=name or controller
        assert(A.active(name),'Mission controller inactive: '..name)
        local own,host,reason=A.host(name)
        assert(own~=nil,'Mission host unavailable: '..tostring(reason)); assert(own,'Mission hosted by player '..tostring(host))
        return A.hash(name)
    end
    local function write_mission(fields,name)
        name=name or controller; local hash=mission_hash(name); local values={}
        for i,f in ipairs(fields) do local v=A.local_read(hash,f[1]); values[i]=assert(math.tointeger(type(f[2])=='function' and f[2](v) or f[2]),'Invalid local value') end
        for i,f in ipairs(fields) do A.local_write(name,hash,f[1],values[i]) end
    end
    function h.refresh_mission()
        local status={controller=controller,checked=true}
        local ok,err=pcall(function()
            status.threads=assert(A.threads(controller),'Thread query unavailable')
            if status.threads>0 then status.owned,status.host,status.reason=A.host(controller,true) end
        end)
        if not ok then status.error=tostring(err) end
        h.mission_status=status; h.last=status.error and 'Controller status unavailable' or ('Controller threads: '..status.threads)
        note(h.title..': '..h.last); return ok,status
    end
    local function action(label,fn) h.actions[#h.actions+1]=label; h.live_actions[label]=fn end
    local function planning(label,fn) h.planning_actions=h.planning_actions or {}; h.planning_actions[#h.planning_actions+1]=label; h.live_actions[label]=fn end
    h.actions={}; action('Mission Diagnostics',h.refresh_mission)
    local function cutscene()
        ready(true); assert(A.active(controller),'Mission controller unavailable')
        assert(assert(A.binding('CUTSCENE','IS_CUTSCENE_PLAYING',CUTSCENE and CUTSCENE.IS_CUTSCENE_PLAYING))(),'No cutscene playing')
        assert(A.binding('CUTSCENE','STOP_CUTSCENE_IMMEDIATELY',CUTSCENE and CUTSCENE.STOP_CUTSCENE_IMMEDIATELY))()
        return 'Cutscene skip requested'
    end
    h.add_field('masks','Masks',{'Unselected','Geometric','Hunter','Oni Half Mask','Emoji','Ornate Skull','Lucky Fruit','Gorilla','Clown','Animal','Riot','Oni','Hockey'})
    h.add_field('loadout','Weapon Loadout',{'Loadout 1','Loadout 2'})
    h.add_field('getaway','Getaway Vehicle',{'Vehicle 1','Vehicle 2','Vehicle 3','Vehicle 4'})

    local selectors={{'choice','MPX_H3OPT_APPROACH'},{'vault','MPX_H3OPT_TARGET'},{'gunman','MPX_H3OPT_CREWWEAP'},{'driver','MPX_H3OPT_CREWDRIVER'},{'hacker','MPX_H3OPT_CREWHACKER'},{'last_approach','MPX_H3_LAST_APPROACH'},{'hard_approach','MPX_H3_HARD_APPROACH'},{'masks','MPX_H3OPT_MASKS'},{'loadout','MPX_H3OPT_WEAPS'},{'getaway','MPX_H3OPT_VEHS'}}
     
     
    local dirty,shown={},{}
    local trace=require('auroraui_enhanced.mission_trace')
    local function current(key) return key=='choice' and h.choice or h.field_values[key] end
    local function choices(key)
        if key=='choice' then return h.choices end
        for _,f in ipairs(h.fields) do if f.key==key then return f.items end end
    end
    local function assign(key,n)
        if key=='choice' then h.choice=n else h.field_values[key]=n end
        shown[key]=n; dirty[key]=nil
    end
    for _,v in ipairs(selectors) do shown[v[1]]=current(v[1]) end
    local function pending(key) return dirty[key] or current(key)~=shown[key] end
    function h.mark_planning_edit(key)
        for _,v in ipairs(selectors) do if v[1]==key then dirty[key]=true; return end end
        if key=='disruption' or key=='security_pass' then dirty[key]=true end
    end
    local function sync_selectors(preserve)
        for _,v in ipairs(selectors) do
            local key,stat=v[1],v[2]
            if not preserve or not pending(key) then
                local n=math.tointeger(A.getstat(stat)); n=n and n+1
                if n and choices(key)[n] then assign(key,n) end
            end
        end
        for _,v in ipairs({{'disruption','MPX_H3OPT_DISRUPTSHIP'},{'security_pass','MPX_H3OPT_KEYLEVELS'}}) do
            if not preserve or not pending(v[1]) then local n=math.tointeger(A.getstat(v[2])); n=n and n+1; if n and choices(v[1]) and choices(v[1])[n] then assign(v[1],n) end end
        end
    end
    local old_restore=h.restore
    function h.restore(index)
        if not old_restore(index) then return false end
        for _,v in ipairs(selectors) do dirty[v[1]]=true end
        dirty.disruption=true; dirty.security_pass=true; return true
    end
    local function target_row(require_board)
        local ok,row=pcall(function()
            local getter=A.binding and A.binding('PLAYER','PLAYER_ID',PLAYER and PLAYER.PLAYER_ID,true)
            local pid=getter and math.tointeger(getter())
            if not pid or pid<0 or pid>=32 or A.global_read(1978125)~=32 then return nil end
            if require_board and (A.threads('gb_casino_heist_planning')~=1 or A.global_read(1973762+4356)~=pid or A.local_read(A.hash('gb_casino_heist_planning'),219)~=1) then return nil end
            return 1978125+1+pid*68+18+7
        end)
        return ok and row or nil
    end
    local loot_trace=require('auroraui_enhanced.heists.casino_loot_trace')
    local loot_hold=require('auroraui_enhanced.heists.casino_loot_hold')(A,trace.event)
    local settings_hold=require('auroraui_enhanced.heists.casino_settings_hold')(A,trace.event)
    local function capture_loot_hold()
        local ok,err=pcall(loot_hold.capture)
        if not ok then loot_hold.stop('capture failed');trace.event('CASINO LOOT HOLD ERROR',tostring(err)) end
        local good,why=pcall(settings_hold.capture);if not good then settings_hold.stop('capture failed');trace.event('CASINO SETTINGS HOLD ERROR',tostring(why)) end
    end
    local function loot_values()
        local row=target_row(false)
        return (h.field_values.vault or 1)-1,loot_trace.read(A.getstat,'MPX_H3OPT_TARGET'),row and loot_trace.read(A.global_read,row),loot_trace.read(A.global_read,1973728+1)
    end
    local function loot_names(a,b,c,d)
        return ('selectedName=%s savedName=%s replicatedName=%s runtimeName=%s'):format(loot_trace.name(a),loot_trace.name(b),loot_trace.name(c),loot_trace.name(d))
    end
    local function inspect_loot()
        local a,b,c,d=loot_values()
        local ctx=loot_trace.context(A)
        local flags=loot_trace.flags(A,ctx)
        local msg=('selected=%s saved=%s replicated=%s runtime=%s board=%s | %s | controllerTarget=%s runtimeContext=%s'):format(loot_trace.raw(a),loot_trace.raw(b),loot_trace.raw(c),loot_trace.raw(d),loot_trace.raw(loot_trace.read(A.threads,'gb_casino_heist_planning')),loot_names(a,b,c,d),flags,ctx and (ctx.controller and 'controller' or 'launcher') or 'unverified/stale possible')
        msg=msg..' | '..loot_trace.launch_source(A)
        trace.event('CASINO LOOT',msg)
        if ctx and ctx.controller and ctx.phase==9 then trace.event('CASINO LOOT PROPS',('root=%u | %s'):format(ctx.root,loot_trace.props(A,ctx))) end
        return msg
    end
    local function refresh_after_write()
        sync_selectors(false)
        if h.solo_busy and h.solo_busy() then capture_loot_hold() end
        local row=target_row(true)
        if row then
            local v=A.getstat('MPX_H3OPT_TARGET')
            assert(math.tointeger(v) and v>=0 and v<=3,'Saved vault target out of range')
             
             
            if A.global_read(row)~=v then A.global_write(row,v); assert(A.global_read(row)==v,'Replicated target readback mismatch') end
            inspect_loot()
            return close_board()
        end
        inspect_loot()
        return A.threads('gb_casino_heist_planning')==0 and 'Board closed; reopen to verify saved selections' or 'Board reload not verified; close and reopen manually'
    end
    local function apply_draft()
        local writes={}
        for _,v in ipairs(selectors) do
            if pending(v[1]) then local n=current(v[1]); assert(choices(v[1])[n],'Invalid planning selection: '..v[1]); writes[#writes+1]={v[2],n-1} end
        end
        for _,v in ipairs({{'disruption','MPX_H3OPT_DISRUPTSHIP'},{'security_pass','MPX_H3OPT_KEYLEVELS'}}) do
            if pending(v[1]) then local n=current(v[1]); assert(choices(v[1])[n],'Invalid security selection'); writes[#writes+1]={v[2],n-1} end
        end
        batch(writes)
    end
    function h.enter_planning()
        local ok=pcall(function() ready(nil); sync_selectors(true) end)
        return ok
    end
    planning('Apply planning selections',function() planning_ready(); apply_draft(); return 'Selections applied; '..refresh_after_write() end)
    planning('Inspect vault target (read only)',function() ready(nil); return inspect_loot() end)
    planning('Unlock Additional Objectives',function() planning_ready();local slot=A.getstat('MPPLY_LAST_MP_CHAR');assert(slot==0 or slot==1,'Invalid character slot');local set=assert(STATS and STATS.SET_PACKED_STAT_BOOL,'Packed stat setter unavailable');local get=assert(STATS.GET_PACKED_STAT_BOOL,'Packed stat getter unavailable');assert(set(26969,true,slot)~=false,'Packed stat write rejected');local v=get(26969,slot);assert(v==true or v==1,'Packed stat readback mismatch');return 'Additional objectives applied' end)
    planning('Refresh planning selections (read only)',function() ready(nil); sync_selectors(false); inspect_loot(); return 'Planning selections read' end)

    h.live_actions[h.prep]=function()
        planning_ready()
         
         
        for _,v in ipairs(selectors) do
            if v[1]=='choice' or v[1]=='gunman' or v[1]=='driver' or v[1]=='hacker' then
                local n=pending(v[1]) and current(v[1])-1 or A.getstat(v[2])
                assert(math.tointeger(n) and n>=1 and n<#choices(v[1]),'Select '..v[1]..' before completing preps')
            end
        end
        apply_draft(); batch({
        {"MPX_H3OPT_BITSET0", -1},
        {"MPX_H3OPT_BITSET1", -1},
        {"MPX_H3OPT_ACCESSPOINTS", -1},
        {"MPX_H3OPT_POI", -1},
        {"MPX_H3OPT_BODYARMORLVL", 3},
        {"MPX_H3OPT_DISRUPTSHIP", pending('disruption') and current('disruption')-1 or 3},
        {"MPX_H3OPT_KEYLEVELS", pending('security_pass') and current('security_pass')-1 or 2},
        {"MPX_CAS_HEIST_FLOW", -1}
        }); return 'Planning and preps applied; '..refresh_after_write()
    end
    function h.reset_planning() planning_ready(); batch({{'MPX_H3OPT_APPROACH',0},{'MPX_H3OPT_TARGET',0},{'MPX_H3OPT_CREWWEAP',0},{'MPX_H3OPT_CREWDRIVER',0},{'MPX_H3OPT_CREWHACKER',0},{'MPX_H3_LAST_APPROACH',0},{'MPX_H3_HARD_APPROACH',0},{'MPX_H3OPT_MASKS',0},{'MPX_H3OPT_WEAPS',0},{'MPX_H3OPT_VEHS',0},{'MPX_H3OPT_BITSET0',0},{'MPX_H3OPT_BITSET1',0},{'MPX_H3OPT_ACCESSPOINTS',0},{'MPX_H3OPT_POI',0},{'MPX_H3OPT_BODYARMORLVL',0},{'MPX_H3OPT_DISRUPTSHIP',0},{'MPX_H3OPT_KEYLEVELS',0},{'MPX_CAS_HEIST_FLOW',0}}); return 'Planning reset; '..refresh_after_write() end

    h.cut_min=5; h.cut_max=500

    action('Instant Finish',function()  write_mission({{20412,12},{20412+1062,5},{20412+1740+1,80},{20412+2686,10000000},{29326+1,99999},{32785+1+68,99999}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)
    planning('Clear Casino cooldown',function() planning_ready(); batch({{'MPPLY_H3_COOLDOWN',0},{'MPX_H3_COMPLETEDPOSIX',0}}); return 'Cooldown updated' end)


    local backup=A.backups(); local ticks={}; local stops={}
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
    action('Skip Mission Objective',function() ready(true);  write_mission({{20412+2,function(v) return v|(1<<17) end}}); return 'Objective skip requested' end)
    action('Fail Current Mission',function() ready(true);  write_mission({{20412+1,function(v) return v|(1<<16)|(1<<20) end}}); return 'Mission failure requested' end)
    local choose_lives=option('team_lives','Team lives',{'1','2','3','5','10','25','50','100'},{1,2,3,5,10,25,50,100},3)
    action('Apply Team Lives',function() ready(true);  write_mission({{26838+1325+1,choose_lives()}}); return 'Team lives requested' end)
    action('Read Team Lives',function() ready(true);  return 'Team lives: '..A.local_read(mission_hash(),26838+1325+1) end)
    local vault_tools=require('auroraui_enhanced.heists.casino_vault')(A,require('auroraui_enhanced.mission_trace'),function(msg) h.last=msg end)
    ticks[#ticks+1]=vault_tools.tick
    stops[#stops+1]=vault_tools.shutdown
    local function solo_player_verified()
        local players=require('auroraui_enhanced.native_compat').read('NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS')
        if players==nil then
            local ok,v=pcall(require('auroraui_enhanced.native_registry').call,'NETWORK.NETWORK_GET_NUM_CONNECTED_PLAYERS')
            if ok then players=v end
        end
        return players==1,players
    end
     
     
    local function read_casino_plan()
        local getter=A.binding('PLAYER','PLAYER_ID',PLAYER and PLAYER.PLAYER_ID,true)
        if not getter then return nil,'PLAYER_ID unavailable' end
        local pid=math.tointeger(getter())
        local approach=math.tointeger(A.getstat('MPX_H3OPT_APPROACH'))
        if not pid or pid<0 or pid>=32 or not approach or approach<1 or approach>3 then return nil,'player or saved approach unverified' end
        local row=1978125+1+pid*68+18
        local gr=A.global_read
        local function plan(entry,exit,entrance,exit_route,source,complete)
            if approach==2 then
                if entry<1 or entry>4 or exit<5 or exit>8 then return end
            else entry,exit=0,5 end
             
            local valid_in=entrance>=0 and entrance<=10 and
                (approach==2 and entrance==({1,2,9,0})[entry] or approach==1 and entrance>=1 and entrance<=8 or approach==3 and entrance~=9)
            local valid_out=exit_route>=0 and exit_route<=8 and (approach==3 or exit_route~=0)
            if complete and not (valid_in and valid_out) then return end
            return {approach=approach,entry=entry,exit=exit,entrance=valid_in and entrance or nil,exit_route=valid_out and exit_route or nil,source=source}
        end
        local ra,ri,re,rn,rx=gr(row+4),gr(row+20),gr(row+21),gr(row+18),gr(row+19)
         
         
        local board=1973762
        local owner=gr(board+4356)
        if A.active('gb_casino_heist_planning') and owner==pid then
            local q=board+1497
            local p=plan(gr(q+1020),gr(q+1021),gr(q+1017),gr(q+1018),'owned planning board',true)
            if p then return p end
        end
        if gr(1978125)==32 and ra==approach then
            local p=plan(ri,re,rn,rx,'replicated player board')
            if p then return p end
        end
        return nil,('savedApproach=%d rowHeader=%s rowApproach=%s rowEntry=%s rowExitDisguise=%s rowEntrance=%s rowExit=%s boardOwner=%s pid=%d'):format(approach,tostring(gr(1978125)),tostring(ra),tostring(ri),tostring(re),tostring(rn),tostring(rx),tostring(owner),pid)
    end
    local function read_casino_position()
        local ok,ped=pcall(function()
            local fn=A.binding('PLAYER','PLAYER_PED_ID',PLAYER and PLAYER.PLAYER_PED_ID,true)
            return fn and fn()
        end)
        if not ok or type(ped)~='number' or ped<=0 then return end
        local function unpack_pos(v)
            if not v then return end
            local good,x,y,z=pcall(function() return v.x,v.y,v.z end)
            if good and type(x)=='number' and type(y)=='number' and type(z)=='number' and x==x and y==y and z==z and math.abs(x)<100000 and math.abs(y)<100000 and math.abs(z)<100000 then return {x=x,y=y,z=z,ped=ped} end
        end
        local fn=A.binding('ENTITY','GET_ENTITY_COORDS',ENTITY and ENTITY.GET_ENTITY_COORDS,true)
        if fn then local good,v=pcall(fn,ped,false); if good then local pos=unpack_pos(v); if pos then return pos end end end
        local good,v=pcall(require('auroraui_enhanced.native_registry').call,'ENTITY.GET_ENTITY_COORDS',ped,false)
        if good then return unpack_pos(v) end
    end
    local solo_serial=0
    local solo=require('auroraui_enhanced.heists.solo_runtime')({
        now=A.now,online=A.online,transition=A.transition,cutscene=function() local fn=A.binding('CUTSCENE','IS_CUTSCENE_PLAYING',CUTSCENE and CUTSCENE.IS_CUTSCENE_PLAYING,true); return fn and fn()==true end,is_solo=solo_player_verified,casino_plan=read_casino_plan,repair_plan=false,casino_loot_hold=function(s,active,id,now) loot_hold.tick(s,active,id,now); local good,why=pcall(settings_hold.tick,s,active,id,now);if not good then settings_hold.stop("readback/API failure");trace.event("CASINO SETTINGS HOLD ERROR",tostring(why)) end end,casino_loot_error=function(err) loot_hold.stop("readback/API failure");trace.event("CASINO LOOT HOLD ERROR",tostring(err)) end,position=read_casino_position,controller=function() local found; for _,n in ipairs({'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3'}) do local t=A.threads(n); if t==nil or t>1 or (t==1 and found) then return true end; if t==1 then found=n end end; return found end,host=A.host,
        extra_snapshot=function()
            local r={}
            for _,f in ipairs({{'NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS'},{'CUTSCENE','IS_CUTSCENE_PLAYING'}}) do
                local ok,v=pcall(function() if f[2]=='NETWORK_GET_NUM_CONNECTED_PLAYERS' then local _,count=solo_player_verified(); return count end; local n=A.binding(f[1],f[2],nil); if n then return n() end end)
                r[#r+1]=f[2]..'='..tostring(ok and v~=nil and tostring(v) or '?')
            end
            local ok,loot=pcall(function() local a,b,c,d=loot_values(); return ('savedTarget=%s rowTarget=%s liveTarget=%s | %s'):format(loot_trace.raw(b),loot_trace.raw(c),loot_trace.raw(d),loot_names(a,b,c,d)) end)
            if ok then r[#r+1]=loot end
            return table.concat(r,' ')
        end,
        active=A.active,read_global=A.global_read,write_global=A.global_write,read_local=function(n,i) return A.local_read(A.hash(n),i) end,write_local=function(n,i,v) return A.local_write(n,A.hash(n),i,v) end,log=function(msg) h.last=msg; require('auroraui_enhanced.mission_trace').event('SOLO LIFECYCLE',h.id..' | '..msg) end})
    h.solo_busy=solo.busy; h.solo_status=solo.status
    action('Arm Solo Launch',function() trace.event('CASINO SOLO ARM REQUEST','explicit user action'); assert(A.online(),'Online session required'); assert(A.getstat('MPX_ARCADE_OWNED')>0,'Required heist property not owned'); if h.claim_solo then h.claim_solo() end; solo.start('Casino'); solo_serial=solo_serial+1; capture_loot_hold(); solo.tick(); return solo.status() end)
    action('Stop Solo and Restore',function() loot_hold.stop('manual stop'); settings_hold.stop('manual stop'); solo.stop('manual restore'); return solo.status() end)
    action('Inspect Solo Launch',function() return solo.status() end)
    ticks[#ticks+1]=function(now) if solo.busy() then if solo.enabled and not solo.in_finale then local good,why=pcall(settings_hold.observe,now);if not good then settings_hold.stop("capture failure");trace.event("CASINO SETTINGS HOLD ERROR",tostring(why)) end end; solo.tick() end; if not solo.enabled then loot_hold.stop("solo lifecycle ended");settings_hold.stop("solo lifecycle ended") end end
     
     
    local passive_next,passive_last=0,nil
    ticks[#ticks+1]=function(now)
        if solo.busy() then passive_last=nil; return end
        if type(now)~='number' or now<passive_next then return end
        passive_next=now+500
        pcall(function()
            if not A.online() then passive_last=nil; return end
            local launch=A.threads('fmmc_launcher')==1
            local active=A.threads(controller)==1
            if not launch and not active then
                if passive_last then trace.event('CASINO PASSIVE END',passive_last); passive_last=nil end
                return
            end
            local root=A.global_read(4718592+139431)&0xffffffff
            local v,header,phase
            if launch then
                local hash=A.hash('fmmc_launcher')
                v=A.local_read(hash,20196+34)
                if v>=0 and v<1518 and A.local_read(hash,20196+33)==63 then
                    header=A.global_read(794989+144215+1+v*14+1)&0xffffffff
                end
            end
            local function known(id)
                if not id or id==0 or id==0xffffffff then return false end
                for i=0,20 do if (A.global_read(262145+6060+i)&0xffffffff)==id then return true end end
                return false
            end
            if not ((active and known(root)) or (launch and known(header))) then passive_last=nil; return end
            if active then phase=A.local_read(A.hash(controller),20412) end
            local key=('root=%u header=%s variation=%s controller=%s phase=%s'):format(root,tostring(header),tostring(v),tostring(active),tostring(phase))
            if key==passive_last then return end
            passive_last=key
            local pos=read_casino_position()
            trace.event('CASINO SOLO NOT ARMED',key..' | xyz='..(pos and ('%.2f,%.2f,%.2f'):format(pos.x,pos.y,pos.z) or 'unavailable'))
            inspect_loot()
        end)
    end
     
    local loot_next,loot_last,props_key=0,nil,nil
    ticks[#ticks+1]=function(now)
        if type(now)~='number' or now<loot_next then return end
        loot_next=now+1000
        pcall(function()
            if not A.online() then loot_last=nil;props_key=nil;return end
            local ctx=loot_trace.context(A)
            local board=A.threads('gb_casino_heist_planning')==1
            if not ctx and not board then loot_last=nil;props_key=nil;return end
            local a,b,c,d=loot_values()
            local flags,chosen=loot_trace.flags(A,ctx)
            local stage=ctx and ('root=%u phase=%s variation=%s'):format(ctx.root,tostring(ctx.phase),tostring(ctx.variation)) or 'board only'
            local msg=stage..' | '..loot_names(a,b,c,d)..' | controllerTarget='..flags..' | '..loot_trace.launch_source(A)
            if ctx and ctx.controller and chosen~=nil and b~=nil and chosen~=b then msg=msg..' | SAVED/CONTROLLER TARGET MISMATCH' end
            if msg~=loot_last then loot_last=msg;trace.event('CASINO LOOT CHANGE',msg) end
            if ctx and ctx.controller and ctx.phase==9 then
                local key=tostring(ctx.root)..':'..flags
                if key~=props_key then props_key=key;trace.event('CASINO LOOT PROPS',stage..' | '..loot_trace.props(A,ctx)) end
            else props_key=nil end
        end)
    end
    stops[#stops+1]=function() loot_hold.stop("unload"); settings_hold.stop("unload"); if solo.busy() then solo.stop('unload'); assert(not solo.busy(),'Solo restoration pending') end end

     
     
     
     
    local keycard_on=false; local keycard_auto=false; local keycard_optout=-1; local keycard_auto_next=0; local keycard_next=0; local keycard_root; local keycard_attempt; local keycard_last_trace
    local function keycard_log(tag,msg)
        require('auroraui_enhanced.mission_trace').event('CASINO KEYCARD '..tag,msg)
    end
    local function keycard_context(expected)
        ready(true)
        assert(not A.transition(),'Session transition in progress')
        assert(A.threads(controller)==1,'Exactly one classic controller required')
        assert(A.threads('fm_mission_controller_2020')==0 and A.threads('fm_mission_controller_v3')==0,'Ambiguous controller')
        local root=A.global_read(4718592+139431)&0xffffffff
        assert(root~=0 and root~=0xffffffff,'Mission root unavailable')
        if expected then assert(root==expected,'Casino mission changed')
        else
            local matched=false
            for i=0,20 do if (A.global_read(262145+6059+1+i)&0xffffffff)==root then matched=true; break end end
            assert(matched,'Not a mapped Casino finale')
        end
        local own=A.host(controller); assert(own==true,'Casino script host not verified')
        local verified,players=solo_player_verified()
        assert(verified,'Solo connected-player count not verified: '..tostring(players))
        local hash=A.hash(controller)
        assert(A.local_read(hash,20412)==9,'Finale is not in active gameplay')
        assert(A.local_read(hash,20412+993)==1,'Single mission team required')
        assert(A.local_read(hash,20412+1777)==1,'Initial mission player count is not one')
        assert(A.local_read(hash,32785)==32,'Unexpected participant array')
        local participant=A.local_read(hash,3284)
        assert(participant>=0 and participant<32 and participant==A.local_read(hash,3285),'Local participant unavailable')
        local row=32785+1+participant*294
        local team=A.local_read(hash,row+1)
        assert(team==0,'Unexpected solo team')
        return hash,root,row,team,participant
    end
    local function keycard_stop(reason)
        keycard_on=false; keycard_auto=false; keycard_root=nil; keycard_attempt=nil; keycard_last_trace=nil
        keycard_log('STOP',reason)
    end
    h.tool_toggles=h.tool_toggles or {}
    h.tool_toggles[#h.tool_toggles+1]={key='casino_solo_keycard',title='Solo Keycard Assist (exp.)',get=function() return keycard_on end,set=function(v)
        if v then
            local _,root=keycard_context(); keycard_auto=false; keycard_root=root; keycard_attempt=nil; keycard_last_trace=nil; keycard_next=0; keycard_on=true
            keycard_log('ARM','root='..root..'; waiting for normal swipe')
            return 'Solo keycard armed; use the reader and swipe normally'
        end
        keycard_optout=solo_serial; keycard_stop('manual'); return 'Solo keycard off'
    end}
     
     
    local function keycard_candidate(hash,row,team,participant,diagnose)
        local flags=A.local_read(hash,64655)
        local state=A.local_read(hash,row+143)
        local reader=A.local_read(hash,row+8)
        local nearby=A.local_read(hash,row+27)
        local result=A.local_read(hash,row+167)
        local completed=A.local_read(hash,row+26)
        local swipe_flags=A.local_read(hash,15620)
        local info=('reader=%d nearby=%d state=%d flags=%d swipeFlags=%d result=%d completed=%d'):format(reader,nearby,state,flags,swipe_flags,result,completed)
        local function report(reason)
            if diagnose and ((flags&1)~=0 or keycard_last_trace~=nil) then
                local msg=reason..' '..info
                if msg~=keycard_last_trace then keycard_log('STATE',msg); keycard_last_trace=msg end
                if (flags&1)==0 then keycard_last_trace=nil end
            end
            return nil,state
        end
        if (flags&7)~=1 or state~=7 then return report('not pending swipe') end
        if completed~=-1 then return report('completion pending') end
        if reader<0 or reader>=32 or nearby~=reader then return report('reader mismatch') end
        assert(A.local_read(hash,29326+1508)==32,'Unexpected interaction table')
        local kind=29326+1508+1+reader*5
        assert(A.local_read(hash,kind)==4,'Unexpected interaction team array')
        local interaction=A.local_read(hash,kind+1+team)
        local prop_flags=A.global_read(4980736+7128+1+reader*668+156)
        info=info..(' type=%d propFlags=%d side=%s'):format(interaction,prop_flags,(prop_flags&(1<<22))~=0 and 'A' or 'B')
        if interaction~=13 then return report('other interaction type') end
        if (prop_flags&(1<<20))==0 then return report('other interaction flags') end
         
        if (prop_flags&((1<<2)|(1<<1)|(1<<9)|(1<<10)|(1<<12)))~=0 then return report('alternate interaction handler') end
        local owner=A.local_read(hash,20412+1645+1+reader)
        info=info..(' owner=%d'):format(owner)
        if owner~=-1 and owner~=participant then return report('reader owned by another participant') end
        assert(A.local_read(hash,20412+46)==4 and A.local_read(hash,13594)==4 and A.local_read(hash,13585)==4,'Unexpected swipe arrays')
        local required=A.local_read(hash,20412+46+1+team)
        local timer=13585+1+team*2
        local start=A.local_read(hash,timer)
        local initialized=A.local_read(hash,timer+1)
        local counter=13594+1+team; local current=A.local_read(hash,counter)
        info=info..(' required=%d count=%d timer=%d initialized=%d'):format(required,current,start,initialized)
        if required~=2 then return report('not mapped dual-reader requirement') end
         
         
        local mask=1<<17
        if (swipe_flags&mask)~=mask or result~=0 then return report('swipe not locally pending') end
        if initialized~=1 then return report('timer not initialized') end
        if current<0 or current>=required then return report('counter already satisfied or invalid') end
        report('eligible')
        return {reader=reader,start=start,index=counter,current=current,required=required},state
    end
    ticks[#ticks+1]=function(now)
        if keycard_auto and (not solo.enabled or not solo.in_finale) then keycard_stop('solo lifecycle ended') end
        if not keycard_on and solo.enabled and solo.in_finale and solo_serial~=keycard_optout and now>=keycard_auto_next then
            keycard_auto_next=now+250
            local ok,_,root=pcall(keycard_context)
            if ok then
                keycard_on=true; keycard_auto=true; keycard_root=root; keycard_attempt=nil; keycard_last_trace=nil; keycard_next=0
                keycard_log('ARM','automatic solo lifecycle; root='..root)
            end
        end
        if not keycard_on or now<keycard_next then return end; keycard_next=now+50
        local ok,err=pcall(function()
            local hash,root,row,team,participant=keycard_context(keycard_root)
            local c,state=keycard_candidate(hash,row,team,participant,true)
            if not c then
                if state<7 or state==99 then keycard_attempt=nil end
                return
            end
            local token=c.reader..':'..c.start
            if keycard_attempt and keycard_attempt.token==token then
                if keycard_attempt.count>=3 or now-keycard_attempt.last<100 or now-keycard_attempt.first>700 then return end
            end
             
            local hash2,root2,row2,team2,part2=keycard_context(root)
            if hash2~=hash or root2~=root or row2~=row or team2~=team or part2~=participant then return end
            local again=keycard_candidate(hash2,row2,team2,part2,false)
            if not again or again.reader~=c.reader or again.start~=c.start or again.current~=c.current or again.required~=c.required then return end
            if not keycard_attempt or keycard_attempt.token~=token then keycard_attempt={token=token,count=0,first=now} end
            keycard_attempt.count=keycard_attempt.count+1; keycard_attempt.last=now
            A.local_write(controller,hash,c.index,c.required)
            local actual=A.local_read(hash,c.index)
            keycard_log('REQUEST',('root=%d reader=%d team=%d timer=%d count=%d->%d readback=%d attempt=%d'):format(root,c.reader,team,c.start,c.current,c.required,actual,keycard_attempt.count))
            assert(actual==c.required or actual==0,'Swipe counter readback mismatch')
            h.last='Solo swipe requested; game handles door and objective'
        end)
        if not ok then keycard_stop(tostring(err)); h.last='Solo keycard stopped: '..tostring(err) end
    end
    stops[#stops+1]=function() if keycard_on then keycard_stop('unload') end end

    h.add_field('disruption','Guard equipment',{'Elite','Pro','Unit','Rookie'},1,true)
    h.add_field('security_pass','Security pass',{'None','Level 1','Level 2'},1,true)
    shown.disruption=current('disruption'); shown.security_pass=current('security_pass')
    planning('Apply security selections',function() planning_ready(); for _,v in ipairs({{'disruption','MPX_H3OPT_DISRUPTSHIP'},{'security_pass','MPX_H3OPT_KEYLEVELS'}}) do if pending(v[1]) then A.setstat(v[2],current(v[1])-1); assign(v[1],current(v[1])) end end; return 'Security selections applied; reopen board' end)
    planning('Close arcade board (reopen)',close_board)
    planning('Match hard mode to approach',function() planning_ready(); local a=A.getstat('MPX_H3OPT_APPROACH'); assert(a>=1 and a<=3,'Select approach first'); A.setstat('MPX_H3_HARD_APPROACH',a); assign('hard_approach',a+1); return 'Hard approach updated' end)
    for _,spec in ipairs({{'Silent & Sneaky',1,3,127,1,262399},{'Big Con',2,3,799,0,913623},{'Aggressive',3,1,799,1,1835223}}) do
        planning(spec[1]..' Diamonds Preset',function() planning_ready(); for k,v in pairs({H3OPT_APPROACH=spec[2],H3_LAST_APPROACH=spec[3],H3OPT_TARGET=3,H3OPT_BITSET1=spec[4],H3OPT_DISRUPTSHIP=3,H3OPT_KEYLEVELS=2,H3_BOARD_DIALOGUE2=-1,H3OPT_CREWWEAP=4,H3OPT_CREWDRIVER=5,H3OPT_CREWHACKER=5,H3OPT_VEHS=2,H3OPT_WEAPS=spec[5],H3OPT_BITSET0=spec[6],H3OPT_MASKS=2}) do A.setstat('MPX_'..k,v) end; return 'Planning preset applied; '..refresh_after_write() end)
    end
    local fees={'CH_LESTER_CUT','HEIST3_PREPBOARD_GUNMEN_KARL_CUT','HEIST3_PREPBOARD_GUNMEN_GUSTAVO_CUT','HEIST3_PREPBOARD_GUNMEN_CHARLIE_CUT','HEIST3_PREPBOARD_GUNMEN_CHESTER_CUT','HEIST3_PREPBOARD_GUNMEN_PATRICK_CUT','HEIST3_DRIVERS_KARIM_CUT','HEIST3_DRIVERS_TALIANA_CUT','HEIST3_DRIVERS_EDDIE_CUT','HEIST3_DRIVERS_ZACH_CUT','HEIST3_DRIVERS_CHESTER_CUT','HEIST3_HACKERS_CHRISTIAN_CUT','HEIST3_HACKERS_YOHAN_CUT','HEIST3_HACKERS_AVI_CUT','HEIST3_HACKERS_RICKIE_CUT','HEIST3_HACKERS_PAIGE_CUT','HEIST3_FINALE_CLEAN_VEHICLE','HEIST3_FINALE_DECOY_GUNMAN'}
    planning('Remove AI crew cuts',function() planning_ready(); for _,n in ipairs(fees) do backup.write('ti',A.hash(n),0) end; return 'Crew cut changes applied' end)

    action('Complete Active Minigame',function()
        ready(true); local hash=mission_hash(); local fields={{189,0},{186,0},{201,7},{1314+135,3},{12239+24,7},{10567+2,8},{64655,5},{1588,2},{55028,function(v) return v|1 end},{56098,function(v) return v|1 end},{10233,function(v) return v|(1<<9)|(1<<18)|(1<<26)|(1<<28) end}}
        write_mission(fields); A.float_local(controller,hash,10527+11,1.0); return 'Classic minigame requested'
    end)

    action('Force Ready',function() ready(true);  mission_hash(); for i=0,3 do A.global_write(1978125+1+i*68+8+i,1) end; return 'Ready flags requested' end)
    local gunmen={'Karl Abolaji','Gustavo Mota','Charlie Reed','Chester McCoy','Patrick McReary'}
    local approaches={'Silent & Sneaky','Big Con','Aggressive'}
    local gunsets={{{'Micro SMG','Machine Pistol'},{'Micro SMG','Shotgun'},{'Shotgun','Revolver'}},{{'Rifle','Shotgun'},{'Rifle','Shotgun'},{'Rifle','Shotgun'}},{{'SMG','Shotgun'},{'Machine Pistol','Shotgun'},{'SMG','Shotgun'}},{{'MK II Shotgun','MK II Rifle'},{'MK II SMG','MK II Rifle'},{'MK II Shotgun','MK II Rifle'}},{{'Combat PDW','Rifle'},{'Shotgun','Rifle'},{'Shotgun','Combat MG'}}}
    local wl,wv={},{}; for g,sets in ipairs(gunsets) do for a,items in ipairs(sets) do for j,label in ipairs(items) do wl[#wl+1]=gunmen[g]..' / '..approaches[a]..' / '..label; wv[#wv+1]={g,a,j-1} end end end
    local weapon=option('named_weapon','Named weapon loadout',wl,wv)
    planning('Apply named weapon loadout',function() planning_ready(); local v=weapon(); assert(A.getstat('MPX_H3OPT_CREWWEAP')==v[1] and A.getstat('MPX_H3OPT_APPROACH')==v[2],'Choose matching gunman and approach first'); A.setstat('MPX_H3OPT_WEAPS',v[3]); assign('loadout',v[3]+1); return 'Weapon loadout applied' end)
    local drivers={'Karim Deniz','Taliana Martinez','Eddie Toh','Zach Nelson','Chester McCoy'}
    local cars={{'Issi Classic','Asbo','Kanjo','Sentinel Classic'},{'Retinue MK II','Drift Yosemite','Sugoi','Jugular'},{'Sultan Classic','Gauntlet Classic','Ellie','Komoda'},{'Manchez','Stryder','Defiler','Lectro'},{'Zhaba','Vagrant','Outlaw','Everon'}}
    local vl,vv={},{}; for d,items in ipairs(cars) do for j,label in ipairs(items) do vl[#vl+1]=drivers[d]..' / '..label; vv[#vv+1]={d,j-1} end end
    local car=option('named_car','Named getaway vehicle',vl,vv)
    planning('Apply named getaway vehicle',function() planning_ready(); local v=car(); assert(A.getstat('MPX_H3OPT_CREWDRIVER')==v[1],'Choose matching driver first'); A.setstat('MPX_H3OPT_VEHS',v[2]); assign('getaway',v[2]+1); return 'Getaway vehicle applied' end)

    planning(h.prep,h.live_actions[h.prep])

    h.locations={}; for _,v in ipairs({{'Videogeddon Arcade',1721,-1653,13.0,false,false},{'Diamond Casino Entrance',925,46,81.1,false,false},{'Casino Parking',900,-103,75.0,true,false}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() A.ready(nil); A.teleport(v[2],v[3],v[4],v[5],v[6]); return 'Teleport requested: '..v[1] end end
    for _,v in ipairs({{'Loading Bay',2554,-281.4,-64.7},{'Utility Room',2519.9,-255.3,-24.1},{'Elevator Shaft',2572.9,-253.4,-64.7},{'Cash Room',2520.800293,-286.952271,-58.723015},{'Basement',2514.624756,-278.059235,-70.722969},{'Mantrap',2434.303711,-240.453247,-70.806534},{'Vault',2488.3,-267.4,-70.6}}) do local label='Teleport: '..v[1]; h.locations[#h.locations+1]=label; h.live_actions[label]=function() ready(true); assert(A.active(controller),'Controller inactive'); A.teleport(v[2],v[3],v[4],false,false); return 'Teleport requested' end end
    for _,t in ipairs(vault_tools.toggles) do h.tool_toggles[#h.tool_toggles+1]=t end
    h.tool_toggles[#h.tool_toggles+1]={key='casino_loot_hold',title='Hold Selected Vault Loot (exp.)',get=function() return loot_hold.enabled end,set=function(v)
        loot_hold.enabled=v==true
        if not loot_hold.enabled then loot_hold.stop('toggle off');return 'Vault loot hold disabled' end
        if solo.enabled and not solo.in_finale then capture_loot_hold() end
        return 'Vault loot hold enabled for next armed launch'
    end}

    h.tool_toggles[#h.tool_toggles+1]={key='casino_settings_hold',title='Hold Finale Settings (exp.)',category=3,get=function() return settings_hold.enabled end,set=function(v)
        settings_hold.enabled=v==true
        if not settings_hold.enabled then settings_hold.stop('toggle off');return 'Finale settings hold disabled' end
        if solo.enabled and not solo.in_finale then local ok,e=pcall(settings_hold.capture);if not ok then settings_hold.stop('capture failed');trace.event('CASINO SETTINGS HOLD ERROR',tostring(e)) end end
        return 'Finale settings hold enabled for next armed launch'
    end}

    require('auroraui_enhanced.heists.cut_hold').install(h,A,ready,function(tag,msg) require('auroraui_enhanced.mission_trace').event(tag,msg) end)
    return h
end
