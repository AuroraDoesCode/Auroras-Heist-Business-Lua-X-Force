-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
name='AuroraUI'
pages={'Overview','Player','Vehicles','Businesses','Cargo','Heists','Casino','Online','Settings','World','Extras','Find'}
state={visible=false,stop=false,page=1,selection=1,focus='sidebar',alpha=0,animations=true,accent=1,scale=100,dx=0,dy=0,notifications=true,debug_logging=false,notice_queue={}}
accents={{193,53,230},{55,174,218},{228,105,155},{166,102,220},{124,135,220}}
-- Preserve existing visual-profile indices 1..3 (Purple, Blue, Pink).
state.scale=105; state.sprites=true; state.hide_game_hud=true; state.ui_quality=0
state.ui={frame=0,dicts={},counts={rects=0,sprites=0,text=0},profiles={},peaks={rects=0,sprites=0,text=0,combined=0},tier=0,aspect=16/9}
state.ui.budget=require('auroraui_legacy.ui_render_budget')
state.ui.trace_factory=require('auroraui_legacy.ui_trace')
state.ui.root=project_root..'/auroraui_legacy/config'
state.ui.trace=state.ui.trace_factory.new(state.ui.root,g_logger and g_logger.log_info)
state.ui.themes={
 {top={10,8,18},panel={25,15,42},button={62,31,99},field={37,20,61},hover={105,48,158},border={106,53,157}},
 {top={10,18,23},panel={17,31,42},button={26,67,86},field={22,40,53},hover={44,103,130},border={44,108,137}},
 {top={24,12,20},panel={42,21,32},button={99,41,67},field={62,28,44},hover={150,57,89},border={141,64,94}},
 {top={14,8,23},panel={29,16,47},button={65,34,105},field={42,22,69},hover={100,54,158},border={105,68,148}},
 {top={8,10,18},panel={19,19,36},button={43,35,78},field={29,26,52},hover={75,57,118},border={76,82,136}}
}
gradient={{245,169,184},{91,206,250},{255,255,255},{245,169,184},{91,206,250},{91,206,250}}
previous,pad_previous={},{}
state.overview_scroll=3
state.report_scroll=1; state.business_section=nil; state.business_sub=nil
pad_active,pad_failed=false,false
key_guard={}
function clamp(v,a,b) return math.max(a,math.min(b,v)) end
unload_requested=false
function request_unload() unload_requested=true end
function log(s)
    local msg=tostring(s);if msg:lower():find('error',1,true) or msg:lower():find('failed',1,true) then state.ui.trace.event('LEGACY ERROR',msg) end
    if not state.debug_logging then return end
    g_logger.log_info('['..name..'] '..tostring(s))
end
function now()
    if g_os and type(g_os.time_ms)=='function' then
        local ok,v=pcall(g_os.time_ms)
        if ok and type(v)=='number' then return v end
    end
    return math.floor(os.clock()*1000)
end
function read(fn,...) if type(fn)=='function' then local ok,v=pcall(fn,...); if ok then return v end end end
function yes(v) return v==true or v==1 end
end
