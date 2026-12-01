-- AuroraUI Legacy business module; private business context.
return function(_ENV)
function action(label,fn)
    return {label=label,action=function()
        local ok,v=pcall(fn); if ok then if v then notice(v) end; M.next_refresh=0 else log(label..': '..tostring(v)); notice(label..' failed; see log','error') end
    end}
end
function switch(label,key,fn,interval)
    local r={label=label,kind='toggle',value=jobs[key] and 'On' or 'Off'}
    r.change=function()
        if jobs[key] then jobs[key]=nil; if key=='sale' then M.sale_seen=nil; M.sale_done=nil end; return end
        local ok,c,p=pcall(context); if not ok then notice(tostring(c),'error'); return end
        if not job_context or job_context.char~=c or job_context.pid~=p then jobs={}; job_context={char=c,pid=p} end
        jobs[key]={label=label,run=fn,interval=interval,next=0}
    end
    r.action=r.change; return r
end
function set_job(key,label,fn,interval,on)
    if not on then jobs[key]=nil; return end
    local c,p=context(); if not job_context or job_context.char~=c or job_context.pid~=p then jobs={}; job_context={char=c,pid=p} end
    jobs[key]={label=label,run=fn,interval=interval,next=0}
end
function stop_jobs()
    jobs={}; auto_restock={}; auto_character=nil; job_context=nil; full_seen={}; cfg.full_notice=false; M.sale_seen=nil; M.sale_done=nil; M.sale_due=nil
    local ok=restore_sales(); return ok and 'All automation stopped' or 'Automation stopped; some filters not restored'
end
M.stop=stop_jobs
function M.count() local n=0; for _ in pairs(jobs) do n=n+1 end; for _ in pairs(auto_restock) do n=n+1 end; return n end
function M.mct_status() return mct.status end
function cancel_mct()
    if mct.requested then read(invoke,0xC90D2DCACD56184C,'call_void','appArcadeBusinessHub') end
    mct={status='Ready'}
end
function M.mct_request()
    local c,p=context(); assert(active_script('appArcadeBusinessHub')==0,'Terminal already running or status unavailable')
    for _,app in ipairs({'appsecuroserv','appsmuggler','appbunkerbusiness','appbikerbusiness','appbusinesshub','appinternet','appimportexport','appcontacts','appfixersecurity','apphackerden','appbailoffice','appmpjoblistnew'}) do assert(active_script(app)==0,'Another app is open or status unavailable: '..app) end
    assert(not sale_active(),'Sale in progress')
    mct={requested=true,deadline=now()+10000,status='Loading',char=c,pid=p}
    set_visible(false)
end
function mct_tick(t)
    if not mct.requested and not mct.thread then return end
    local c,p=context(); assert(c==mct.char and p==mct.pid,'Terminal context changed')
    if mct.requested then
        assert(t<mct.deadline,'Terminal load timed out')
        invoke(0x6EB5F71AA68F2E8E,'call_void','appArcadeBusinessHub')
        if yes(invoke(0xE6CC9F3BA0FB9EF1,'call_bool','appArcadeBusinessHub')) then
            if global(1950557)~=0 then write_global(1950557,0) end
            local thread=invoke(0xE81651AD79516E48,'call_int','appArcadeBusinessHub',1424)
            invoke(0xC90D2DCACD56184C,'call_void','appArcadeBusinessHub')
            assert(integer(thread) and thread>0,'Terminal start failed')
            mct={thread=thread,grace=t+2000,status='Open',char=c,pid=p}; notice('Master Control Terminal opened')
        end
    elseif active_script('appArcadeBusinessHub')==0 and t>mct.grace then cancel_mct()
    elseif sale_active() then cancel_mct()
    elseif global(1970624)==-1 then write_global(1970624,0) end
end
function M.job_tick(t)
    if mct.requested or mct.thread then local ok,e=pcall(mct_tick,t); if not ok then cancel_mct(); log('MCT: '..tostring(e)); notice('Terminal unavailable','error') end end
    if not next(jobs) and not cfg.full_notice then return end
    if t<(M.next_job_check or 0) then return end; M.next_job_check=t+250
    local ok,c,p=pcall(context)
    if not ok or (job_context and (c~=job_context.char or p~=job_context.pid)) then stop_jobs(); return end
    if t>=M.next_refresh then M.refresh(t) end
    for key,j in pairs(jobs) do if t>=j.next then
        j.next=t+1000*j.interval(); local worked,result=pcall(j.run)
        if not worked then jobs[key]=nil; log(j.label..': '..tostring(result)); notice(j.label..' stopped','error')
        elseif result=='Stock full' and key:sub(1,5)=='fill:' then jobs[key]=nil; notice(j.label..': full') end
    end end
    if cfg.full_notice then for _,d in ipairs(M.entries) do
        local full=d.owned and d.value and d.cap and d.cap>0 and d.value>=d.cap and d.metric=='Stock'
        if full and not full_seen[d.name] then notice(d.name..' stock full') end; full_seen[d.name]=full or nil
    end end
end
function M.shutdown() stop_jobs(); cancel_mct() end
end
