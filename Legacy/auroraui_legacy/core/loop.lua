-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
-- v1.0 unload pattern: callbacks request shutdown; main thread performs it.
function setup()
    g_gui.add_submenu('Lua Options',name); g_util.yield()
    g_gui.add_button(name,'Unload Script',request_unload); g_util.yield()
    g_gui.add_toggle(name,'Debug Logging',state.debug_logging,'Enable AuroraUI diagnostic and error logging.',function(enabled)
        state.debug_logging=enabled==true or enabled==1
        if state.debug_logging then log('Debug logging enabled') end
    end); g_util.yield()
    g_gui.add_toggle(name,'Native textures',state.sprites,'Disable before opening AuroraUI if Legacy native sprites are unstable.',function(enabled)
        state.sprites=yes(enabled);state.ui.sprite_failed=false;state.ui.profiles={};if not state.sprites then state.ui.release() end
    end);g_util.yield()
end

function run()
setup_ok,setup_err=pcall(setup)
if not setup_ok then log('Native menu setup failed: '..tostring(setup_err)) end
log('Legacy UI ready; press F7.')
last=now()
while true do
    if unload_requested then
        unload_requested=false
        log("Unload [1/5]: stopping overlay")
        state.stop=true
        set_visible(false)
        state.alpha=0; state.notice_queue={}; business.entries={}; state.ui.save_config(true); state.ui.release(); state.ui.trace.event('UNLOAD','Legacy Native HUD')
        previous={}; pad_previous={}; key_guard={}
        log("Unload [2/5]: player cleanup")
        if player_module and player_module.shutdown then
            local ok,err=pcall(player_module.shutdown)
            if not ok then log('Player cleanup: '..tostring(err)) end
        end
        log("Unload [3/5]: business cleanup")
        local ok,err=pcall(business.shutdown); if not ok then log('Business cleanup: '..tostring(err)) end
        log("Unload [4/5]: feature cleanup")
        feature_shutdown()
        log('Unload [5/5]: calling unregister on main loop')
        -- Called on the main script thread, never from a menu callback.
        g_lua.unregister()
    elseif not state.stop then
        local u=state.ui;u.frame=u.frame+1;u.counts={rects=0,sprites=0,text=0};u.corners=0
        local aspect=read(GRAPHICS and GRAPHICS.GET_ASPECT_RATIO,false);if type(aspect)=='number' and aspect>=1 and aspect<=4 then u.aspect=aspect end
        if state.visible and not yes(read(g_gui and g_gui.is_menu_opened)) then local ok,e=u.trace.guard('capture',capture_gameplay);if not ok then set_visible(false);notice('Input capture unavailable','error') end end
        if state.visible then u.trace.sample(pages[state.page]..' / '..(feature.stack[#feature.stack] and feature.stack[#feature.stack].label or 'root'),state.debug_logging);u.trace.stage('INPUT BEGIN') end
        local good,e=u.trace.guard('input',input); if not good then log('Input error: '..tostring(e)); set_visible(false); state.stop=true end
        u.trace.stage('INPUT END')
        local t=now(); if not state.stop and not unload_requested then feature_tick(t); business.auto_guard(); business.auto_tick(t); business.job_tick(t) end; if state.visible and report_page_active() and not state.stop and not unload_requested then business.tick(t) end
        local dt=math.max(0,math.min(100,t-last)); last=t
        if state.animations then state.alpha=math.max(0,math.min(1,state.alpha+(state.visible and 1 or -1)*dt/150)) else state.alpha=state.visible and 1 or 0 end
        if feature.gauge and not state.visible and state.alpha==0 and not state.stop and not yes(read(g_gui.is_menu_opened)) then
            local ok,v=pcall(current_vehicle,false)
            if ok and read(VEHICLE.GET_PED_IN_VEHICLE_SEAT,v,-1,false)==read(PLAYER.PLAYER_PED_ID) then
                local speed=read(ENTITY.GET_ENTITY_SPEED,v)
                if type(speed)=='number' then
                    local alpha,scale,dx,dy=state.alpha,state.scale,state.dx,state.dy; state.alpha,state.scale,state.dx,state.dy=1,100,0,0
                    pcall(function()
                        local factor=({2.236936,3.6,1})[feature.unit]; local current=math.max(0,speed)*factor
                        if feature.gauge_vehicle~=v then local m=read(VEHICLE.GET_VEHICLE_ESTIMATED_MAX_SPEED,v); feature.gauge_max=type(m)=='number' and m>0 and m or 60; feature.gauge_vehicle=v end
                        local step=feature.unit==3 and 10 or 20; local maximum=math.max(step,math.ceil(feature.gauge_max*factor/step)*step); local ratio=clamp(current/maximum,0,1)
                        local x,y=table.unpack(({{.86,.77},{.14,.72},{.86,.24}})[feature.gauge_position]); local k=feature.gauge_scale/100; local rx,ry=.062*k,.062*(16/9)*k; local w=.158*k
                        round(x-w/2,y-.127*k,w,.254*k,12,11,19,feature.gauge_opacity,.009*k)
                        for i=0,24 do local t=i/24; local angle=math.rad(135+270*t); local r,g,b=75,72,87; if t<=ratio and speed>.05 then if t>=.85 then r,g,b=242,87,104 else r,g,b=163,114,239 end end; local size=(i%6==0 and .0042 or .0026)*k; raw_rect(x+math.cos(angle)*rx,y+math.sin(angle)*ry,size,size*16/9,r,g,b,255) end
                        text(x,y-.070*k,'SPEED',.28*k,172,169,190,true); text(x,y-.033*k,string.format('%03d',math.floor(current+.5)),.68*k,245,243,255,true); text(x,y+.032*k,({'MPH','KM/H','M/S'})[feature.unit],.30*k,184,146,255,true); text(x,y+.072*k,'0  /  '..maximum,.25*k,180,178,190,true)
                    end); state.alpha,state.scale,state.dx,state.dy=alpha,scale,dx,dy
                end
            else feature.gauge_vehicle=nil end
        end
        if state.alpha>0 and not state.stop and not unload_requested then
            local key=pages[state.page]..':'..(feature.stack[#feature.stack] and feature.stack[#feature.stack].label or state.business_sub or state.business_detail or 'root')..(u.popup and ':popup' or '')
            local profile=u.profiles[key] or u.budget.new();u.profiles[key]=profile
            u.tier=state.ui_quality==0 and profile.tier or state.ui_quality-1
            local rendered,why=u.trace.guard('render '..key,render); if not rendered then log('Render error: '..tostring(why)); set_visible(false); state.stop=true end
            u.observed_profile=state.ui_quality==0 and profile or nil
        end
        if not state.stop and not unload_requested and #state.notice_queue>0 then
            local good,e=pcall(state.render_notices,t)
            if not good then state.notice_queue={}; state.notifications=false; log('Custom notifications disabled: '..tostring(e)) end
        end
        if u.observed_profile then u.budget.observe(u.observed_profile,u.counts,u.tier,0);u.observed_profile=nil end
        u.last=u.counts;u.peaks=u.budget.peaks(u.peaks,u.counts);u.save_config(false)
        u.trace.finish(('rects=%d sprites=%d text=%d tier=%d'):format(u.counts.rects,u.counts.sprites,u.counts.text,u.tier))
    end
    g_util.yield()
end
end
end
