local Store = require("auroraui_enhanced.preset_store")
 
return function(note,id,title,prep,reset,actions,choice_label,choices,has_cuts,player_slots)
    local slots=has_cuts and (player_slots or 4) or 0
    local function clone(t)
        local c={}; for k,v in pairs(t) do c[k]=v end; return c
    end
    local function equal_cuts()
        local values={}
        if slots>0 then for i=1,slots do values[i]=math.floor(100/slots) end end
        return values
    end
    local function initial_selection()
        local values={}
        for i=1,slots do values[i]=(i==1) end
        return values
    end
    local h={id=id,title=title,prep=prep,reset=reset,actions=actions,choice_label=choice_label,
        choices=choices,has_cuts=has_cuts,player_slots=slots,choice=1,preset=1,cuts=equal_cuts(),
        selected=initial_selection(),flags={},fields={},field_values={},field_defaults={},planning_page=1,show_planning=false,last='Not connected',slot_index=1,saved_slots={}}
    function h.preview(action)
        h.last=action..' (preview only)'; note(h.title..': '..h.last)
    end
    function h.flag(key)
        return function() return h.flags[key]==true end,function(v) h.flags[key]=v; h.preview(key..': '..(v and 'On' or 'Off')) end
    end
    function h.add_field(key,title,items,default,optional)
        h.fields[#h.fields+1]={key=key,title=title,items=items,optional=optional}; h.field_defaults[key]=default or 1; h.field_values[key]=default or 1
    end
    local function slot_number(index)
        index=index or h.slot_index
        assert(type(index)=='number' and index%1==0 and index>=1 and index<=8,'Invalid local preset slot')
        return index
    end
    function h.slot_names()
        local names={}
        for i=1,8 do local saved=h.saved_slots[i]; names[i]=i..' - '..(saved and (saved.name or 'Saved preset') or 'Empty') end
        return names
    end
    local storage
    local function storage_call(fn,...)
        local ok,value,err=pcall(fn,...)
        if not ok then return nil,tostring(value) end
        return value,err
    end
    function h.refresh(quiet)
        if not storage then if not quiet then h.preview('Preset storage unavailable') end; return false end
        local issues={}
        for i=1,8 do
            local saved,err=storage_call(storage.read,i)
            if err then h.saved_slots[i]=nil; issues[#issues+1]='Slot '..i..': '..tostring(err)
            else h.saved_slots[i]=saved end
        end
        if #issues>0 then h.preview('Preset read error: '..table.concat(issues,'; ')); return false end
        if not quiet then h.preview('Refreshed saved presets from disk') end
        return true
    end
    function h.attach_storage(root)
        storage=Store.new(root,h)
        return h.refresh(true)
    end
    function h.save(index)
        index=slot_number(index)
        local saved={cuts=clone(h.cuts),selected=clone(h.selected),flags=clone(h.flags),choice=h.choice,fields=clone(h.field_values),preset=h.preset,name=h.saved_slots[index] and h.saved_slots[index].name or nil}
        if storage then
            local ok,err=storage_call(storage.write,index,saved)
            if not ok then h.preview('Save failed: '..tostring(err)); return false end
        end
        h.saved_slots[index]=saved
        h.preview('Saved slot '..index..(storage and ' to disk' or ' (memory)'))
        return true
    end
    function h.rename(name,index)
        index=slot_number(index)
        if not Store.valid_name(name) then h.preview('Name: 1-24 letters, numbers, spaces, dash or underscore'); return false end
        local saved=h.saved_slots[index]
        if not saved then h.preview('Save the preset before naming it'); return false end
        local replacement=clone(saved); replacement.name=name
        if storage then
            local ok,err=storage_call(storage.write,index,replacement)
            if not ok then h.preview('Rename failed: '..tostring(err)); return false end
        end
        h.saved_slots[index]=replacement; h.preview('Named preset: '..name); return true
    end
    function h.restore(index)
        index=slot_number(index)
        local saved=h.saved_slots[index]
        if not saved then h.preview('Slot '..index..' is empty'); return false end
        h.cuts=clone(saved.cuts); h.selected=clone(saved.selected); h.flags=clone(saved.flags)
        h.choice=saved.choice; h.field_values=clone(saved.fields); h.preset=saved.preset
        h.preview('Restored slot '..index); return true
    end
    function h.remove(index)
        index=slot_number(index)
        if storage then
            local ok,err=storage_call(storage.remove,index)
            if not ok then h.preview('Delete failed: '..tostring(err)); return false end
        end
        h.saved_slots[index]=nil; h.preview('Deleted slot '..index); return true
    end
    function h.total()
        local total=0; for _,value in ipairs(h.cuts) do total=total+value end; return total
    end
    function h.load()
        if h.preset==1 then h.cuts=equal_cuts()
        elseif h.preset==2 then
            h.cuts={}; for i=1,slots do h.cuts[i]=(i==1 and 100 or 0) end
        end
        h.preview('Selected local distribution')
    end
    function h.clear()
        h.flags={}; h.cuts=equal_cuts(); h.selected=initial_selection(); h.choice=1; h.preset=1
        h.planning_page=1; h.show_planning=false; h.field_values={}
        for _,f in ipairs(h.fields) do h.field_values[f.key]=h.field_defaults[f.key] or 1 end
        h.preview('Reset current settings; saved slots kept')
    end
    return h
end
