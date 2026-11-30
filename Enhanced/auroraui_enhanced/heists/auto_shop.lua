 
local new_heist_preview = require("auroraui_enhanced.heists.preview_state")
return function(note)
    local h=new_heist_preview(note,'auto_shop','Auto Shop','Preview contract selection','Redraw Auto Shop planning board',
        {'Auto Shop Skip Cutscene','Mission Diagnostics','Refresh Status'},'Contract',{'None','The Union Depository','The Superdollar Deal','The Bank Contract','The ECU Job','The Prison Contract','The Agency Deal','The Lost Contract','The Data Contract'},false)

    local A=require('auroraui_enhanced.heists.runtime_api')
    local controller='fm_mission_controller_2020'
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
        assert(A.getstat('MPX_AUTO_SHOP_OWNED')>0,'Required heist property not owned')
    end
    local function batch(values)
        for _,v in ipairs(values) do A.setstat(v[1],type(v[2])=='function' and v[2]() or v[2]) end
    end
    local function redraw(name,index,required)
        if not A.active(name) then assert(not required,'Open the relevant planning board first'); return false end
        local hash=A.hash(name); A.local_read(hash,index); A.local_write(name,hash,index,2); return true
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
    h.prep='Apply contract and preps'; h.reset='Reset Auto Shop preps'
    h.live_actions[h.prep]=function() ready(false); local i=h.choice-2; assert(i>=0,'Select a contract'); batch({{'MPX_TUNER_CURRENT',i},{'MPX_TUNER_GEN_BS',i==1 and 4351 or 12543}}); redraw('tuner_planning',418,false); return 'Contract and preps updated' end
    function h.reset_planning() ready(false); A.setstat('MPX_TUNER_GEN_BS',12467); redraw('tuner_planning',418,false); return 'Preps reset' end
    planning('Apply selected contract',function() ready(false); A.setstat('MPX_TUNER_CURRENT',h.choice-2); redraw('tuner_planning',418,false); return 'Contract applied' end)
    planning('Read current contract',function() ready(false); local v=A.getstat('MPX_TUNER_CURRENT')+2; assert(h.choices[v],'Unknown contract'); h.choice=v; return h.choices[v] end)
    planning('Redraw planning board',function() ready(false); redraw('tuner_planning',418,true); return 'Board refreshed' end)

    action('Instant Finish',function() local v=A.getstat('MPX_TUNER_CURRENT'); assert(v>=0 and v<=7,'No selected contract'); write_mission({{56504+1,51338977},{56504+1776+1,101}}); return 'Finish requested; verify in game' end)
    action('Skip Cutscene',cutscene)

    local function contract_name(i) return h.choices[(math.tointeger(i) or -3)+2] or 'Unavailable' end
    action('Inspect active contract',function() ready(nil); local i=A.getstat('MPX_TUNER_CURRENT'); return 'Contract: '..contract_name(i)..' | Controller: '..(A.active(controller) and 'running' or 'inactive') end)
    local Payout=require('auroraui_enhanced.heists.auto_shop_payout')
    local payout=Payout.new(ready,contract_name,function(required)return redraw('tuner_planning',418,required)end,note)
    local amounts={'Choose amount'};for _,v in ipairs(Payout.amounts) do amounts[#amounts+1]='$'..v end
    h.add_field('payout_amount','Edit Take',amounts,1,true)
    h.add_field('payout_hold','Hold payout through finale',{'Off','On'},2,true)
    planning('Inspect Auto Shop payouts',payout.inspect)
    planning('Apply Auto Shop payout',function()return payout.apply(Payout.amounts[h.field_values.payout_amount-1],h.field_values.payout_hold==2)end)
    planning('Payout hold status',payout.status)
    planning('Stop payout hold and restore',function()return payout.stop('manual stop')end)
    planning('Restore Auto Shop payouts',payout.restore_all)
    h.tick=payout.tick;h.shutdown=payout.restore_all
    h.payout=payout

    return h
end
