-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function overview_root() return state.page==1 and not state.business_detail and not state.overview_tools end
function leave_overview_child()
    state.business_detail=nil; state.business_sub=nil; state.overview_tools=nil; state.report_scroll=1
    state.selection=state.overview_return or 1; state.overview_return=nil
end
function overview_rows()
    local out={
        {label='Master Control Terminal',value=business.mct_status(),action=function() local ok,e=pcall(business.mct_request); if not ok then log('MCT: '..tostring(e)); notice('Terminal unavailable','error') end end},
        {label='Overview tools',action=function() state.overview_return=state.selection; state.overview_tools=true; state.selection=1; state.report_scroll=1 end},
    }
    for _,group in ipairs({'Production','Cargo','Properties'}) do
        for _,d in ipairs(business.entries) do
            if d.group==group and d.owned==true then
                local data=d
                out[#out+1]={label=data.name,value=business.display(data),kind='business',data=data,action=function()
                    state.overview_return=state.selection; state.business_detail=data.name; state.business_sub=nil; state.sub_stack={}; state.selection=1; state.report_scroll=1
                end}
            end
        end
    end
    return out
end
function meter_colour(d,r,g,b)
    if d.value~=nil and d.cap and d.cap>0 and d.value>=d.cap then return 116,218,157 end
    return r,g,b
end
function supply_colour(d,r,g,b)
    if (d.supply~=nil and d.supply<=25) or (d.supply==nil and d.owned and d.setup==1 and d.name~='Nightclub' and d.group=='Production') then return 241,172,83 end
    return r,g,b
end
function render_overview(list,r,g,b)
    local hr,hg,hb=accent_tint(r,g,b)
    local function cell(i,x,y,w,h)
        local active=state.focus=='content' and state.selection==i
        if active or hit(x,y,w,h) then
            fill(x+.004,y+.004,w-.008,h-.008,active and hr or 40,active and hg or 32,active and hb or 54)
            if active then fill(x+.004,y+.017,.002,h-.034,r,g,b) end
        end
    end
    local first=state.overview_scroll
    local bands=math.max(1,math.ceil(math.min(6,math.max(0,#list-first+1))/2))
    round(.338,.307,.482,.079,table.unpack(state.ui.themes[state.accent].panel))
    cell(2,.338,.307,.241,.079); cell(1,.579,.307,.241,.079)
    fill(.579,.318,.0008,.057,53,45,68); fill(.350,.385,.458,.001,53,45,68)
    text(.349,.311,'AUTOMATION / TOOLS',.22,171,161,192)
    text(.349,.336,tostring(business.count())..' active',.37,245,242,255); text(.534,.336,'Tools',.24,189,177,213,true); text(.557,.330,'>',.34,r,g,b,true)
    text(.594,.311,'MASTER TERMINAL',.22,171,161,192); text(.594,.336,business.mct_status(),.34,189,177,213)
    if #list==2 then text(.350,.409,'No confirmed owned businesses',.33,245,242,255); text(.350,.445,'Join freemode or refresh reports in Tools.',.25,173,164,191) end
    for i=first,math.min(#list,first+5) do
        local row=list[i]; local d=row.data; local x,y,w,h=card_geometry(i)
        local c=state.ui.themes[state.accent];round(x+.003,y+.003,w-.006,h-.006,c.panel[1],c.panel[2],c.panel[3],255,.007)
        cell(i,x,y,w,h)
        if state.focus=='content' and state.selection==i then state.ui.focus(x,y,w,h,r,g,b) end
        local n=i-first
        if n%2==1 then fill(x,y+.012,.0008,h-.024,53,45,68) end
        if n>=2 and n%2==0 then fill(.350,y,.458,.001,53,45,68) end
        text(x+.012,y+.010,short(d.name,23),.30,245,242,255)
        local metric=d.metric=='Safe' and 'Safe balance' or d.metric
        local secondary=d.secondary
        local owned_only=row.value=='Owned'
        text(x+.012,y+(secondary and .040 or .048),short(owned_only and metric or metric..' / '..row.value,27),.23,owned_only and 189 or 221,owned_only and 177 or 210,owned_only and 213 or 239)
        if secondary then local sr,sg,sb=supply_colour(d,173,164,191); text(x+.012,y+.065,short(secondary,25),.23,sr,sg,sb) end
        local progress=d.value~=nil and d.cap and d.cap>0 and clamp(d.value/d.cap,0,1) or nil
        local cx,cy=x+w-.046,y+h/2
        local cr,cg,cb=meter_colour(d,r,g,b)
        local linear=ring(cx,cy,progress,cr,cg,cb)
        local value=progress and string.format('%d%%',math.floor(progress*100+.5)) or (row.value=='Owned' and 'Owned' or d.last_stock~=nil and 'Last' or '--')
        centered(cx,cy+(linear and .019 or 0),value,value=='Owned' and .19 or .26,245,242,255)
        if d.supply~=nil then local sr,sg,sb=supply_colour(d,r,g,b); fill(x+.012,y+h-.018,.125,.004,60,51,78); if d.supply>0 then fill(x+.012,y+h-.018,.125*clamp(d.supply/100,0,1),.004,sr,sg,sb) end end
    end
    if #list>2 then
        local theme=state.ui.themes[state.accent];local c=theme.button
        local current=math.floor((first-3)/2)+1;local total=math.max(1,math.ceil((#list-2)/2)-2)
        if first>3 then state.ui.gradient(.338,.741,.107,.039,c[1],c[2],c[3]) else round(.338,.741,.107,.039,theme.field[1],theme.field[2],theme.field[3]) end
        if first+5<#list then state.ui.gradient(.713,.741,.107,.039,c[1],c[2],c[3]) else round(.713,.741,.107,.039,theme.field[1],theme.field[2],theme.field[3]) end
        centered(.3915,.760,'Previous',.26,225,214,244);centered(.7665,.760,'Next',.26,225,214,244);centered(.579,.760,('Row %d / %d'):format(current,total),.24,179,164,205)
    end
    if #list>8 then local total=math.ceil((#list-2)/2); local h=.342*3/total
        fill(.826,.386,.002,.342,58,49,74); fill(.825,.386+(.342-h)*((first-3)/2)/(total-3),.004,h,r,g,b)
    end
end
end
