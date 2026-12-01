-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function set_slider(s,v)
    local step=s.step or 1
    v=s.min+math.floor((v-s.min)/step+.5)*step
    s.set(math.max(s.min,math.min(s.max,v)))
end
-- Enhanced row geometry: seven bands, adjacent submenu tiles share a band.
function content_bands(list)
    local bands,pos={},{}
    local compact=state.page==2 or state.page==3 or state.page==6 or state.page==7 or state.page==8 or state.page==9 or state.page==10 or state.page==11
    local i=1
    while i<=#list do
        local pair=compact and list[i].kind=='submenu'
        local band={i,compact=pair and true or false}
        if pair and list[i+1] and list[i+1].kind=='submenu' then band[2]=i+1 end
        bands[#bands+1]=band
        for col,index in ipairs(band) do pos[index]={band=#bands,col=col} end
        i=i+#band
    end
    return bands,pos
end
function content_cell(bands,pos,i,offset)
    local p=pos[i]; local compact=bands[p.band].compact
    local w=compact and .237 or .482
    return .338+(p.col-1)*.245,.311+(p.band-offset)*.064,w,.057,compact
end
function content_step(list,direction)
    local bands,pos=content_bands(list); local p=pos[state.selection]
    if not p then return state.selection end
    local b=p.band+direction
    if not bands[b] then return state.selection end
    return bands[b][p.col] or bands[b][1]
end
function content_adjacent(list,direction)
    local bands,pos=content_bands(list); local p=pos[state.selection]
    return p and bands[p.band][p.col+direction]
end
function report_page_active() return state.page==1 or state.page==4 or state.page==5 end
function report_first() return feature.is_page() and feature.scroll or (report_page_active() and state.report_scroll or 1) end
function sync_selection(list)
    state.selection=clamp(state.selection,1,math.max(1,#list))
    if feature.is_page() then
        local bands,pos=content_bands(list); local p=pos[state.selection]; local band=p and p.band or 1
        feature.scroll=clamp(feature.scroll,1,math.max(1,#bands-6)); if band<feature.scroll then feature.scroll=band elseif band>feature.scroll+6 then feature.scroll=band-6 end
    end
    if report_page_active() and not overview_root() then
        local bands,pos=content_bands(list); local p=pos[state.selection]; local band=p and p.band or 1
        state.report_scroll=clamp(state.report_scroll,1,math.max(1,#bands-6)); if band<state.report_scroll then state.report_scroll=band elseif band>state.report_scroll+6 then state.report_scroll=band-6 end
    end
    if not overview_root() then return end
    local max_scroll=3+2*math.max(0,math.ceil((#list-2)/2)-3)
    local offset=clamp(3+2*math.floor(math.max(0,state.overview_scroll-3)/2),3,max_scroll)
    local sel=state.selection
    if sel>=3 then
        if sel<offset then offset=3+2*math.floor((sel-3)/2) end
        if sel>=offset+6 then offset=3+2*math.floor((sel-3)/2)-4 end
    end
    state.overview_scroll=clamp(offset,3,max_scroll)
end
function card_geometry(i)
    local n=i-state.overview_scroll
    return .338+(n%2)*.241,.386+math.floor(n/2)*.114,.241,.114
end
function back()
    if state.ui.popup then state.ui.popup=nil;return end
    if state.business_sub then local p=state.sub_stack and table.remove(state.sub_stack) or {}; state.business_sub=p.key; state.selection=p.selection or 1; state.report_scroll=p.scroll or 1
    elseif state.page==1 and (state.business_detail or state.overview_tools) then leave_overview_child()
    elseif state.business_detail then local p=state.report_parent or {}; state.business_detail=nil; state.selection=p.selection or 1; state.report_scroll=p.scroll or 1; state.report_parent=nil
    elseif state.business_section then local p=state.section_parent or {}; state.business_section=nil; state.selection=p.selection or 1; state.report_scroll=p.scroll or 1; state.section_parent=nil
    elseif feature.is_page() and feature_back() then return
    elseif state.focus=='content' then state.focus='sidebar'; state.selection=1
    else set_visible(false) end
end
function activate(d,enter)
    local r=rows()[state.selection]; if not r then return end
    if enter and state.ui.open_popup(r) then return end
    state.ui.trace.action(pages[state.page]..':'..tostring(r.label),function()
        if r.slider then set_slider(r.slider,r.slider.value+d*(r.slider.step or 1))
        elseif r.change then r.change(d) elseif enter and r.action then r.action() end
    end)
end
end
