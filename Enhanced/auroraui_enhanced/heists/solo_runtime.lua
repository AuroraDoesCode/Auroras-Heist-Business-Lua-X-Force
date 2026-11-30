 
return function(d)local s={enabled=false,phase='Off',saved={},next_tick=0,mode='Casino'}
    function s.busy() return s.enabled or next(s.saved)~=nil or s.local_saved~=nil end
    local launcher='fmmc_launcher'
    local variation_index=20196+34
    local minimum_index=20196+15
    local fields={{4718592+3769,1},{4718592+3772,1},{4718592+3773,1},{4718592+3776,1},{4718592+196664,0}}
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
                if e.written and current==e.forced and current~=e.original then d.write_global(i,e.original) end
            end)
            if ok then s.saved[i]=nil else failures=failures+1; d.log(s.mode..' Solo restore global '..i..': '..tostring(err)) end
        end
        if s.local_saved then
            local ok,err=pcall(function()
                if s.local_written and s.variation and variation()==s.variation and d.read_local(launcher,minimum_index)==1 and s.local_saved~=1 then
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
        local board=assert(boards[mode],'Unknown solo mode')
        assert(not s.enabled,'Solo mode already enabled')
        assert(not next(s.saved) and s.local_saved==nil,'Previous restoration pending; stop or inspect first')
        assert(d.online() and not d.transition(),'Stable online session required')
        assert(d.active(board),'Open the '..mode..' planning board first')
        local in_lobby=d.active(launcher)
        assert(not d.controller(),'A mission is already running')
        s.mode=mode; s.enabled=true; s.variation=nil; s.missing_since=nil; s.started=d.now(); s.next_tick=0
        if in_lobby then phase('Armed in existing '..mode..' lobby') else phase('Armed; launch the '..mode..' finale') end
    end
    local function hold(i,v)
        local current=d.read_global(i)
        if not s.saved[i] then s.saved[i]={original=current,forced=v} end
        if current~=v then s.saved[i].written=true; d.write_global(i,v) end
    end
    local function update(now)
        if not d.online() then s.stop('session ended'); return end
        if now-s.started>=300000 then s.stop('five-minute timeout'); return end
        if d.transition() then phase('Waiting for session transition'); return end
        local v=variation()
        if d.controller() and (not v or v<=0) then s.local_saved=nil; s.local_written=nil; s.stop('mission controller started'); return end
        if not v or v<=0 then
            if s.variation then
                s.local_saved=nil; s.local_written=nil
                s.missing_since=s.missing_since or now
                phase('Launcher closed; waiting for mission')
                if now-s.missing_since>=10000 then s.stop('launcher closed without mission controller') end
            end
            return
        end
        if s.missing_since then s.stop('launcher restarted; re-arm from board'); return end
        if s.variation and s.variation~=v then s.stop('mission variation changed'); return end
        assert(v<=((0x7fffffff-794989-4-1-75)//95),'Invalid mission variation index')
        local header=794989+4+1+v*95+75
        if not s.variation then
            local original=d.read_global(header)
            assert(original>=1 and original<=32,'Mission header minimum players outside expected range: '..tostring(original))
            local min=d.read_local(launcher,minimum_index)
            assert(min>=1 and min<=32,'Launcher minimum players outside expected range: '..tostring(min))
            s.variation=v; s.local_saved=min
            s.saved[header]={original=original,forced=1}
            for _,f in ipairs(fields) do s.saved[f[1]]={original=d.read_global(f[1]),forced=f[2]} end
            d.log(s.mode..' Solo: variation '..v..', initial launcher minimum '..min..', header minimum '..original)
        end
        for _,f in ipairs(fields) do hold(f[1],f[2]) end
        hold(header,1)
        if d.read_local(launcher,minimum_index)~=1 then
            s.local_written=true
            d.write_local(launcher,minimum_index,1)
            assert(d.read_local(launcher,minimum_index)==1,'Launcher minimum readback mismatch')
        end
        phase('Holding solo lobby settings; variation '..v)
    end
    function s.tick()
        local now=d.now()
        if now<s.next_tick then return end
        s.next_tick=now+500
        if not s.enabled then
            if next(s.saved) or s.local_saved~=nil then
                if not d.online() then s.stop('session ended')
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
