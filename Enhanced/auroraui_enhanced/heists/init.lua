local trace=require("auroraui_enhanced.mission_trace")
return function(note, preset_root)
    local helpers = {}
    helpers.fleeca = require("auroraui_enhanced.heists.fleeca")(note)
    helpers.prison = require("auroraui_enhanced.heists.prison")(note)
    helpers.humane = require("auroraui_enhanced.heists.humane")(note)
    helpers.series_a = require("auroraui_enhanced.heists.series_a")(note)
    helpers.pacific = require("auroraui_enhanced.heists.pacific")(note)
    helpers.casino = require("auroraui_enhanced.heists.casino")(note)
    helpers.cayo = require("auroraui_enhanced.heists.cayo")(note)
    helpers.doomsday_i = require("auroraui_enhanced.heists.doomsday_i")(note)
    helpers.doomsday_ii = require("auroraui_enhanced.heists.doomsday_ii")(note)
    helpers.doomsday_iii = require("auroraui_enhanced.heists.doomsday_iii")(note)
    helpers.kortz = require("auroraui_enhanced.heists.kortz")(note)
    helpers.dre = require("auroraui_enhanced.heists.dre")(note)
    helpers.auto_shop = require("auroraui_enhanced.heists.auto_shop")(note)
    helpers.cluck = require("auroraui_enhanced.heists.cluck")(note)
    helpers.guzman = require("auroraui_enhanced.heists.guzman")(note)
    helpers.salvage = require("auroraui_enhanced.heists.salvage")(note)
    for _,h in pairs(helpers) do
        if type(h.run)=='function' then h.run=trace.wrap('HEIST ACTION',h.id,h.run) end
        if type(h.refresh_mission)=='function' then h.refresh_mission=trace.wrap('HEIST STATUS',h.id,h.refresh_mission) end
        if h.solo_busy then h.claim_solo=function()
            for _,other in pairs(helpers) do if other~=h and other.solo_busy then assert(not other.solo_busy(),'Another solo helper is active or restoring') end end
        end end
    end
    if preset_root then
        for _, helper in pairs(helpers) do helper.attach_storage(preset_root) end
    end
    return helpers
end
