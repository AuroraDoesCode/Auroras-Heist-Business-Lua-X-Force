local M={}
function M.new(parent,names)
    local declared={}
    for _,name in ipairs(names or {}) do declared[name]=true end
    return setmetatable({}, {__index=function(_,key)
        if declared[key] then return nil end
        return parent[key]
    end})
end
return M
