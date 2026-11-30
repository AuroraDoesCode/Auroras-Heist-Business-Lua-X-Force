local R=require('auroraui_enhanced.vehicles.runtime')
local M={}
local function clean(v)
 if type(v)~='string' then return end
 v=v:gsub('~[^~]*~',''):gsub('%c',' '):gsub('^%s+',''):gsub('%s+$','')
 if v=='' or v:upper()=='NULL' or v:upper()=='STRING' or v:upper()=='UNDEFINED' then return end
 return v
end
function M.resolve(key,fallback)
 key=clean(key); if not key then return fallback end
 if UI and type(UI.GET_LABEL_TEXT)=='function' then local ok,v=pcall(UI.GET_LABEL_TEXT,key); if ok then local name=clean(v); if name and name~=key then return name end end end
 if key:find('%s') or (key:find('%l') and not key:find('_',1,true)) then return key end
 return fallback
end
local standard={ [12]={'Street Brakes','Sport Brakes','Race Brakes'},[13]={'Street Transmission','Sports Transmission','Race Transmission'},[15]={'Lowered Suspension','Street Suspension','Sport Suspension','Competition Suspension'},[14]={'Truck Horn','Cop Horn','Clown Horn'} }
local function fallback(p,i)
 if p.slot==11 then return 'EMS Upgrade, Level '..i end
 if p.slot==16 and p.count==5 then return 'Armour Upgrade '..(i*20)..'%' end
 return standard[p.slot] and standard[p.slot][i] or p.name..' '..i
end
function M.options(v,p)
 assert(R.current()==v,'Vehicle changed')
 local items={'Stock'}; for i=1,p.count do items[i+1]=M.resolve(R.get(v,'GET_MOD_TEXT_LABEL',p.slot,i-1),fallback(p,i)) end
 local n=math.tointeger(R.get(v,'GET_VEHICLE_MOD',p.slot)); return {items=items,selected=n and n>=-1 and n<p.count and n+2 or 1}
end
function M.scan(v,body,performance)
 R.init_mod_kit(v)
 local d={body={},performance={}}; local function available(pair)
  local n=math.tointeger(R.get(v,'GET_NUM_VEHICLE_MODS',pair[1])); if n and n>0 and n<=512 then return {slot=pair[1],name=pair[2],count=n} end
 end
 for _,pair in ipairs(body) do local p=available(pair); if p then d.body[#d.body+1]=p end end
 for _,pair in ipairs(performance) do local p=available(pair); if p then d.performance[p.slot]=M.options(v,p) end end
 return d
end
return M
