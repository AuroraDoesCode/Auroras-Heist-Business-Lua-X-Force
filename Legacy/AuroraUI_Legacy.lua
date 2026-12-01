-- AuroraUI v2.0 Native HUD | Legacy modular release
-- Set to the directory containing auroraui_legacy, not the module directory itself.
local PROJECT_ROOT = [[C:/X-Folder/lua]]
local source = debug and debug.getinfo and debug.getinfo(1,'S').source or ''
local folder = source:sub(1,1)=='@' and source:sub(2):match('^(.*)[/\\]') or nil
local roots = {folder or PROJECT_ROOT, PROJECT_ROOT}
local root
for _,candidate in ipairs(roots) do
    candidate=candidate:gsub('\\','/'):gsub('/+$','')
    local paths=candidate..'/?.lua;'..candidate..'/?/init.lua'
    if package.searchpath('auroraui_legacy.init',paths) then
        root=candidate;package.path=paths..';'..package.path;break
    end
end
assert(root,'AuroraUI Legacy modules missing: extract auroraui_legacy beside AuroraUI_Legacy.lua or adjust PROJECT_ROOT')
local app=require('auroraui_legacy.init')
app.preflight() -- Fail on missing or invalid modules before registering with X-Force.
g_lua.register()
local ok,ctx=pcall(app.new,root,_ENV)
if not ok then
    pcall(g_lua.unregister)
    error(ctx,0)
end
ctx.run()
