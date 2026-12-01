-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
keys={toggle=0x76,up=0x26,down=0x28,left=0x25,right=0x27,enter=0x0D,escape=0x1B,back=0x08,click=1,find=0x79,prevpage=0x21,nextpage=0x22}
-- Frontend and cellphone D-pad aliases; either may be exposed during a mission.
pad={up={188,172},down={187,173},left={189,174},right={190,175},enter={201,176},back={202,177},lb={205,37},rb={206,44},x={203},y={204}}
function poll_controller()
    if pad_failed then return {} end
    -- Same input-device native used by Enhanced; named PAD bindings are present in the Legacy dump.
    g_native.start(); g_native.push_int(0)
    local keyboard=g_native.call_bool(0xA571D46727E2B718)
    assert(keyboard==true or keyboard==false or keyboard==0 or keyboard==1,'Input device query failed')
    pad_active=not yes(keyboard)
    local current,edges={},{}
    for n,ids in pairs(pad) do
        current[n]=false
        for _,id in ipairs(ids) do
            for _,group in ipairs({0,2}) do
                if yes(read(PAD.IS_CONTROL_PRESSED,group,id)) or yes(read(PAD.IS_DISABLED_CONTROL_PRESSED,group,id)) then current[n]=true; break end
            end
            if current[n] then break end
        end
    end
    current.toggle=current.lb and current.rb
    for n,v in pairs(current) do edges[n]=v and not pad_previous[n] end
    pad_previous=current
    if not pad_active then return {} end
    if current.toggle then return {toggle=edges.toggle} end
    edges.held_left=current.left; edges.held_right=current.right;edges.held_up=current.up;edges.held_down=current.down
    return edges
end
function capture_gameplay()
    -- Frame-only capture, as in Enhanced. Never called while Aurora is closed or the host menu is open.
    if type(PAD.DISABLE_ALL_CONTROL_ACTIONS)=='function' then
        for _,group in ipairs({0,1,2}) do PAD.DISABLE_ALL_CONTROL_ACTIONS(group) end
        if type(PAD.GET_DISABLED_CONTROL_NORMAL)~='function' and type(PAD.ENABLE_CONTROL_ACTION)=='function' then PAD.ENABLE_CONTROL_ACTION(0,239,true);PAD.ENABLE_CONTROL_ACTION(0,240,true) end
    else
        for _,group in ipairs({0,1,2}) do for _,id in ipairs({1,2,21,22,23,24,25,30,31,32,33,34,35,37,44,45,59,60,63,64,71,72,73,75,76,80,81,82,85,86,87,88,89,90,91,92,140,141,142,143,172,173,174,175,176,177,188,187,189,190,199,200,201,202,203,204,205,206,241,242}) do read(PAD.DISABLE_CONTROL_ACTION,group,id,true) end end
    end
    if state.hide_game_hud then
      read(UI.HIDE_HUD_AND_RADAR_THIS_FRAME)
      for _,id in ipairs({2,3,4,13,14,16,19,20,21,22}) do read(UI.HIDE_HUD_COMPONENT_THIS_FRAME,id) end
    end
end
function input()
    local edges={}; for n,k in pairs(keys) do local v=yes(read(g_util.is_key_pressed,k)); edges[n]=v and not previous[n]; previous[n]=v end
    local ok,p=pcall(poll_controller)
    if not ok then log('Controller polling unavailable: '..tostring(p)); pad_failed=true; pad_active=false; p={} end
    local t=now()
    for _,n in ipairs({'up','down','left','right','enter','back'}) do
        if previous[n] then key_guard[n]=t+80 end
        if t<(key_guard[n] or 0) then p[n]=false; p['held_'..n]=false end
    end
    if previous.down or t<(key_guard.down or 0) then p.toggle=false end
    if yes(read(g_gui and g_gui.is_menu_opened)) then state.mouse_ready=false; state.drag=nil; state.mouse_x=nil; state.slider_repeat=nil; return end
    if edges.toggle or p.toggle then state.slider_repeat=nil; set_visible(not state.visible); if state.visible then business.next_refresh=0;state.ui.input_armed=false end; return end
    if not state.visible then state.slider_repeat=nil; return end
    if edges.find then page(12);state.focus='content';return end
    if state.ui.input_armed==false then if previous.toggle or previous.enter or previous.click or pad_previous.toggle or pad_previous.enter or pad_previous.back then return end;state.ui.input_armed=true end
    local use_pad=not (edges.up or edges.down or edges.left or edges.right or edges.enter or edges.escape or edges.back or previous.click)
    if not (edges.up or edges.down or edges.left or edges.right or edges.enter or edges.escape or edges.back or previous.click) then
        for _,n in ipairs({'up','down','left','right','enter','back'}) do edges[n]=p[n] end
    end
    -- Repeat navigation only; never repeat a button activation.
    local held=(previous.up or p.held_up) and 'up' or (previous.down or p.held_down) and 'down' or nil
    local u=state.ui;local rr=u.repeat_nav
    if not held then u.repeat_nav=nil elseif not rr or rr.key~=held then u.repeat_nav={key=held,due=t+310} elseif t>=rr.due then rr.due=t+105;edges[held]=true end
    if u.popup then
        if g_native and g_native.start and g_native.call_void then pcall(function() g_native.start(); g_native.call_void(0xAAE7CE1D63167423) end) end
        local pp=u.popup;local q=pp.query
        if edges.escape or p.back then u.popup=nil;return end
        if p.x then pp.edit=not pp.edit;pp.alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -_';pp.char=pp.char or 1;return end
        if p.y then pp.query='';u.filter_popup(pp);return end
        if pp.edit then
            if edges.up then pp.char=(pp.char-2)%#pp.alphabet+1 elseif edges.down then pp.char=pp.char%#pp.alphabet+1
            elseif edges.left then pp.query=pp.query:sub(1,-2);u.filter_popup(pp)
            elseif edges.right and #pp.query<48 then pp.query=pp.query..pp.alphabet:sub(pp.char,pp.char);u.filter_popup(pp)
            elseif edges.enter then pp.edit=false end
            return
        end
        if edges.back then pp.query=pp.query:sub(1,-2) end
        if not pad_active then
            for code=32,90 do if code==32 or code>=48 and code<=57 or code>=65 and code<=90 then
                local held=yes(read(g_util.is_key_pressed,code));if held and not pp.keys[code] and #pp.query<48 then pp.query=pp.query..string.char(code) end;pp.keys[code]=held
            end end
        end
        if pp.query~=q then u.filter_popup(pp) end
        if edges.up then pp.index=math.max(1,pp.index-1) elseif edges.down then pp.index=math.min(math.max(1,#pp.matches),pp.index+1)
        elseif edges.left then pp.index=math.max(1,pp.index-6) elseif edges.right then pp.index=math.min(math.max(1,#pp.matches),pp.index+6)
        elseif edges.enter then u.commit_popup();return end
        if pp.index<pp.first then pp.first=pp.index elseif pp.index>pp.first+5 then pp.first=pp.index-5 end
        local cursor=PAD.GET_DISABLED_CONTROL_NORMAL or PAD.GET_CONTROL_NORMAL;local mx,my=read(cursor,0,239),read(cursor,0,240)
        if type(mx)=='number' and type(my)=='number' then state.mouse_x,state.mouse_y=mx,my
            local wheelup=yes(read(PAD.IS_DISABLED_CONTROL_JUST_PRESSED,0,241));local wheeldown=yes(read(PAD.IS_DISABLED_CONTROL_JUST_PRESSED,0,242))
            if wheelup or wheeldown then pp.index=clamp(pp.index+(wheelup and -1 or 1),1,math.max(1,#pp.matches));pp.first=clamp(pp.first,math.max(1,pp.index-5),pp.index) end
            if edges.click then for i=pp.first,math.min(#pp.matches,pp.first+5) do if hit(.350,.411+(i-pp.first)*.046,.458,.041) then pp.index=i;u.commit_popup();return end end end
        end
        return
    end
    if edges.escape then state.slider_repeat=nil; set_visible(false); return end
    if edges.back then state.slider_repeat=nil; back(); return end
    local list=rows(); sync_selection(list)
    -- Repeat only on sliders, never on Apply, submenu or toggle actions.
    local selected=list[state.selection]
    local dir=use_pad and (p.held_left~=p.held_right) and (p.held_left and -1 or 1) or nil
    if dir and state.focus=='content' and selected and selected.slider and not (edges.up or edges.down or edges.enter) then
        local token=state.page..':'..#feature.stack..':'..state.selection..':'..selected.label
        local repeat_state=state.slider_repeat
        if not repeat_state or repeat_state.dir~=dir or repeat_state.token~=token then
            state.slider_repeat={dir=dir,token=token,due=t+350,armed=(dir<0 and edges.left or dir>0 and edges.right)==true}
        elseif repeat_state.armed and t>=repeat_state.due then
            repeat_state.due=t+90
            if dir<0 then edges.left=true else edges.right=true end
        end
    else state.slider_repeat=nil end
    if p.held_left and p.held_right and use_pad then edges.left=false; edges.right=false end
    local jump=(edges.prevpage or p.lb) and -1 or (edges.nextpage or p.rb) and 1 or nil
    if jump then
        if state.focus=='sidebar' then page(state.page+jump)
        elseif overview_root() then state.selection=clamp(state.selection+jump*6,1,math.max(1,#list));sync_selection(list)
        else for i=1,6 do state.selection=content_step(list,jump) end;sync_selection(list) end
        return
    end
    local consumed=edges.up or edges.down or edges.left or edges.right or edges.enter
    if state.focus=='sidebar' then
        if edges.up then page(state.page-1) elseif edges.down then page(state.page+1) elseif edges.right or edges.enter then state.focus='content'; state.selection=overview_root() and 2 or 1 end
    elseif overview_root() then
        local i=state.selection
        if edges.enter then activate(1,true)
        elseif edges.left then if i==1 then i=2 elseif i>=4 and (i-3)%2==1 then i=i-1 else back();return end
        elseif edges.right then if i==2 then i=1 elseif i>=3 and (i-3)%2==0 and i<#list then i=i+1 elseif i>=3 then activate(1,true);return end
        elseif edges.up then if i==3 then i=2 elseif i==4 then i=1 elseif i>=5 then i=i-2 end
        elseif edges.down then if i<=2 and #list>=3 then i=math.min(#list,i==2 and 3 or 4) elseif i>=3 and i+2<=#list then i=i+2 end end
        if not edges.enter then state.selection=i end
    elseif edges.up then state.selection=content_step(list,-1)
    elseif edges.down then state.selection=content_step(list,1)
    elseif edges.left or edges.right then
        local direction=edges.left and -1 or 1
        local r=list[state.selection]
        local next_index=r and r.kind=='submenu' and content_adjacent(list,direction)
        if r and r.slider then activate(direction,false)
        elseif next_index then state.selection=next_index elseif direction<0 then back();return elseif r and r.kind=='submenu' then activate(1,true) elseif r and r.change then activate(1,false) end
    elseif edges.enter then activate(1,true) end
    if unload_requested or not state.visible then return end
    list=rows(); sync_selection(list)
    -- Read disabled inputs before refreshing frame capture to match Enhanced's control model.
    local wheel_up=yes(read(PAD.IS_DISABLED_CONTROL_JUST_PRESSED,0,241))
    local wheel_down=yes(read(PAD.IS_DISABLED_CONTROL_JUST_PRESSED,0,242))
    if not pad_active then wheel_up=wheel_up or yes(read(PAD.IS_DISABLED_CONTROL_JUST_PRESSED,0,15)); wheel_down=wheel_down or yes(read(PAD.IS_DISABLED_CONTROL_JUST_PRESSED,0,14)) end
    if g_native and g_native.start and g_native.call_void then pcall(function() g_native.start(); g_native.call_void(0xAAE7CE1D63167423) end) end
    local cursor=PAD.GET_DISABLED_CONTROL_NORMAL or PAD.GET_CONTROL_NORMAL; local x,y=read(cursor,0,239),read(cursor,0,240)
    if type(x)~='number' or type(y)~='number' or x<0 or x>1 or y<0 or y>1 then state.mouse_x=nil; state.mouse_ready=false; state.drag=nil; return end
    state.mouse_x,state.mouse_y=x,y
    local click=edges.click and state.mouse_ready and state.alpha>=.8
    state.mouse_ready=true
    if state.drag then
        if previous.click then local k=state.scale/100; local boundx=.5-.346*k; local boundy=.5-.376*k; state.dx=clamp(x-state.drag.x,-boundx,boundx); state.dy=clamp(y-state.drag.y,-boundy,boundy) else state.drag=nil end
        return
    end
    if click then
        if hit(.805,.146,.026,.048) then set_visible(false); return
        elseif hit(.769,.146,.030,.048) then back(); return
        elseif hit(.165,.135,.590,.077) then state.drag={x=x-state.dx,y=y-state.dy}; return end
        for i=1,#pages do if hit(.171,.260+(i-1)*.044,.142,.040) then page(i); state.focus='content'; state.selection=overview_root() and 2 or 1; return end end
    end
    if overview_root() then
        if click and #list>2 and (hit(.338,.741,.107,.039) or hit(.713,.741,.107,.039)) then
            local max_scroll=3+2*math.max(0,math.ceil((#list-2)/2)-3)
            state.overview_scroll=clamp(state.overview_scroll+(hit(.338,.741,.107,.039) and -6 or 6),3,max_scroll)
            state.selection=state.overview_scroll;state.focus='content';return
        end
        if click and hit(.338,.307,.241,.079) then state.selection=2; state.focus='content'; activate(1,true); return end
        if click and hit(.579,.307,.241,.079) then state.selection=1; state.focus='content'; return end
        if hit(.338,.386,.492,.342) then
            if not consumed and (wheel_up or wheel_down) and #list>=3 then
                local max_scroll=3+2*math.max(0,math.ceil((#list-2)/2)-3)
                state.overview_scroll=clamp(state.overview_scroll+(wheel_up and -2 or 2),3,max_scroll)
                state.selection=clamp(state.selection,state.overview_scroll,math.min(#list,state.overview_scroll+5)); state.focus='content'; return
            end
            if click then for i=state.overview_scroll,math.min(#list,state.overview_scroll+5) do
                local cx,cy,w,h=card_geometry(i)
                if hit(cx,cy,w,h) then state.selection=i; state.focus='content'; activate(1,true); return end
            end end
        end
        return
    end
    if not consumed and (wheel_up or wheel_down) and hit(.338,.307,.492,.455) then
        state.focus='content'; state.selection=content_step(list,wheel_up and -1 or 1); return
    end
    local bands,pos=content_bands(list)
    local first=report_first()
    if click then
        for bi=first,math.min(#bands,first+6) do for _,i in ipairs(bands[bi]) do
            local row=list[i]; local rx,ry,rw,rh=content_cell(bands,pos,i,first)
            if hit(rx,ry,rw,rh) then
                state.selection=i; state.focus='content'
                if row.named and row.slider then
                    if hit(.338,ry,.052,rh) then activate(-1,false) elseif hit(.768,ry,.052,rh) then activate(1,false) else state.ui.open_popup(row) end
                elseif row.slider then
                    if hit(.675,ry,.079,rh) then local mx=inverse(x,y); local sl=row.slider; set_slider(sl,sl.min+(sl.max-sl.min)*clamp((mx-.680)/.069,0,1)) end
                else activate(1,true) end
                return
            end
        end end
    end
end
end
