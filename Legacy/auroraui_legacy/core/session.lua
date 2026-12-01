-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function set_visible(v) state.ui.trace.event(v and 'MENU OPEN' or 'MENU CLOSE',pages[state.page]); state.visible=v; state.ui.popup=nil;state.ui.repeat_nav=nil;state.mouse_ready=false; state.drag=nil; if not v then state.mouse_x=nil; state.mouse_y=nil end end
feature = nil
function page(i) state.page=(i-1)%#pages+1; state.ui.trace.event('PAGE',pages[state.page]);state.ui.popup=nil;state.selection=1; state.business_detail=nil; state.sub_stack={}; state.overview_tools=nil; state.overview_return=nil; state.overview_scroll=3; state.report_scroll=1; state.business_section=nil; state.business_sub=nil; state.report_parent=nil; if feature then feature.stack={}; feature.scroll=1 end end
function reset_layout() state.scale=105; state.dx=0; state.dy=0; notice('Layout reset') end
end
