 
local definitions=(function()
return {
	["mc_work_cd"] = {
		path = 'features.yrv3.mc_work_cd',
		defs = { { t = "BIKER_CLUB_WORK_COOLDOWN_GLOBAL", v = 0, kind = 'tunable', type = 'int' } },
	},
	["hangar_cd"] = {
		path = 'features.yrv3.hangar_cd',
		defs = {
			{ t = "SMUG_STEAL_EASY_COOLDOWN_TIMER", v = 0, kind = 'tunable', type = 'int' },
			{ t = "SMUG_STEAL_MED_COOLDOWN_TIMER",  v = 0, kind = 'tunable', type = 'int' },
			{ t = "SMUG_STEAL_HARD_COOLDOWN_TIMER", v = 0, kind = 'tunable', type = 'int' },
		},
	},
	["nc_management_cd"] = {
		path = 'features.yrv3.nc_management_cd',
		defs = { { t = "BB_CLUB_MANAGEMENT_CLUB_MANAGEMENT_MISSION_COOLDOWN", v = 0, kind = 'tunable', type = 'int' } },
	},
	["nc_vip_mission_chance"] = {
		path = 'features.yrv3.nc_vip_mission_chance',
		defs = { { t = "NC_TROUBLEMAKER_CHANCE_IS_VIP_EVENT", v = 0, kind = 'tunable', type = 'int' } },
	},
	["security_missions_cd"] = {
		path = 'features.yrv3.security_missions_cd',
		defs = { { t = "FIXER_SECURITY_CONTRACT_COOLDOWN_TIME", v = 0, kind = 'tunable', type = 'int' } },
	},
	["ie_vehicle_steal_cd"] = {
		path = 'features.yrv3.ie_vehicle_steal_cd',
		defs = { { t = "IMPEXP_STEAL_COOLDOWN", v = 0, kind = 'tunable', type = 'int' } },
	},
	["ie_vehicle_sell_cd"] = {
		path = 'features.yrv3.ie_vehicle_sell_cd',
		defs = {
			{ t = "IMPEXP_SELL_COOLDOWN",       v = 0, kind = 'tunable', type = 'int' },
			{ t = "IMPEXP_SELL_1_CAR_COOLDOWN", v = 0, kind = 'tunable', type = 'int' },
			{ t = "IMPEXP_SELL_2_CAR_COOLDOWN", v = 0, kind = 'tunable', type = 'int' },
			{ t = "IMPEXP_SELL_3_CAR_COOLDOWN", v = 0, kind = 'tunable', type = 'int' },
			{ t = "IMPEXP_SELL_4_CAR_COOLDOWN", v = 0, kind = 'tunable', type = 'int' },
		},
	},
	["ceo_crate_buy_cd"] = {
		path = 'features.yrv3.ceo_crate_buy_cd',
		defs = {
			{ t = "EXEC_BUY_COOLDOWN",      v = 0, kind = 'tunable', type = 'int' },
			{ t = "EXEC_BUY_FAIL_COOLDOWN", v = 0, kind = 'tunable', type = 'int' },
		},
	},
	["ceo_crate_sell_cd"] = {
		path = 'features.yrv3.ceo_crate_sell_cd',
		defs = {
			{ t = "EXEC_SELL_COOLDOWN",      v = 0, kind = 'tunable', type = 'int' },
			{ t = "EXEC_SELL_FAIL_COOLDOWN", v = 0, kind = 'tunable', type = 'int' },
		},
	},
	["dax_work_cd"] = {
		path = 'features.yrv3.dax_work_cd',
		defs = { { t = "MPX_XM22JUGGALOWORKCDTIMER", v = 0, kind = 'stat', type = 'int' } },
	},
	["garment_rob_cd"] = {
		path = 'features.yrv3.garment_rob_cd',
		defs = { { t = "MPX_HACKER24_ROBBERY_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["cwash_legal_work_cd"] = {
		path = 'features.yrv3.cwash_legal_work_cd',
		defs = { { t = "MPX_T25_CW_LEG_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["cwash_illegal_work_cd"] = {
		path = 'features.yrv3.cwash_illegal_work_cd',
		defs = { { t = "MPX_T25_CW_ILEG_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["weedshop_legal_work_cd"] = {
		path = 'features.yrv3.weedshop_legal_work_cd',
		defs = { { t = "MPX_T25_WS_LEG_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["weedshop_illegal_work_cd"] = {
		path = 'features.yrv3.weedshop_illegal_work_cd',
		defs = { { t = "MPX_T25_WS_ILEG_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["helitours_legal_work_cd"] = {
		path = 'features.yrv3.helitours_legal_work_cd',
		defs = { { t = "MPX_T25_WS_LEG_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["helitours_illegal_work_cd"] = {
		path = 'features.yrv3.helitours_illegal_work_cd',
		defs = { { t = "MPX_T25_HT_ILEG_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["sy_disable_rob_cd"] = {
		path = 'features.yrv3.sy_disable_rob_cd',
		defs = { { t = "MPX_SALV23_VEHROB_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["sy_disable_tow_cd"] = {
		path = 'features.yrv3.sy_disable_tow_cd',
		defs = { { t = 1521767918, v = 0, kind = 'tunable', type = 'int' } },
	},
	["cfr_cd"] = {
		path = 'features.yim_heists.cfr_cd',
		defs = { { t = "MPX_SALV23_CFR_COOLDOWN", v = 0, kind = 'stat', type = 'int' } },
	},
	["knoway_cd"] = {
		path = 'features.yim_heists.knoway_cd',
		defs = { { t = "MPX_M25_AVI_MISSION_CD", v = 0, kind = 'stat', type = 'int' } },
	},
	["dre_cd"] = {
		path = 'features.yim_heists.dre_cd',
		defs = { { t = "MPX_FIXER_STORY_COOLDOWN", v = 0, kind = 'stat', type = 'int' } },
	},
	["ogfa_cd"] = {
		path = 'features.yim_heists.ogfa_cd',
		defs = { { t = "MPX_HACKER24_MFM_COOLDOWN", v = 0, kind = 'stat', type = 'int' } },
	},
}

    end)()
    definitions.helitours_legal_work_cd=nil  
    definitions.heist_setup_costs={defs={}}
    for _,name in ipairs({'HEIST_SETUP_COST_FLEECA','HEIST_SETUP_COST_HUMANE_LABS','HEIST_SETUP_COST_PRISON_BREAK','HEIST_SETUP_COST_SERIES_A','HEIST_SETUP_COST_PACIFIC_STANDARD','H2_COST_IAA_JOB','H2_COST_SUB_JOB','H2_COST_SILO_OPERATION','HEIST3_SETUP_COST','H4_REPLAY_COST',2091994868}) do
        table.insert(definitions.heist_setup_costs.defs,{t=name,v=69,kind='tunable'})
    end
    local routes={
        mc_work_cd={'MC Businesses','Remove MC Club Work Timer'},
        hangar_cd={'Hangar','Remove Hangar Source Timer'},
        nc_management_cd={'Nightclub','Remove Nightclub Management Timer'},
        nc_vip_mission_chance={'Nightclub','Disable Nightclub VIP Event Chance'},
        security_missions_cd={'Agency','Remove Security Contract Timer'},
        ie_vehicle_steal_cd={'Vehicle Warehouse','Remove CEO Vehicle Steal Timer'},
        ie_vehicle_sell_cd={'Vehicle Warehouse','Remove CEO Vehicle Sell Timer'},
        ceo_crate_buy_cd={'Warehouse tools','Remove CEO Crate Source Timer'},
        ceo_crate_sell_cd={'Warehouse tools','Remove CEO Crate Sell Timer'},
        dax_work_cd={'Acid Lab','Reset Dax Work Timer (Zero)'},
        garment_rob_cd={'Garment Factory','Remove Garment Robbery Timer'},
        cwash_legal_work_cd={'Hands On Car Wash','Remove Car Wash Legal Work Timer','SB_CAR_WASH_OWNED'},
        cwash_illegal_work_cd={'Hands On Car Wash','Remove Car Wash Illegal Work Timer','SB_CAR_WASH_OWNED'},
        weedshop_legal_work_cd={'Smoke on the Water','Remove Smoke on the Water Legal Work Timer','SB_WEED_SHOP_OWNED'},
        weedshop_illegal_work_cd={'Smoke on the Water','Remove Smoke on the Water Illegal Work Timer','SB_WEED_SHOP_OWNED'},
        helitours_illegal_work_cd={'Higgins Helitours','Remove Higgins Helitours Illegal Work Timer','SB_HELI_TOURS_OWNED'},
        sy_disable_rob_cd={'Salvage Robbery Planning','Reset Salvage Robbery Timer (Stat)'},
        sy_disable_tow_cd={'Salvage Yard','Remove Tow Truck Timer'},
        cfr_cd={'Cluckin Bell Planning','Reset Farm Raid Timer'},
        knoway_cd={'Additional Mission Tools','Reset Knoway Mission Timer'},
        dre_cd={'Dr. Dre Planning Options','Reset Dr. Dre Timer (Stat Only)'},
        ogfa_cd={'Guzman Planning','Reset Guzman Timer (Zero)'},
        heist_setup_costs={'Heist Manager','Reduce Heist Setup Costs'}
    }

local stats={
    {name="MPPLY_LAST_CAR_SOLD_NUMBER",kind="int"},
    {name="MPPLY_NUM_CARS_SOLD_TODAY",kind="int"},
    {name="MPPLY_TOTAL_EARNED",kind="money"},
    {name="MPPLY_TOTAL_SPENT",kind="money"},
    {name="MPX_ALLOW_GENDER_CHANGE",kind="int"},
    {name="MPX_ARC_PROPERTY_EARNINGS",kind="money"},
    {name="MPX_AVERAGE_SPEED",kind="float"},
    {name="MPX_AWD_CARS_EXPORTED",kind="int"},
    {name="MPX_AWD_COPS_KILLED",kind="int"},
    {name="MPX_AWD_HOLD_UP_SHOPS",kind="int"},
    {name="MPX_AWD_LAPDANCES",kind="int"},
    {name="MPX_AWD_RACES_WON",kind="int"},
    {name="MPX_BAIL_PROPERTY_EARNINGS",kind="money"},
    {name="MPX_DIST_DRIVING_BIKE",kind="float"},
    {name="MPX_DIST_DRIVING_BOAT",kind="float"},
    {name="MPX_DIST_DRIVING_CAR",kind="float"},
    {name="MPX_DIST_DRIVING_HELI",kind="float"},
    {name="MPX_DIST_DRIVING_PLANE",kind="float"},
    {name="MPX_FIXER_EARNINGS",kind="money"},
    {name="MPX_HUB_EARNINGS",kind="money"},
    {name="MPX_IMPROMPTU_RACES_WON",kind="int"},
    {name="MPX_LAST_CAR_SOLD_NUMBER",kind="int"},
    {name="MPX_LFETIME_HANGAR_EARNINGS",kind="money"},
    {name="MPX_LFETIME_HANGAR_EARN_BONUS",kind="money"},
    {name="MPX_LFETIME_IE_MISSION_EARNINGS",kind="money"},
    {name="MPX_LIFETIME_BKR_SELL_EARNINGS5",kind="money"},
    {name="MPX_LIFETIME_BKR_SELL_EARNINGS6",kind="money"},
    {name="MPX_LONGEST_DRIVE_NOCRASH",kind="float"},
    {name="MPX_MANSION25_DAILY_BEST_REPS",kind="int"},
    {name="MPX_MANSION25_DAILY_REPS",kind="int"},
    {name="MPX_MONEY_EARN_AUTOSHOP_INCOME",kind="money"},
    {name="MPX_MONEY_EARN_BETTING",kind="money"},
    {name="MPX_MONEY_EARN_BIKER_BUSINESS",kind="money"},
    {name="MPX_MONEY_EARN_CLUB_DANCING",kind="money"},
    {name="MPX_MONEY_EARN_CLUB_INCOME",kind="money"},
    {name="MPX_MONEY_EARN_FREIGHT_SMUGGLER",kind="money"},
    {name="MPX_MONEY_EARN_GOOD_SPORT",kind="money"},
    {name="MPX_MONEY_EARN_JOBS",kind="money"},
    {name="MPX_MONEY_EARN_JOBSHARED",kind="money"},
    {name="MPX_MONEY_EARN_PICKED_UP",kind="money"},
    {name="MPX_MONEY_EARN_PROPERTY_TRADE",kind="money"},
    {name="MPX_MONEY_EARN_ROCKSTAR_AWARD",kind="money"},
    {name="MPX_MONEY_EARN_SALVAGE_VEHICLES",kind="money"},
    {name="MPX_MONEY_EARN_SAL_YARD_INCOME",kind="money"},
    {name="MPX_MONEY_EARN_SELLING_VEH",kind="money"},
    {name="MPX_MONEY_EARN_SELL_CONTRABAND",kind="money"},
    {name="MPX_MONEY_EARN_SELL_NC_BONUS",kind="money"},
    {name="MPX_MONEY_EARN_SELL_NC_GOODS",kind="money"},
    {name="MPX_MONEY_EARN_SHARED",kind="money"},
    {name="MPX_MONEY_EARN_VEHICLE_EXPORT",kind="money"},
    {name="MPX_MONEY_EARN_WEEKLY_OBJECTIVE",kind="money"},
    {name="MPX_MONEY_SPENT_BIKER_BUSINESS",kind="money"},
    {name="MPX_MONEY_SPENT_BUY_SALVAGE_VEH",kind="money"},
    {name="MPX_MONEY_SPENT_VEHICLE_EXPORT",kind="money"},
    {name="MPX_NIGHTCLUB_EARNINGS",kind="money"},
    {name="MPX_NUM_CARS_SOLD_TODAY",kind="int"},
    {name="MPX_PROG_HUB_BOUNTY_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_CASINO_H_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_CAYO_H_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_CBR_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_CLBH_BAR_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_CWASH_SAFEEARNINGS",kind="money"},
    {name="MPX_PROG_HUB_DEN24_SAFEEARNINGS",kind="money"},
    {name="MPX_PROG_HUB_HEIST_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_KNOWAY_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_MFH_EARNINGS",kind="money"},
    {name="MPX_PROG_HUB_SALV23_EARN_PERF",kind="money"},
    {name="MPX_PROG_HUB_SALV23_EARN_SALV",kind="money"},
    {name="MPX_PROG_HUB_SALV23_EARN_SELL",kind="money"},
    {name="MPX_PROG_HUB_SALV23_EARN_TOW",kind="money"},
    {name="MPX_PROG_HUB_TYCOON25_EARNINGS",kind="money"},
    {name="MPX_RACES_LOST",kind="int"},
    {name="MPX_RACES_WON",kind="int"},
    {name="MPX_RACES_WON_PC",kind="int"},
    {name="MPX_SALV23_GEN_BS",kind="bitset"},
    {name="MPX_SALVAGE_PROPERTY_EARNINGS",kind="money"},
    {name="MPX_SUM23_SMOP_EARNINGS",kind="money"},
    {name="MPX_TIME_DRIVING_BIKE",kind="time"},
    {name="MPX_TIME_DRIVING_CAR",kind="time"},
    {name="MPX_TIME_DRIVING_HELI",kind="time"},
    {name="MPX_TIME_DRIVING_PLANE",kind="time"},
    {name="MPX_TUNER_EARNINGS",kind="money"},
    {name="MPX_VEH_SOLD_IN_A_DAY",kind="int"},
}
local timers={}
for k,r in pairs(routes) do timers[#timers+1]={id=k,group=r[1],name=r[2],ownership=r[3],defs=definitions[k].defs} end
table.sort(timers,function(a,b) if a.group==b.group then return a.name<b.name end return a.group<b.group end)
return {stats=stats,timers=timers}
