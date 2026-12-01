-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function settings_rows() return {
        slider('Accent',state.accent,1,#accents,1,function(v) state.accent=v end,function(v) return ({'Aurora','Ocean','Rose','Violet','Midnight'})[v] end),
        slider('UI scale',state.scale,75,115,5,function(v) state.scale=v; state.dx=0; state.dy=0 end,function(v) return v..'%' end),
        {label='Animations',value=state.animations and 'On' or 'Off',change=function() state.animations=not state.animations end},
        slider('Report interval',business.interval,2,30,1,function(v) business.interval=v; business.next_refresh=0 end,function(v) return v..'s' end),
        {label='Business report filter',value='All properties; overview owned only',kind='info'},
        {label='Custom notifications',kind='toggle',value=state.notifications and 'On' or 'Off',change=function() state.notifications=not state.notifications; if not state.notifications then state.notice_queue={} end end},
        {label='Test notification',action=function() notice('Aurora notification preview','info') end},
        {label='Native textures',kind='toggle',value=state.sprites and 'On' or 'Off',change=function() state.sprites=not state.sprites; state.ui.sprite_failed=false; state.ui.profiles={};if not state.sprites then state.ui.release() end end},
        {label='Hide game HUD while open',kind='toggle',value=state.hide_game_hud and 'On' or 'Off',change=function() state.hide_game_hud=not state.hide_game_hud end},
        slider('Render quality',state.ui_quality,0,3,1,function(v) state.ui_quality=v; state.ui.profiles={} end,function(v) return ({'Adaptive','Smooth','Balanced','Compact'})[v+1] end),
        {label='Verbose debug logging',kind='toggle',value=state.debug_logging and 'On' or 'Off',change=function() state.debug_logging=not state.debug_logging end},
        child('Render diagnostics',function() local u=state.ui; local d=u.last or u.counts; return {
            info('Profile',u.budget.names[u.tier+1]),info('Sprites',d.sprites..' / 180'),info('Rectangles',d.rects..' / 220'),info('Text commands',d.text..' / 60'),info('Combined geometry',(d.rects+d.sprites)..' / 400'),
            info('Peak geometry',u.peaks.combined),info('Trace file',u.trace.enabled and 'Active' or 'Unavailable'),
            info('Textures',state.sprites and (u.sprite_failed and 'Fallback' or 'Enabled') or 'Disabled'),
            {label='Reset render estimates',action=function() u.profiles={};u.peaks={rects=0,sprites=0,text=0,combined=0} end}} end),
        child('Visual profiles',feature.parity.profiles),
        {label='Reset layout',action=reset_layout},
        {label='Unload script',action=request_unload},
    }
end
end
