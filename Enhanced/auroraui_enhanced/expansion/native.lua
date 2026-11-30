 
local Reg=require('auroraui_enhanced.native_registry')
local rows={
 {"PED","SET_PED_RESET_FLAG",0xC1E8A365BF3B29F2,"void",{"Ped","int","BOOL"}},
 {"ENTITY","GET_ENTITY_HEIGHT_ABOVE_GROUND",0x1DD55701034110E5,"float",{"Entity"}},
 {"ENTITY","GET_ENTITY_VELOCITY",0x4805D2B1D8CF94A9,"Vector3",{"Entity"}},
 {"ENTITY","IS_ENTITY_IN_AIR",0x886E37EC497200B6,"BOOL",{"Entity"}},
 {"VEHICLE","GET_IS_VEHICLE_ENGINE_RUNNING",0xAE31E7DF9B5B132E,"BOOL",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_NUMBER_OF_PASSENGERS",0x24CB2137731FFE89,"int",{"Vehicle","BOOL","BOOL"}},
 {"VEHICLE","GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS",0xA7C4F2C6E744A550,"int",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_NUMBER_PLATE_TEXT",0x7CE1CCB9B293020E,"const char*",{"Vehicle"}},
 {"AUDIO","GET_PLAYER_RADIO_STATION_NAME",0xF6D733C32076AD03,"const char*",{}},
 {"AUDIO","SET_VEH_RADIO_STATION",0x1B9C0099CB942AC6,"void",{"Vehicle","const char*"}},
 {"ENTITY","DOES_ENTITY_EXIST",0x7239B21A38F536BA,"BOOL",{"Entity"}},
 {"ENTITY","GET_ENTITY_COORDS",0x3FEF770D40960D5A,"Vector3",{"Entity","BOOL"}},
 {"ENTITY","GET_ENTITY_HEADING",0xE83D4F9BA2A38914,"float",{"Entity"}},
 {"ENTITY","GET_ENTITY_HEALTH",0xEEF059FAD016D209,"int",{"Entity"}},
 {"ENTITY","GET_ENTITY_MAX_HEALTH",0x15D757606D170C3C,"int",{"Entity"}},
 {"ENTITY","GET_ENTITY_MODEL",0x9F47B058362C84B5,"Hash",{"Entity"}},
 {"ENTITY","GET_ENTITY_ROTATION",0xAFBD61CC738D9EB9,"Vector3",{"Entity","int"}},
 {"ENTITY","GET_ENTITY_SPEED",0xD5037BA82E12416F,"float",{"Entity"}},
 {"ENTITY","GET_ENTITY_SPEED_VECTOR",0x9A8D700A51CB7B0D,"Vector3",{"Entity","BOOL"}},
 {"ENTITY","IS_ENTITY_DEAD",0x5F9532F3B5CC2551,"BOOL",{"Entity","BOOL"}},
 {"ENTITY","SET_ENTITY_HEALTH",0x6B76DC1F3AE6E6A3,"void",{"Entity","int","Entity","Hash"}},
 {"HUD","GET_FIRST_BLIP_INFO_ID",0x1BEDE233E6CD2A1F,"Blip",{"int"}},
 {"HUD","GET_BLIP_COORDS",0x586AFE3FF72D996E,"Vector3",{"Blip"}},
 {"HUD","DOES_BLIP_EXIST",0xA6DB27D19ECBB7DA,"BOOL",{"Blip"}},
 {"HUD","SET_NEW_WAYPOINT",0xFE43368D2AA4F2FC,"void",{"float","float"}},
 {"MISC","GET_HASH_KEY",0xD24D37CC275948CC,"Hash",{"const char*"}},
 {"NETWORK","NETWORK_IS_GAME_IN_PROGRESS",0x10FAB35428CCC9D7,"BOOL",{}},
 {"NETWORK","NETWORK_IS_SESSION_STARTED",0x9DE624D2FC4B603F,"BOOL",{}},
 {"NETWORK","NETWORK_IS_IN_TRANSITION",0x68049AEFF83D8F0A,"BOOL",{}},
 {"PAD","IS_CONTROL_PRESSED",0xF3A21BCD95725A4A,"BOOL",{"int","int"}},
 {"PED","GET_VEHICLE_PED_IS_IN",0x9A9112A0FE9A4713,"Vehicle",{"Ped","BOOL"}},
 {"PED","SET_PED_CONFIG_FLAG",0x1913FE4CBF41C463,"void",{"Ped","int","BOOL"}},
 {"PED","GET_PED_CONFIG_FLAG",0x7EE53118C892B513,"BOOL",{"Ped","int","BOOL"}},
 {"PLAYER","PLAYER_PED_ID",0xD80958FC74E988A6,"Ped",{}},
 {"STREAMING","IS_MODEL_IN_CDIMAGE",0x35B9E0803292B641,"BOOL",{"Hash"}},
 {"STREAMING","IS_MODEL_VALID",0xC0296A2EDF545E92,"BOOL",{"Hash"}},
 {"STREAMING","IS_MODEL_A_PED",0x75816577FEA6DAD5,"BOOL",{"Hash"}},
 {"VEHICLE","SET_VEHICLE_DOORS_LOCKED",0xB664292EAECF7FA6,"void",{"Vehicle","int"}},
 {"VEHICLE","GET_PED_IN_VEHICLE_SEAT",0xBB40DD2270B65366,"Ped",{"Vehicle","int","BOOL"}},
 {"VEHICLE","GET_VEHICLE_DIRT_LEVEL",0x8F17BC8BA08DA62B,"float",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_DOOR_LOCK_STATUS",0x25BC98A59C2EA962,"int",{"Vehicle"}},
 {"VEHICLE","IS_VEHICLE_ON_ALL_WHEELS",0xB104CD1BABF302E2,"BOOL",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_ENGINE_HEALTH",0xC45D23BAF168AAB8,"float",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_PETROL_TANK_HEALTH",0x7D5DABE888D2D074,"float",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_ESTIMATED_MAX_SPEED",0x53AF99BAA671CA47,"float",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_CLASS",0x29439776AAA00A62,"int",{"Vehicle"}},
 {"VEHICLE","GET_VEHICLE_BODY_HEALTH",0xF271147EB7B40F12,"float",{"Vehicle"}},
}
local allowed={}
for _,r in ipairs(rows) do
 local key=r[1]..'.'..r[2]; local d=Reg.describe(key)
 if not d then Reg.register(table.unpack(r)); d=Reg.describe(key) end
 if d and not d.reason and d.hash==r[3] and d.return_type==r[4] and table.concat(d.args,',')==table.concat(r[5],',') then allowed[key]=true end
end
local M={}
function M.call(k,...) assert(allowed[k],'Native contract unavailable: '..k); return Reg.call(k,...) end
function M.read(k,...) local ok,v=pcall(M.call,k,...); if ok then return v end end
function M.offline() return M.read('NETWORK.NETWORK_IS_GAME_IN_PROGRESS')==false and M.read('NETWORK.NETWORK_IS_SESSION_STARTED')==false and M.read('NETWORK.NETWORK_IS_IN_TRANSITION')==false end
function M.ped() local p=M.call('PLAYER.PLAYER_PED_ID'); assert(type(p)=='number' and p>0 and M.call('ENTITY.DOES_ENTITY_EXIST',p)==true and M.call('ENTITY.IS_ENTITY_DEAD',p,false)==false,'Player unavailable'); return p end
function M.driver() local p=M.ped(); local v=M.call('PED.GET_VEHICLE_PED_IS_IN',p,false); assert(type(v)=='number' and v>0 and M.call('ENTITY.DOES_ENTITY_EXIST',v)==true and M.call('VEHICLE.GET_PED_IN_VEHICLE_SEAT',v,-1,false)==p,'Driver seat required'); return v,p end
return M
