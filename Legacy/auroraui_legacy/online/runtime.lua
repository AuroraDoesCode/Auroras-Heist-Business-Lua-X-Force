-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function P.missions()
    local names={'fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3','fm_content_acid_lab_sell','fm_content_acid_lab_source','gb_contraband_buy','gb_contraband_sell','gb_biker_contraband_sell','gb_gunrunning','gb_illicit_goods_resupply','business_battles_sell','fm_content_smuggler_ops','heist_island_planning','gb_casino_heist_planning','gb_gang_ops_planning','kortz_planning','tuner_planning','fmmc_launcher'}
    local a={}; for _,n in ipairs(names) do a[#a+1]=info(n,thread_info(n)) end
    a[#a+1]=safe_action('Log mission threads',function() for _,n in ipairs(names) do log(n..': threads='..tostring(threads(n))) end end); a[#a+1]=child('Launcher layout diagnostics',P.launcher_diagnostics); a[#a+1]=child('Controller v3 layout diagnostics',P.v3_diagnostics); return a
end
function P.online()
    return {child('Mission utilities',function() return {safe_action('Skip active cutscene',function() assert(yes(read(CUTSCENE.IS_CUTSCENE_PLAYING)),'No active cutscene'); CUTSCENE.STOP_CUTSCENE_IMMEDIATELY() end),child('Mission diagnostics',P.missions),child('Yacht progress',function() return report({'YACHT_MISSION_FLOW','YACHT_MISSION_PROG'}) end)} end),child('Teleport locations',P.locations),child('Timer restoration',function() return {P.batch('Clear Dax Fooligan cooldown',nil,{{'XM22JUGGALOWORKCDTIMER',-1}}),P.batch('Clear VIP/MC cooldown',nil,{{'MPPLY_VIPGAMEPLAYDISABLEDTIMER',0}})} end),child('Online stat reader',function() return {child('Character / properties',function() return report({'PROP_OFFICE','ARCADE_OWNED','DBASE_OWNED','FIXER_HQ_OWNED','IH_SUB_OWNED','XM22_LAB_OWNED','AUTO_SHOP_OWNED','NIGHTCLUB_OWNED'}) end),child('Business inventory',function() return report({'PRODTOTALFORFACTORY5','MATTOTALFORFACTORY5','PRODTOTALFORFACTORY6','MATTOTALFORFACTORY6','HANGAR_CONTRABAND_TOTAL'}) end),child('Heist progress',function() return report({'H4_PROGRESS','H4_MISSIONS','H3OPT_BITSET0','GANGOPS_FLOW_MISSION_PROG','K26_ROBBERY_PROG','FIXER_STORY_BS','TUNER_GEN_BS'}) end)} end)}
end
end
