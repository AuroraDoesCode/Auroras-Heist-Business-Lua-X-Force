 
return function(d)local s={enabled=false,phase='Off',saved={},next_tick=0,mode='Casino'}
    function s.busy() return s.enabled or next(s.saved)~=nil or s.local_saved~=nil end
    local launcher='fmmc_launcher'
    local min_global=4718592+3769
    local mission_id=4718592+139431
    local team_min=4718592+3776
    local role_base=4718592+196668+1+1  
    local bogdan_presence={ [0]=4718592+3838+1+14477, [1]=4718592+3838+1+26988+14477 }
    local survival_min=4718592+196664  
    local header_base=794989+5
    local root_base=794989+144215+1
    local function root(v) return v & 0xffffffff end
    local function current_id() return root(d.read_global(mission_id)) end
     
    local function casino_group(id)
        if id==0 or id==0xffffffff then return nil end
        for i=0,20 do
            if root(d.read_global(262145+6059+1+i))==id then return i<6 and 1 or i<13 and 2 or 3,i end
        end
    end
    local function same_job(id)
        return id==s.root or (s.mode=='Casino' and (s.casino_chain and s.casino_chain[id] or s.group~=nil and casino_group(id)==s.group)) or (s.mode=='Doomsday' and d.accept_root and d.accept_root(id))
    end
    local variation_index=20196+34
    local minimum_index=20196+15
     
    local fields={{min_global,1},{team_min,1}}
    local function phase(p)
        if s.phase~=p then s.phase=p; d.log(s.mode..' Solo: '..p) end
    end
    local function variation()
        if not d.active(launcher) then return nil end
        return math.tointeger(d.read_local(launcher,variation_index))
    end
    local function restore()
        if not d.online() or d.transition() then return false end
        local failures=0
        for i,e in pairs(s.saved) do
            local ok,err=pcall(function()
                local current=d.read_global(i)
                if e.written and (e.mask and (current&e.mask)==(e.forced&e.mask) and (current&e.mask)~=(e.original&e.mask) or not e.mask and current==e.forced and current~=e.original) then
                     
                    local active=d.controller()
                    local id=current_id()
                    local changed=(active and (type(active)~='string' or not s.root or not same_job(id))) or (d.active(launcher) and id~=0 and id~=0xffffffff and s.root and not same_job(id))
                    local header_matches=e.header_root and root(d.read_global(root_base+e.variation*14+1))==e.header_root
                    if header_matches or not e.header_root and not changed and (not active or not s.in_finale or i==min_global or e.bogdan or (i==survival_min or i==team_min or (s.mode=='Casino' and i>=role_base and i<role_base+4))) then
                        local target=e.mask and ((current&~e.mask)|(e.original&e.mask)) or e.original
                        d.write_global(i,target)
                        assert(d.read_global(i)==target,'Global restore mismatch')
                    end
                end
            end)
            if ok then s.saved[i]=nil else failures=failures+1; d.log(s.mode..' Solo restore global '..i..': '..tostring(err)) end
        end
        if s.local_saved then
            local ok,err=pcall(function()
                if s.local_written and s.variation and variation()==s.variation and d.read_local(launcher,20196+33)==63 and root(d.read_global(root_base+s.variation*14+1))==s.header_root and d.read_local(launcher,minimum_index)==1 and s.local_saved~=1 then
                    d.write_local(launcher,minimum_index,s.local_saved)
                    assert(d.read_local(launcher,minimum_index)==s.local_saved,'Launcher local restore mismatch')
                end
            end)
            if ok then s.local_saved=nil; s.local_written=nil else failures=failures+1; d.log(s.mode..' Solo restore local: '..tostring(err)) end
        end
        return failures==0
    end
    function s.stop(reason)
        s.enabled=false
        if next(s.saved) or s.local_saved~=nil then
            if not d.online() then
                s.saved={}; s.local_saved=nil; s.local_written=nil; phase('Off: session ended; saved state discarded')
            elseif restore() then phase('Off: '..reason)
            else phase('Restore pending: '..reason) end
        else phase('Off: '..reason) end
        s.next_tick=0
        s.missing_since=nil
    end
    function s.start(mode)
        local boards={Casino='gb_casino_heist_planning',Doomsday='gb_gang_ops_planning'}
        local board=boards[mode]
        assert(board or mode=='Apartment','Unknown solo mode')
        assert(not s.enabled,'Solo mode already enabled')
        assert(not next(s.saved) and s.local_saved==nil,'Previous restoration pending; stop or inspect first')
        local in_lobby=d.active(launcher)
        assert(d.online() and (not d.transition() or in_lobby),'Stable online session or existing launcher required')
        assert(board and d.active(board) or in_lobby,'Open the relevant planning board or matchmaking lobby first')
        assert(not d.controller(),'A mission is already running')
        s.mode=mode; s.enabled=true; s.variation=nil; s.root=nil; s.header=nil; s.header_root=nil; s.group=nil; s.in_finale=false; s.missing_since=nil; s.started=d.now(); s.next_tick=0; s.last_snapshot=nil; s.snapshot_at=0; s.snapshot_next=0; s.handoff_since=nil; s.casino_plan=nil; s.casino_plan_next=0; s.casino_plan_warning=nil; s.casino_chain={}; s.casino_exit=nil; s.casino_plan_locked=false; s.casino_plan_detail=nil; s.position_next=0; s.position_last=nil; s.position_warning=nil; s.identity_last=nil; s.spawn_pending=nil; s.identity_warning=nil
        if in_lobby then phase('Armed in existing '..mode..' lobby') else phase('Armed; launch the '..mode..' finale') end
    end
    local function hold(i,v)
        local current=d.read_global(i)
        if not s.saved[i] then s.saved[i]={original=current,forced=v} end
        if s.mode=='Casino' and i>=role_base and i<role_base+4 then s.saved[i].forced=v end
        if current~=v then s.saved[i].written=true; d.write_global(i,v); assert(d.read_global(i)==v,'Global readback mismatch') end
    end
    local function valid_lobby(v)
        if not v or v<0 or v>=1518 then return nil,'Invalid or uninitialised mission index' end
        if d.read_local(launcher,20196+33)~=63 then return nil,'Waiting for Rockstar mission header type 63' end
        if (d.read_global(header_base+v*95+82)&(1<<13))==0 then return nil,'Waiting for loaded mission header' end
        local id=root(d.read_global(root_base+v*14+1))
        if id==0 or id==0xffffffff then return nil,'Waiting for mission root' end
        if d.accept_root and not d.accept_root(id) or d.expected_root and root(d.expected_root())~=id then return nil,'Selected heist does not match lobby' end
        local group=s.mode=='Casino' and casino_group(id) or nil
        if s.mode=='Casino' and not group then return nil,'Waiting for Casino mission root' end
        if s.root and not same_job(id) then return nil,'Different mission selected',id end
        return id,group
    end
    local function snapshot(active,now,host,force)
        if not force and now<s.snapshot_next then return end
        s.snapshot_next=now+250
        local ok,detail=pcall(function()
            local r={ 'controller='..tostring(active),'host='..tostring(host),'root='..tostring(current_id()) }
            if s.mode=='Casino' then local g,k=casino_group(current_id()); r[#r+1]='approach='..tostring(g or s.group)..' rootSlot='..tostring(k)..' lobbyRoot='..tostring(s.header_root)
                r[#r+1]='originalApproach='..tostring(s.group)..' planSource='..tostring(s.casino_plan and s.casino_plan.source or '?')
                r[#r+1]='continuation='..tostring(d.read_global(2685155+46+4)&1)..' launcherError='..tostring(d.read_global(2686124+3930))..' liveApproach='..d.read_global(1973728)..' entryDisguise='..d.read_global(1973728+22)..' exitDisguise='..d.read_global(1973728+23)..' entrance='..d.read_global(1973728+19)..' exit='..d.read_global(1973728+20)
            end
            for _,f in ipairs({{'min',min_global},{'teams',4718592+3772},{'teamSlots',4718592+3773},{'teamMin',team_min},{'survivalMin',survival_min},{'roleFlag',4718592+14}}) do
                r[#r+1]=f[1]..'='..tostring(d.read_global(f[2]))
            end
            if d.active(launcher) then
                if s.mode~='Casino' and s.variation then r[#r+1]='headerMinimum='..tostring(d.read_global(header_base+s.variation*95+75))..' headerRoot='..tostring(s.header_root) end
                for _,f in ipairs({{'launcherState',20196+14},{'launcherRoot',20196+18},{'launcherMinimum',minimum_index},{'variation',variation_index},{'launcherType',20196+33}}) do
                    local good,v=pcall(d.read_local,launcher,f[2]); r[#r+1]=f[1]..'='..tostring(good and v or '?')
                end
            end
            if active=='fm_mission_controller' then
                for _,f in ipairs({{'phase',20412},{'flags1',20413},{'flags3',20415},{'flags4',20416},{'teamCount',20412+993},{'liveTeam0',20412+1004+1},{'initialTeam0',20412+1772+1},{'reasonTeam0',20412+2691+1},{'failureTeam0',20412+1689+1},{'initialPlayers',20412+1777},{'swipeRequired',20412+47},{'swipeCount',13595},{'swipeFlags',64655}}) do
                    local good,v=pcall(d.read_local,active,f[2]); r[#r+1]=f[1]..'='..tostring(good and v or '?')
                end
            end
            if d.bogdan_player then
                for t=0,1 do r[#r+1]=('bogdanTeam%d min=%d survival=%d required=%d'):format(t,d.read_global(team_min+t),d.read_global(survival_min+t),d.read_global(bogdan_presence[t])&1) end
            end
             
            for team=0,3 do
                local roles={}
                for role=0,3 do roles[#roles+1]=tostring(d.read_global(4718592+196668+1+team*5+1+role)) end
                r[#r+1]='team'..team..'Roles='..table.concat(roles,',')
            end
            if d.extra_snapshot then r[#r+1]=d.extra_snapshot() end
            return table.concat(r,' ')
        end)
        if ok and (force or detail~=s.last_snapshot or now>=s.snapshot_at) then
            s.last_snapshot=detail; s.snapshot_at=now+5000; d.log(s.mode..' Solo trace: '..detail)
        end
    end
     
     
    local function reject_identity(active,now,reason,candidate)
        if s.mode=='Casino' then
            local ok,detail=pcall(function()
                local live=current_id()
                local g,k=casino_group(live)
                local cg,ck=casino_group(candidate or live)
                return ('reason=%s armedRoot=%s armedApproach=%s liveRoot=%s liveApproachGroup=%s liveSlot=%s candidateRoot=%s candidateGroup=%s candidateSlot=%s controller=%s transition=%s inFinale=%s variation=%s headerRoot=%s'):format(reason,tostring(s.root),tostring(s.group),tostring(live),tostring(g),tostring(k),tostring(candidate or live),tostring(cg),tostring(ck),tostring(active),tostring(d.transition()),tostring(s.in_finale),tostring(s.variation),tostring(s.header_root))
            end)
            d.log('Casino Solo IDENTITY REJECTED: '..(ok and detail or tostring(detail)))
            local owned; if type(active)=='string' and d.host then local good,v=pcall(d.host,active); if good then owned=v end end
            snapshot(active,now,owned,true)
        end
        s.stop(reason)
    end
    local team_count_local={fm_mission_controller=20412+993,fm_mission_controller_2020=56504+1499,fm_mission_controller_v3=57250+1499}
    local function single_team(active)
        if d.read_global(4718592+3772)~=1 then return false end
        if s.mode~='Casino' and d.read_global(4718592+3773)~=1 then return false end
        if not active then return true end
        local index=team_count_local[active]
        if not index then return false end
        local ok,count=pcall(d.read_local,active,index)
         
        return ok and (count==0 or count==1)
    end
     
     
     
     
     
    local function continuation_cue()
        if d.transition() then return true end
        if (d.read_global(2685155+46+4)&1)~=0 then return true end  
        if d.cutscene then local ok,v=pcall(d.cutscene); return ok and v==true end
        return false
    end
    local function observe_casino_exit(active,id,now,owned)
        if s.mode~='Casino' or active~='fm_mission_controller' or owned~=true then return end
        local p=d.read_local(active,20412)
        if p~=12 then s.casino_exit=nil; return end
        if single_team(active) and d.read_local(active,20412+993)==1 and d.read_local(active,20412+1777)==1 and d.read_local(active,20412+1772+1)==1 then
            local e=s.casino_exit
            local cue=continuation_cue() or (e and e.root==id and e.cue) or false
            s.casino_exit={root=id,at=now,cue=cue}
        else s.casino_exit=nil end
    end
    local function recent_casino_exit(now)
        local e=s.casino_exit
        if s.mode~='Casino' or not e or now-e.at>=10000 then return nil end
        e.cue=e.cue or continuation_cue()
        return e.cue and e or nil
    end
    local function adopt_casino_root(v,id,now,active)
        local e=recent_casino_exit(now)
        if not e or (e.adopted and e.adopted~=id) or not v or not id or not casino_group(id) or not single_team(active) or d.read_global(4718592+3773)~=1 then return false end
        local live=current_id()
        local declared=root(d.read_local(launcher,20196+18))  
         
         
        if not (live==id and (declared==id or declared==0 or declared==e.root) or declared==id and (live==e.root or live==0 or live==0xffffffff)) then return false end
        if active and (active~='fm_mission_controller' or d.host(active)~=true or d.read_local(active,20412)>=9) then return false end
        s.casino_chain[id]=true; e.adopted=id
        d.log(('Casino Solo: verified continuation root %u -> %u (approach %s, variation %d)'):format(e.root,id,tostring(casino_group(id)),v))
        return true
    end
    local function defer_casino_identity(active,now,reason,candidate)
        if not recent_casino_exit(now) then return false end
        if active and (active~='fm_mission_controller' or not casino_group(current_id()) or d.host(active)~=true or d.read_local(active,20412)>=9) then return false end
        phase('Waiting for verified Casino continuation: '..reason..' ('..tostring(candidate)..')')
        snapshot(active,now,active and true or nil)
        return true
    end
    local function hold_survival(active)
        if not single_team(active) then return end
        local v=d.read_global(survival_min)
        if v>1 and v<=11 then
            d.log(s.mode..' Solo: correcting survival minimum '..v..' -> 1')
            hold(survival_min,1)
        end
    end
     
     
    local function hold_bogdan(active)
        if not d.bogdan_player or s.mode~='Doomsday' or not s.root or current_id()~=s.root or not d.accept_root(s.root) then return end
        if d.read_global(4718592+3772)~=2 or d.read_global(4718592+3773)~=2 then return end
        local pid,players=d.bogdan_player()
        if players and players>1 then
            for _,e in pairs(s.saved) do if e.bogdan and e.written then error("Bogdan solo team hold: another player joined; restoring") end end
        end
        if pid==nil then return end
        local team=d.read_global(1845347+1+pid*884+97+28)
        if active then
            if active~='fm_mission_controller' then return end
            local count=d.read_local(active,20412+993)
            if count==2 then
                local p=d.read_local(active,3284)
                if p<0 or p>=32 or p~=d.read_local(active,3285) or d.read_local(active,32785)~=32 or d.read_local(active,20412+1777)~=1 then return end
                team=d.read_local(active,32785+1+p*294+1)
            elseif count~=0 or d.read_local(active,20412)>=9 then return end
        end
        if team~=0 and team~=1 then return end
        local values={}
        for t=0,1 do
            local a,b=d.read_global(team_min+t),d.read_global(survival_min+t)
            if a<0 or a>32 or b<0 or b>32 then return end
            values[t]={a,b,d.read_global(bogdan_presence[t])}
        end
        local function patch(i,v,current,mask)
            local e=s.saved[i]
            if not e then e={original=current,forced=v,bogdan=true,mask=mask}; s.saved[i]=e end
            if not e.bogdan then return end
            e.forced=v
            if current~=v then
                e.written=true; d.write_global(i,v); assert(d.read_global(i)==v,'Bogdan team readback mismatch')
                d.log(('Doomsday Solo BOGDAN VERIFIED index=%d %d -> %d occupiedTeam=%d'):format(i,current,v,team))
            end
        end
        for t=0,1 do
            local a,b,f=table.unpack(values[t]); local occupied=t==team
            patch(team_min+t,occupied and 1 or 0,a)
            patch(survival_min+t,occupied and 1 or 0,b)
             
             
            local e=s.saved[bogdan_presence[t]]
            local target=occupied and ((f&1)|((e and e.written and e.original or 0)&1)) or 0
            patch(bogdan_presence[t],(f&~1)|target,f,1)
        end
    end
     
     
     
    local function hold_casino_roles(active)
        if s.mode~='Casino' or not s.group or not d.is_solo or not single_team(active) then return end
        if d.is_solo()~=true then return end
        if active and active~='fm_mission_controller' then return end
        local role
        if active then
            local p=d.read_local(active,3284)
            if d.read_local(active,32785)~=32 or p<0 or p>=32 or p~=d.read_local(active,3285) then return end
            local row=32785+1+p*294
            if d.read_local(active,row+1)~=0 or d.read_local(active,20412+1777)~=1 then return end
            role=d.read_local(active,row+168)
            if role<0 or role>3 then role=nil end
        end
        local values,total={},0
        for r=0,3 do
            local v=d.read_global(role_base+r)
            if v<0 or v>32 then return end
            values[r]=v;total=total+v
        end
         
         
        if not role and total<=1 then return end
        for r=0,3 do
            local v=values[r]
            local target=(role==r and math.min(v,1) or 0)
            if v>target then
                d.log(s.mode..' Solo: correcting role '..r..' minimum '..v..' -> '..target)
                hold(role_base+r,target)
            end
        end
    end
     
     
    local function capture_casino_plan(now)
        if s.mode~='Casino' or s.casino_plan_locked or s.in_finale or not d.casino_plan or now<s.casino_plan_next then return end
        s.casino_plan_next=now+250
        local ok,p,why=pcall(d.casino_plan)
        if not ok then why=tostring(p); p=nil end
        if ok and p and p.approach>=1 and p.approach<=3 and (not s.group or p.approach==s.group) and (p.approach~=2 or p.entry>=1 and p.entry<=4 and p.exit>=5 and p.exit<=8) then
            if s.casino_plan and s.casino_plan.approach==p.approach and s.casino_plan.entrance~=nil and s.casino_plan.exit_route~=nil and (p.entrance==nil or p.exit_route==nil) then return end
            local detail=('approach=%s entry=%s exitDisguise=%s entrance=%s exit=%s source=%s'):format(p.approach,p.entry,p.exit,tostring(p.entrance),tostring(p.exit_route),tostring(p.source))
            if detail~=s.casino_plan_detail then d.log('Casino Solo: captured plan '..detail); s.casino_plan_detail=detail end
            s.casino_plan=p
        elseif not s.casino_plan and why and s.casino_plan_warning~=why then
            d.log('Casino Solo: plan capture unavailable | '..tostring(why)); s.casino_plan_warning=why
        end
    end
    local function repair_casino_plan(active)
         
         
        if d.repair_plan~=true then return end
        if s.mode~='Casino' or not s.group or not d.is_solo or not single_team(active) or d.is_solo()~=true then return end
        if active and (active~='fm_mission_controller' or d.read_local(active,20412)>=9) then return end
        local p=s.casino_plan
        if not p or p.approach~=s.group then return end
        local id=current_id()
        local g=casino_group(id)
         
        if s.header_root and casino_group(s.header_root)~=s.group and not s.casino_chain[s.header_root] then return end
        if g and g~=s.group and not s.casino_chain[id] then return end
        local base=1973728
        local live,ent,ext,entry,exit=d.read_global(base),d.read_global(base+19),d.read_global(base+20),d.read_global(base+22),d.read_global(base+23)
        if live~=0 and live~=p.approach then return end
         
         
        local reset=live==0 and ent==0 and ext==0 and entry==0 and (exit==0 or exit==5)
        local function recover(offset,value)
            if value==nil then return end
            local i=base+offset; local old=d.read_global(i)
            if old~=value then
                d.write_global(i,value); assert(d.read_global(i)==value,'Casino plan readback mismatch')
                d.log(('Casino Solo: recovered plan field %d: %d -> %d'):format(offset,old,value))
            end
        end
        if live==0 then recover(0,p.approach) end
        if p.approach==2 then
            if entry<1 or entry>4 then recover(22,p.entry) end
            if reset or exit<5 or exit>8 then recover(23,p.exit) end
        end
        local entry_now=d.read_global(base+22)
        local valid_in=ent>=0 and ent<=10 and (p.approach==2 and ent==({1,2,9,0})[entry_now] or p.approach==1 and ent>=1 and ent<=8 or p.approach==3 and ent~=9)
        local valid_out=ext>=0 and ext<=8 and (p.approach==3 or ext~=0)
        if p.entrance~=nil and (p.approach~=2 or entry_now==p.entry) and (reset or not valid_in) then recover(19,p.entrance) end
        if p.exit_route~=nil and (reset or not valid_out) then recover(20,p.exit_route) end
    end
     
     
    local function observe_identity(now)
        if s.mode~='Casino' then return end
        local ok,err=pcall(function()
            local id=current_id()
            local active=d.controller()
            local v=variation()
            local declared=d.active(launcher) and root(d.read_local(launcher,20196+18)) or nil
            local header=v and v>=0 and v<1518 and root(d.read_global(root_base+v*14+1)) or nil
            local g,k=casino_group(id)
            local hg,hk
            if header then hg,hk=casino_group(header) end
            local cut=d.cutscene and d.cutscene()==true or false
            local phase=active=='fm_mission_controller' and d.read_local(active,20412) or nil
            local x={id=id,declared=declared,header=header,variation=v,active=tostring(active),cut=cut,phase=phase,group=g,slot=k,header_group=hg,header_slot=hk}
            local old=s.identity_last
            local function describe(a)
                if not a then return 'none' end
                local signed=a.id>=0x80000000 and a.id-0x100000000 or a.id
                return ('root=%u signed=%d group=%s slot=%s variation=%s launcherRoot=%s headerRoot=%s headerGroup=%s headerSlot=%s controller=%s phase=%s cutscene=%s'):format(a.id,signed,tostring(a.group),tostring(a.slot),tostring(a.variation),tostring(a.declared),tostring(a.header),tostring(a.header_group),tostring(a.header_slot),a.active,tostring(a.phase),tostring(a.cut))
            end
            local function coords(pos)
                if not pos then return 'unavailable' end
                return ('%.2f,%.2f,%.2f ped=%s'):format(pos.x,pos.y,pos.z,tostring(pos.ped))
            end
            local changed=not old or old.id~=x.id or old.declared~=x.declared or old.header~=x.header or old.variation~=x.variation or old.active~=x.active
            local cut_edge=old and old.cut~=x.cut
            local gameplay=active=='fm_mission_controller' and phase==9 and not cut
            local position
            if changed or cut_edge or (s.spawn_pending and gameplay) then
                if d.position then local good,p=pcall(d.position); if good then position=p end end
            end
            if changed then
                d.log('Casino Solo MISSION ID CHANGE | before '..describe(old)..' | after '..describe(x)..' | observed_xyz='..coords(position)..' | previous_xyz='..coords(s.position_last))
                s.spawn_pending=true
            end
            if cut_edge then
                d.log('Casino Solo CUTSCENE '..(cut and 'START' or 'END')..' | '..describe(x)..' | observed_xyz='..coords(position))
                s.spawn_pending=true
            end
            if s.spawn_pending and gameplay and id~=0 and id~=0xffffffff and position then
                d.log('Casino Solo SPAWN OBSERVED | '..describe(x)..' | xyz='..coords(position))
                s.spawn_pending=nil
            end
            s.identity_last=x
        end)
        if not ok and not s.identity_warning then s.identity_warning=true; d.log('Casino Solo identity diagnostics unavailable: '..tostring(err)) end
    end
     
     
    local function observe_position(now)
        if s.mode~='Casino' or not d.position or not s.root or now<s.position_next then return end
        s.position_next=now+250
        local ok,pos=pcall(d.position)
        if not ok or not pos then
            if not s.position_warning then d.log('Casino Solo position: native unavailable'); s.position_warning=true end
            return
        end
        local cut=false
        if d.cutscene then local good,v=pcall(d.cutscene); cut=good and v==true end
        local id=current_id()
        local old=s.position_last
        local function describe(v) return ('root=%u cutscene=%s at=%d ped=%s xyz=%.2f,%.2f,%.2f'):format(v.root,tostring(v.cut),v.at,tostring(v.ped),v.x,v.y,v.z) end
        pos.root=id; pos.cut=cut; pos.at=now
        local changed=old and (old.root~=id or old.cut~=cut or old.ped~=pos.ped)
        local jump=old and now-old.at<=1500 and ((old.x-pos.x)^2+(old.y-pos.y)^2+(old.z-pos.z)^2)>150^2
        if changed or jump then d.log('Casino Solo position transition: before '..describe(old)..' | after '..describe(pos)..' | abrupt='..tostring(jump==true))
        elseif not old then d.log('Casino Solo position initial: '..describe(pos)) end
        s.position_last=pos
    end
     
    local function hold_loot(active,id)
        if s.mode~='Casino' or not d.casino_loot_hold then return end
        local ok,err=pcall(d.casino_loot_hold,s,active,id,d.now())
        if not ok then
            if d.casino_loot_error then pcall(d.casino_loot_error,err) end
        end
    end
    local function hold_finale_minimum(active)
        if active then hold_loot(active,current_id()) end
        hold(min_global,1)
        if single_team(active) and d.read_global(team_min)>1 then hold(team_min,1) end
        hold_survival(active)
        hold_bogdan(active)
        hold_casino_roles(active)
        repair_casino_plan(active)
    end
    local function hold_launcher(v,id,group,active,scope)
        local header=header_base+v*95+75
        if s.variation~=v or s.header_root~=id or s.local_saved==nil then
            local original=d.read_global(header)
            local min=d.read_local(launcher,minimum_index)
            if original<1 or original>32 or min<1 or min>32 then phase('Waiting for valid launcher minimum'); return false end
            s.variation=v; s.root=s.root or id; s.group=s.group or group; s.header=header; s.header_root=id
            s.local_saved=min; s.local_written=nil
            if not s.saved[header] or s.saved[header].header_root~=id then s.saved[header]={original=original,forced=1,header_root=id,variation=v} end
            d.log(s.mode..' Solo: variation '..v..', root '..id..', initial launcher minimum '..min..', header minimum '..original)
        end
         
         
         
        local function patch_header()
            hold(header,1)
            if d.read_local(launcher,minimum_index)~=1 then
                s.local_written=true
                d.write_local(launcher,minimum_index,1)
                assert(d.read_local(launcher,minimum_index)==1,'Launcher minimum readback mismatch')
            end
        end
        if s.mode~='Casino' then patch_header() end
        if scope=='header' then return true end
        if not active then hold_loot(nil,id) end
        if s.in_finale then hold_finale_minimum(active)
        elseif scope=='overall' then
             
             
            local current=d.read_global(min_global)
            if current>=1 and current<=32 then hold(min_global,1); hold_bogdan(nil) end
        else
            for _,f in ipairs(fields) do
                if s.mode=='Casino' or f[1]==min_global or d.read_global(f[1])>1 then hold(f[1],f[2]) end
            end
            hold_survival()
            hold_casino_roles(nil)
            repair_casino_plan(nil)
        end
        if s.mode=='Casino' then patch_header() end
        return true
    end
    local function update(now)
        local transitioning=d.transition()
        observe_identity(now)
        if not d.online() then
            if transitioning then
                if s.variation then
                    s.handoff_since=s.handoff_since or now
                    if now-s.handoff_since>=90000 then
                        s.enabled=false; phase('Off: launch handoff stalled (90s); restoration deferred until online stable'); return
                    end
                end
                phase('Waiting for online handoff'); return
            end
            s.stop('session ended'); return
        end
        if not s.in_finale and now-s.started>=300000 then s.stop('launch timeout'); return end
        local active=d.controller()
        local v=variation()
        if not active then capture_casino_plan(now) end
        local pos_ok,pos_err=pcall(observe_position,now)
        if not pos_ok and not s.position_warning then s.position_warning=true; d.log(s.mode..' Solo position diagnostics failed: '..tostring(pos_err)) end
         
        if not active and transitioning and s.variation then
            s.handoff_since=s.handoff_since or now
            if now-s.handoff_since>=90000 then
                snapshot(nil,now,nil); s.stop('launch handoff stalled (90s); cancel or leave session normally'); return
            end
        else s.handoff_since=nil end
        if active then
            if type(active)~='string' then phase('Waiting for unique mission controller'); return end
            if not s.variation or not s.root then s.stop('unmatched mission started'); return end
            local id=current_id()
            if id==0 or id==0xffffffff then phase('Waiting for mission identity'); return end
            if not same_job(id) then
                local why,candidate
                if s.mode=='Casino' then local ignored; ignored,why,candidate=valid_lobby(v) end
                if why~='Different mission selected' or candidate~=id or not adopt_casino_root(v,id,now,active) then
                    if defer_casino_identity(active,now,'mission identity changed',id) then return end
                    reject_identity(active,now,'mission identity changed',id); return
                end
            end
            if not s.in_finale then capture_casino_plan(now); s.casino_plan_locked=true end
            s.in_finale=true; s.missing_since=nil
            local owned=d.host and d.host(active)
            snapshot(active,now,owned)
            if owned~=true then phase('Finale: waiting for verified host'); return end
            observe_casino_exit(active,id,now,owned)
             
             
            if v then
                local lid,group=valid_lobby(v)
                if lid then hold_launcher(v,lid,group,active) else hold_finale_minimum(active) end
            else
                s.local_saved=nil; s.local_written=nil; hold_finale_minimum(active)
            end
            phase('Holding solo minimum throughout finale')
            return
        end
        if v then
            local id,group,candidate=valid_lobby(v)
            if not id and group=='Different mission selected' and adopt_casino_root(v,candidate,now,nil) then id=candidate; group=casino_group(id) end
            if not id then
                if (group=='Different mission selected' or group=='Waiting for Casino mission root') and defer_casino_identity(nil,now,group,candidate) then return end
                if group=='Waiting for Casino mission root' and s.mode=='Casino' and s.casino_exit and now-s.casino_exit.at>=10000 then reject_identity(nil,now,'unverified Casino continuation expired',candidate); return end
                if group=='Different mission selected' or group=='Selected heist does not match lobby' then reject_identity(nil,now,group,candidate); return end
                if s.mode~='Casino' then snapshot(nil,now,nil) end
                phase(group); return
            end
            if s.root and not same_job(id) then reject_identity(nil,now,'mission identity changed',id); return end
             
            local teams=d.read_global(4718592+3772)
            local slots=d.read_global(4718592+3773)
            local scope
            if s.mode=='Casino' then
                if teams<1 or slots<1 then phase('Waiting for loaded team structure'); return end
                if teams~=1 or slots~=1 then
                    snapshot(nil,now,nil); s.stop('Multiple mission teams; solo role mapping not implemented'); return
                end
            else
                local live=current_id()
                if live~=0 and live~=0xffffffff and not same_job(live) and live~=id then
                    scope='header'  
                elseif teams~=1 or slots~=1 then
                    scope=live==id and 'overall' or 'header'
                end
            end
            if hold_launcher(v,id,group,nil,scope) then
                s.missing_since=nil
                snapshot(nil,now,nil)
                if scope then
                    local msg=(scope=='overall' and 'Holding lobby and overall minimum' or 'Holding verified lobby minimum')
                    if teams<1 or slots<1 then msg=msg..'; runtime team data not loaded'
                    elseif teams~=1 or slots~=1 then msg=msg..(d.bogdan_player and '; Bogdan team checks experimental; objectives not adapted' or '; multi-team objectives not adapted')
                    else msg=msg..'; runtime identity pending' end
                    phase(msg..' (variation '..v..')')
                else
                    phase(transitioning and 'Holding verified solo settings through transition' or 'Holding solo lobby settings; variation '..v)
                end
            end
            return
        end
        if s.variation then
            s.local_saved=nil; s.local_written=nil
            local id=current_id()
            if id~=0 and id~=0xffffffff and not same_job(id) then
                if defer_casino_identity(nil,now,'mission changed',id) then return end
                reject_identity(nil,now,'mission changed',id); return
            end
            s.missing_since=s.missing_since or now
             
             
            if transitioning and id~=0 and id~=0xffffffff and same_job(id) then hold(min_global,1); if single_team(nil) and d.read_global(team_min)>1 then hold(team_min,1) end; hold_survival(); hold_bogdan(nil); hold_casino_roles(nil); repair_casino_plan(nil) end
            snapshot(nil,now,nil)
            phase(s.in_finale and 'Finale controller absent; waiting for retry or exit' or 'Launcher closed; waiting for mission')
            if now-s.missing_since>=30000 then s.stop('mission or retry handoff expired') end
        elseif transitioning then phase('Waiting for identified launcher') end
    end
    function s.tick()
        local now=d.now()
        if now<s.next_tick then return end
        s.next_tick=now+(s.enabled and (s.mode=='Casino' and s.casino_exit and now-s.casino_exit.at<10000 and 0 or 50) or 500)
        if not s.enabled then
            if next(s.saved) or s.local_saved~=nil then
                if not d.online() then
                    if not d.transition() then s.stop('session ended') end
                elseif restore() then phase('Off: restored') end
            end
            return
        end
        local ok,err=pcall(update,now)
        if not ok then d.log(s.mode..' Solo error: '..tostring(err)); s.stop('API or readback failure') end
    end
    function s.status(mode)
        if mode and mode~=s.mode then return s.busy() and ('Unavailable: '..s.mode..' solo mode active or restoring') or 'Off' end
        return s.mode..' Solo: '..s.phase
    end
    return s
end
