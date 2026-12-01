-- Legacy parity modules share their own private state, not Enhanced offsets.
return function(ctx)
    ctx.feature.parity={draft={},profile=1,auto_reload=true,payout_originals={},shop_hold_mode=true}
    local p=require('auroraui_legacy.core.context').new(ctx, {'H', 'P', 'activity', 'append', 'apply', 'apply_board_cuts', 'auto_reload_row', 'base_apartment', 'base_cayo', 'base_diamond', 'base_doomsday', 'base_dre', 'base_kortz', 'base_shop', 'bitrow', 'board_context', 'board_data', 'board_diagnostics', 'call', 'cayo_owner', 'character', 'controller', 'controllers', 'cut_editor', 'cutscene_row', 'draft', 'edit', 'family', 'finale', 'finale_rows', 'finish_mapped', 'get', 'gi', 'gw', 'indices', 'key', 'kortz_owner', 'lf', 'live_num', 'local_float', 'local_int', 'local_write', 'match_array', 'maybe_reload', 'old_shutdown', 'old_tick', 'override', 'override_tick', 'paintings', 'palette', 'peek', 'prep_groups', 'read_board_cuts', 'ready', 'refresh_cut_board', 'reload_board', 'report', 'request_board_reload', 'reset_fields', 'restore_override', 'restore_payouts', 'root_id', 'same', 'session_slot', 'shop_payout_field', 'shop_payout_values', 'signed', 'slot', 'solo_online', 'solo_phase', 'solo_restore', 'solo_rows', 'solo_tick', 'solo_transition', 'solo_update', 'stop_shop_hold', 'tget', 'thread_info', 'threads', 'tp', 'tuning_row', 'twrite', 'valid', 'write'})
    require('auroraui_legacy.heists.planning')(p)
    require('auroraui_legacy.world.locations')(p)
    require('auroraui_legacy.casino.runtime')(p)
    require('auroraui_legacy.online.runtime')(p)
    require('auroraui_legacy.player.character')(p)
    require('auroraui_legacy.pages.visual_profiles')(p)
    require('auroraui_legacy.heists.finale')(p)
    return p
end
