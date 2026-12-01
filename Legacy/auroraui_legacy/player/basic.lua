return function(_ENV)
local function create_player(ctx)
    local M = {}
    local function call(fn, ...)
        assert(type(fn)=='function', 'Player API unavailable')
        return fn(...)
    end
    local function ped()
        local p=call(PLAYER.PLAYER_PED_ID)
        assert(type(p)=='number' and p~=0 and yes(call(ENTITY.DOES_ENTITY_EXIST,p)), 'Local player unavailable')
        return p
    end
    local function player()
        local p=call(PLAYER.PLAYER_ID)
        assert(type(p)=='number' and p>=0 and p<32, 'Local player unavailable')
        return p
    end
    local function display(fn)
        local ok,v=pcall(fn)
        return ok and v~=nil and tostring(v) or '--'
    end
    local function action(label,fn)
        return {label=label,action=function()
            local ok,err=pcall(fn)
            if ok then ctx.notice(label..' requested') else ctx.log(label..': '..tostring(err)); ctx.notice(label..' failed; see log','error') end
        end}
    end
    function M.rows()
        return {
            {label='Health',value=display(function() local p=ped(); return call(PED.GET_PED_HEALTH,p)..' / '..call(PED.GET_PED_MAX_HEALTH,p) end),kind='info'},
            {label='Armour',value=display(function() return call(PED.GET_PED_ARMOR,ped()) end),kind='info'},
            {label='Wanted level',value=display(function() return call(PLAYER.GET_PLAYER_WANTED_LEVEL,player()) end),kind='info'},
            action('Restore health',function() local p=ped(); call(PED.SET_PED_HEALTH,p,call(PED.GET_PED_MAX_HEALTH,p)) end),
            action('Restore armour',function() call(PED.SET_PED_ARMOR,ped(),100) end),
            action('Clear wanted level',function() local p=player(); call(PLAYER.SET_PLAYER_WANTED_LEVEL,p,0,false); call(PLAYER.SET_PLAYER_WANTED_LEVEL_NOW,p,false) end),
        }
    end
    function M.shutdown() end
    return M
end

return create_player({notice=notice,log=log})
end
