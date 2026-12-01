-- Create a fresh UI context for every script load. Module factories are cached by require,
-- but instance state and callbacks are not. All module files are loaded before registering.
local M={}
local Context=require('auroraui_legacy.core.context')
local modules={
 'auroraui_legacy.businesses.automation',
 'auroraui_legacy.businesses.cargo',
 'auroraui_legacy.businesses.controls',
 'auroraui_legacy.businesses.factory',
 'auroraui_legacy.businesses.nightclub',
 'auroraui_legacy.businesses.reports',
 'auroraui_legacy.businesses.resupply',
 'auroraui_legacy.businesses.runtime',
 'auroraui_legacy.businesses.safes',
 'auroraui_legacy.businesses.sales',
 'auroraui_legacy.businesses.snapshot',
 'auroraui_legacy.businesses.transport',
 'auroraui_legacy.casino.runtime',
 'auroraui_legacy.config_store',
 'auroraui_legacy.core.context',
 'auroraui_legacy.core.controls',
 'auroraui_legacy.core.features',
 'auroraui_legacy.core.loop',
 'auroraui_legacy.core.session',
 'auroraui_legacy.core.state',
 'auroraui_legacy.heists.finale',
 'auroraui_legacy.heists.init',
 'auroraui_legacy.heists.planning',
 'auroraui_legacy.notifications',
 'auroraui_legacy.online.runtime',
 'auroraui_legacy.pages.find',
 'auroraui_legacy.pages.init',
 'auroraui_legacy.pages.overview',
 'auroraui_legacy.pages.settings',
 'auroraui_legacy.pages.visual_profiles',
 'auroraui_legacy.player.animations',
 'auroraui_legacy.player.basic',
 'auroraui_legacy.player.character',
 'auroraui_legacy.player.runtime',
 'auroraui_legacy.player.scenarios',
 'auroraui_legacy.player.walking_styles',
 'auroraui_legacy.player.weapons',
 'auroraui_legacy.ui_input',
 'auroraui_legacy.ui_navigation',
 'auroraui_legacy.ui_render_budget',
 'auroraui_legacy.ui_renderer',
 'auroraui_legacy.ui_selectors',
 'auroraui_legacy.ui_trace',
 'auroraui_legacy.vehicles.catalog',
 'auroraui_legacy.vehicles.paint_catalog',
 'auroraui_legacy.vehicles.runtime',
 'auroraui_legacy.world.locations',
}
function M.preflight()
 for _,name in ipairs(modules) do require(name) end
end
function M.new(root,host)
 local ctx=Context.new(host or _G, {'accent_tint', 'accents', 'activate', 'active', 'animation_items', 'animations', 'appearance', 'back', 'basic', 'basic_rows', 'business', 'cancel_pending', 'capture_gameplay', 'card_geometry', 'centered', 'child', 'clamp', 'classes', 'clothing_apply', 'clothing_read', 'content_adjacent', 'content_bands', 'content_cell', 'content_step', 'control', 'current_vehicle', 'feature', 'feature_back', 'feature_rows', 'feature_shutdown', 'feature_tick', 'fill', 'fit', 'gradient', 'hit', 'info', 'input', 'inverse', 'key_guard', 'keys', 'last', 'leave_overview_child', 'log', 'meter_colour', 'model_rows', 'name', 'names', 'native', 'notice', 'now', 'outfits', 'overview_root', 'overview_rows', 'pad', 'pad_active', 'pad_failed', 'pad_previous', 'page', 'pages', 'part', 'ped', 'pending', 'player_anims', 'player_module', 'player_root', 'player_scenarios', 'player_walks', 'point', 'poll_controller', 'previous', 'project_root', 'props', 'queue', 'raw_rect', 'read', 'render', 'render_overview', 'report_first', 'report_page_active', 'request_unload', 'reset_layout', 'reset_walk', 'ring', 'round', 'rows', 'run', 'safe_action', 'set_basic', 'set_slider', 'set_visible', 'settings_rows', 'setup', 'setup_err', 'setup_ok', 'short', 'slider', 'spawn_catalog', 'spawn_items', 'spawner', 'state', 'stop_animation', 'stop_basic', 'supply_colour', 'sync_selection', 'text', 'toggle', 'toggle_row', 'tuning', 'unload_requested', 'vehicle_info', 'vehicle_read', 'vehicle_tools', 'vehicles_root', 'walk', 'weapon_names', 'weapon_rows', 'weapons', 'yes'})
 ctx.project_root=root
 require('auroraui_legacy.core.state')(ctx)
 require('auroraui_legacy.config_store')(ctx)
 require('auroraui_legacy.notifications')(ctx)
 require('auroraui_legacy.core.session')(ctx)
 ctx.player_module=require('auroraui_legacy.player.basic')(ctx)
 ctx.business=require('auroraui_legacy.businesses.runtime')(ctx)
 ctx.weapon_names=require('auroraui_legacy.player.weapons')
 ctx.player_anims=require('auroraui_legacy.player.animations')
 ctx.player_scenarios=require('auroraui_legacy.player.scenarios')
 ctx.player_walks=require('auroraui_legacy.player.walking_styles')
 ctx.spawn_catalog=require('auroraui_legacy.vehicles.catalog')
 require('auroraui_legacy.core.controls')(ctx)
 require('auroraui_legacy.player.runtime')(ctx)
 require('auroraui_legacy.vehicles.runtime')(ctx)
 require('auroraui_legacy.heists.init')(ctx)
 require('auroraui_legacy.core.features')(ctx)
 require('auroraui_legacy.pages.overview')(ctx)
 require('auroraui_legacy.pages.find')(ctx)
 require('auroraui_legacy.pages.settings')(ctx)
 require('auroraui_legacy.pages.init')(ctx)
 require('auroraui_legacy.ui_navigation')(ctx)
 require('auroraui_legacy.ui_selectors')(ctx)
 require('auroraui_legacy.ui_renderer')(ctx)
 require('auroraui_legacy.ui_input')(ctx)
 require('auroraui_legacy.core.loop')(ctx)
 return ctx
end
return M
