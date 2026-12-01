-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function rows()
    if state.page==12 then return state.ui.find_rows() end
    if overview_root() then return overview_rows() end
    if state.business_sub and state.business_sub~='goods' and state.business_sub~='salvage' and (state.page==1 or state.page==4 or state.page==5) then return business.controls(state.business_sub) end
    if state.page==1 and state.overview_tools then return {
        {label='Back to overview',action=leave_overview_child},
        {label='Refresh all reports',action=function() business.refresh(now()); notice(business.status) end},
        slider('Refresh interval',business.interval,2,30,1,function(v) business.interval=v; business.next_refresh=0 end,function(v) return v..'s' end),
        {label='All business controls',kind='submenu',action=function() state.business_sub='shared'; state.sub_stack={{selection=state.selection,scroll=state.report_scroll}}; state.selection=1; state.report_scroll=1 end},
        {label='Active automation',value=tostring(business.count()),kind='info'},
        {label='Controller',value='LB + RB',kind='info'},
        {label='Mouse',value='Click / wheel / drag',kind='info'},
        {label='Keyboard',value='Arrows / Enter / Back / F10 Find',kind='info'},
    } end
    if state.page==1 or state.page==4 or state.page==5 then
        if state.business_detail then return business.detail() end
        return business.rows(state.page==5)
    elseif state.page==9 and #feature.stack>0 then return feature_rows()
    elseif state.page==9 then return settings_rows() elseif feature.is_page() then return feature_rows() end
    return {}
end
end
