-- Business runtime owns snapshots, pending jobs, configuration and cleanup.
return function(ctx)
 local b=require("auroraui_legacy.core.context").new(ctx, {'M', 'action', 'active_script', 'amount', 'auto_action', 'auto_character', 'auto_pid', 'auto_restock', 'base', 'business_mission_diagnostics', 'business_script_host', 'cancel_mct', 'capacities', 'card', 'cargo_controls', 'categories', 'cfg', 'check_factory', 'collect', 'context', 'contracts', 'cooldown_action', 'detail_rows', 'display', 'easy_sale', 'entry', 'factories', 'factory_controls', 'fill_safe', 'find', 'finish_cargo_sale', 'finish_sale', 'finish_source', 'full_seen', 'global', 'group', 'hub_controls', 'hub_names', 'hubs', 'info', 'integer', 'invoke', 'job_context', 'jobs', 'kinds', 'last_stock', 'last_supply', 'mct', 'mct_tick', 'modules', 'money', 'named_choice', 'next_auto', 'ntext', 'open_detail', 'originals', 'owned', 'owned_now', 'prices', 'produce', 'prop_extra', 'property_locations', 'props', 'raw_stat', 'redraw_board', 'refresh', 'request_supplies', 'restock_base', 'restore_sales', 'safe_controls', 'safes', 'sale_active', 'sale_categories', 'sale_filter', 'sale_scripts', 'salvage', 'scope_names', 'set_job', 'settings_row', 'shop_names', 'source', 'staged_salvage', 'staged_shop', 'stat', 'stock_character', 'stock_text', 'stop_jobs', 'subpage', 'supply_action', 'supply_text', 'switch', 'technician', 'tracked_tunable', 'tunable', 'upgrade', 'write_global', 'write_stat'})
 require("auroraui_legacy.businesses.snapshot")(b)
 require("auroraui_legacy.businesses.resupply")(b)
 require("auroraui_legacy.businesses.transport")(b)
 require("auroraui_legacy.businesses.factory")(b)
 require("auroraui_legacy.businesses.nightclub")(b)
 require("auroraui_legacy.businesses.cargo")(b)
 require("auroraui_legacy.businesses.safes")(b)
 require("auroraui_legacy.businesses.sales")(b)
 require("auroraui_legacy.businesses.automation")(b)
 require("auroraui_legacy.businesses.controls")(b)
 require("auroraui_legacy.businesses.reports")(b)
 return b.M
end
