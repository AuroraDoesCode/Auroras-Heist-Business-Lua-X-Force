 
local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local M={}
local function joaat(n) return A.hash(n) end
local trace=require('auroraui_enhanced.mission_trace')
local function log(message) trace.detail('SALE TRANSPORT',message) end
local scripts={'gb_smuggler','gb_gunrunning','gb_contraband_sell','gb_biker_contraband_sell','business_battles_sell','fm_content_smuggler_sell','fm_content_acid_lab_sell'}
local sale_monitor={names={gb_smuggler="Hangar air",gb_gunrunning="Bunker",gb_contraband_sell="Special Cargo",gb_biker_contraband_sell="Biker",business_battles_sell="Nightclub",fm_content_smuggler_sell="Hangar land",fm_content_acid_lab_sell="Acid Lab"}}
function sale_monitor.session() local ok=pcall(A.ready);return ok end
function sale_monitor.scan()
 local active,unknown={},{}
 for i,n in ipairs(scripts) do local c=A.threads(n);if type(c)~='number' then unknown[#unknown+1]=n elseif c>0 then active[#active+1]={name=n,count=c,supported=(i<=5 and n~="gb_contraband_sell") or n=="fm_content_acid_lab_sell"} end end
 return active,unknown
end
local function sale_host_status(n)
 if n=='business_battles_sell' then
  local pid=PLAYER.PLAYER_ID();local base=1893070+1+pid*615+10+37
  local mission,instance=A.global_read(base),A.global_read(base+16)
  if (mission==115 or mission==124) and math.tointeger(instance) and instance>=-1 and instance<=31 then
   local function query(fn) if type(fn)=='function' then local ok,h=pcall(fn,'BUSINESS_BATTLES_SELL',instance,0);if ok and type(h)=='number' and math.tointeger(h) and h>=0 and h<32 then return h end end end
   local a=query(NETWORK and NETWORK.NETWORK_GET_HOST_OF_SCRIPT);local b=query(A.binding('NETWORK','NETWORK_GET_HOST_OF_SCRIPT',nil));if a~=nil and b~=nil and a~=b then return nil,'Conflicting Nightclub host results' end
   return (a or b)==pid,'Nightclub instance host not verified'
  end
 end
 local ok,_,why=A.host(n,true);return ok,why or 'Sale host not verified'
end
local sale_categories = {
    {"Biker", false, {"BIKER_DISABLE_SELL_CONVOY", "BIKER_DISABLE_SELL_PROVEN", "BIKER_DISABLE_SELL_FRIENDS_IN_NEED", "BIKER_DISABLE_SELL_BORDER_PATROL", "BIKER_DISABLE_SELL_HELICOPTER_DROP", "BIKER_DISABLE_SELL_POSTMAN", "BIKER_DISABLE_SELL_AIR_DROP_AT_SEA", "BIKER_DISABLE_SELL_STING_OP"}},
    {"Bunker", true, {"GR_AMBUSHED_AMBUSHED_WEIGHTING", "GR_HILL_CLIMB_HILL_CLIMB_WEIGHTING", "GR_ROUGH_TERRAIN_ROUGH_TERRAIN_WEIGHTING"}},
    {"CEO", false, {"EXEC_DISABLE_SELL_AIRATTACKED", "EXEC_DISABLE_SELL_AIRDROP", "EXEC_DISABLE_SELL_AIRFLYLOW", "EXEC_DISABLE_SELL_AIRRESTRICTED", "EXEC_DISABLE_SELL_ATTACKED", "EXEC_DISABLE_SELL_DEFEND", "EXEC_DISABLE_SELL_NODAMAGE", "EXEC_DISABLE_SELL_SEAATTACKED", "EXEC_DISABLE_SELL_SEADEFEND", "EXEC_DISABLE_SELL_STING", "EXEC_DISABLE_SELL_STING_1", "EXEC_DISABLE_SELL_STING_2", "EXEC_DISABLE_SELL_STING_3", "EXEC_DISABLE_SELL_STING_4", "EXEC_DISABLE_SELL_STING_5", "EXEC_DISABLE_SELL_TRACKIFY"}},
    {"Hangar", true, {"SMUG_SELL_HEAVY_LIFTING_WEIGHTING", "SMUG_SELL_CONTESTED_WEIGHTING", "SMUG_SELL_AGILE_DELIVERY_WEIGHTING", "SMUG_SELL_FLYING_FORTRESS_WEIGHTING", "SMUG_SELL_AIR_DELIVERY_WEIGHTING", "SMUG_SELL_AIR_POLICE_WEIGHTING", "SMUG_SELL_UNDER_THE_RADAR_WEIGHTING"}},
    {"Nightclub", true, {"BB_SELL_MISSIONS_WEIGHTING_MULTI_DROP", "BB_SELL_MISSIONS_WEIGHTING_HACK_DROP", "BB_SELL_MISSIONS_WEIGHTING_ROADBLOCK", "BB_SELL_MISSIONS_WEIGHTING_PROTECT_BUYER", "BB_SELL_MISSIONS_WEIGHTING_UNDERCOVER_COPS", "BB_SELL_MISSIONS_WEIGHTING_OFFSHORE_TRANSFER", "BB_SELL_MISSIONS_WEIGHTING_NOT_A_SCRATCH", "BB_SELL_MISSIONS_WEIGHTING_FOLLOW_HELI", "BB_SELL_MISSIONS_WEIGHTING_FIND_BUYER"}},
}
    function M.finish(air_confirmed,expected_script) 
        assert(g_util.is_enhanced_version(), "Enhanced only")
        assert(SCRIPT.SET_LOCAL_I and SCRIPT.GET_LOCAL_I, "Script local API unavailable")
        assert(sale_monitor.session(), "Stable online session required")
        local found,unknown=sale_monitor.scan()
        assert(#unknown==0,"Sale thread query unavailable: "..table.concat(unknown,", "))
        assert(#found==1 and found[1].count==1,#found==0 and "No sale active" or "Multiple sale scripts or instances active")
        assert(found[1].supported,"Completion unsupported: "..sale_monitor.names[found[1].name])
        local active=found[1].name
        assert(not expected_script or active==expected_script,"No active "..(sale_monitor.names[expected_script] or "matching").." sale")
        if active=="fm_content_acid_lab_sell" then return M.acid_finish() end
        local hosted,reason=sale_host_status(active)
        assert(hosted==true,reason)
        log(active..': '..reason)
        local hash=joaat(active)
        local function read(i)
            local v=SCRIPT.GET_LOCAL_I(hash,i)
            assert(type(v)=="number" and v%1==0,"Invalid script local")
            return v
        end
        local writes
        if active=="gb_smuggler" then
            assert(air_confirmed, "Use Finish Hangar Air Sale only during an air sale")
            local base=1998  
            local subtype,stage,phase,result=read(base+2),read(base+761),read(base+770),read(base+771)
            assert(subtype>=15 and subtype<=25 and stage==1 and phase>0 and phase<18 and result==0,"Hangar air sale not in active delivery phase")
            local vehicles=read(base+1035)
            assert(vehicles>0 and vehicles<=8,"Invalid Hangar vehicle count")
            local per=({[15]=2,[16]=5,[17]=5,[20]=5,[21]=3,[22]=5,[24]=2,[25]=5})[subtype] or 1
            local required=vehicles*per; local delivered=read(base+1078)
            assert(delivered>=0 and delivered<=required,"Unexpected Hangar delivery count")
            local flags=base+6+63
            assert(read(flags)==8,"Hangar vehicle flag array unavailable")
            writes={}
            for i=0,vehicles-1 do
                local header=flags+1+i*3
                assert(read(header)==2,"Hangar flag row unavailable")
                local word=read(header+1)
                assert((word&(1<<5))==0 or (word&(1<<6))~=0,"Hangar vehicle failed")
                writes[#writes+1]={header+1,word|(1<<6)}
            end
            writes[#writes+1]={base+1078,required}
            writes[#writes+1]={base+771,3}
            writes[#writes+1]={base+770,18}
        elseif active=="gb_gunrunning" then
            assert(read(1276)==16,"Bunker subtype unsupported; use a compatible sale variant")
            read(2091); read(2049); writes={{2091,1},{2049,0}}
        elseif active=="gb_contraband_sell" then error("Special Cargo completion disabled: legacy shared flag overwrite is unverified")
        elseif active=="gb_biker_contraband_sell" then
            local target=read(912); assert(target>0,"Delivery target inactive"); writes={{860,target}}
        elseif active=="business_battles_sell" then
            local base=2395  
            local subtype,stage,result=read(base+30),read(base),read(base+28)
            assert(subtype>=6 and subtype<=15 and stage==1 and result==0,"Nightclub goods sale not in active delivery phase")
            local target=read(base+205); local drops=read(base+34+1+30)
            assert(read(base+33)==1 and target>0 and target<100 and drops==target,"Unsupported Nightclub delivery layout")
            writes={{base+204,target},{base+34+1+29,drops},{base+28,4},{base+27,30}}
        end
        for _,w in ipairs(writes) do
            assert(A.threads(active)==1,"Sale ended or thread count changed");assert(sale_host_status(active)==true,"Sale host changed")
            assert(SCRIPT.SET_LOCAL_I(hash,w[1],w[2])~=false,"Script local write rejected: "..w[1])
            local value=read(w[1])
            log(active.." local "..w[1].." requested "..w[2]..", readback "..tostring(value))
            assert(value==w[2],"Sale local readback mismatch: "..w[1])
        end
        return "Sale completion requested; check mission result"
    end
    function M.finish_source()
        assert(g_util.is_enhanced_version() and sale_monitor.session(),"Stable Enhanced online session required")
        local old=A.threads("gb_contraband_buy")
        local modern=A.threads("fm_content_cargo")
        assert(old~=nil and modern~=nil and old+modern==1,"Exactly one active cargo source mission required")
        local n=old==1 and "gb_contraband_buy" or "fm_content_cargo"; local h=joaat(n)
        local function get(i) return assert(math.tointeger(SCRIPT.GET_LOCAL_I(h,i)),"Invalid cargo source local") end
        local function check_host()
            assert(A.threads(n)==1,"Source mission ended or thread count changed")
            if modern==1 then
                local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),"Player ID unavailable")
                assert(pid>=0 and pid<32 and get(6014)==pid and get(6012)==1,"Not the verified modern cargo script host")
            else
                local hosted,reason=sale_host_status(n); assert(hosted==true,reason)
            end
        end
        check_host()
        local writes
        if old==1 then
            local phase,stage=get(639),get(825); get(826)
            assert(phase==1 and stage>=4 and stage<=6,"Cargo source not in active delivery phase")
            writes={{639,1},{825,6},{826,4}}
        else
             
             
            local flags,stage,result=get(6032),get(7330),get(7331)
            assert(stage==1 and result==0,"Modern cargo mission not in active sourcing phase")
            writes={{6032,flags|(1<<11)},{7331,3}}
        end
        for _,w in ipairs(writes) do
            check_host()
            assert(SCRIPT.SET_LOCAL_I(h,w[1],w[2])~=false and get(w[1])==w[2],"Cargo source readback mismatch")
        end
        log(n.." cargo source completion request verified")
        return "Cargo source completion requested; check mission result"
    end
    local acid = {sale="fm_content_acid_lab_sell", source="fm_content_acid_lab_source"}
    function acid.inspect(name)
        local h=joaat(name)
        assert(A.threads(name)==1,"No unique active Acid Lab mission")
        local fields=name==acid.sale and {{"required",162},{"delivered",163},{"player",5616},{"host",5614},{"stage",7098},{"result",7099},{"subtype",7164},{"phase",7104},{"progress",7166},{"target",7167},{"drop flags",7162},{"cargo count",304},{"cargo flags",5777}} or {{"player",7741},{"host",7739},{"stage",9067},{"result",9068}}
        local values={}
        for _,f in ipairs(fields) do values[#values+1]=f[1].."="..tostring(SCRIPT.GET_LOCAL_I(h,f[2])) end
        local message=name..": "..table.concat(values,"; "); return message
    end
    function acid.finish_sale()
        assert(g_util.is_enhanced_version() and sale_monitor.session(),"Stable Enhanced session required")
        assert(A.getstat("MPX_XM22_LAB_OWNED")~=0 and A.getstat("MPX_FACTORYSETUP6")==1,"Acid Lab not owned or set up")
        local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),"Player ID unavailable")
        assert(pid>=0 and pid<32,"Invalid player ID")
        local char=A.getstat("MPPLY_LAST_MP_CHAR"); assert(char==0 or char==1,"Character unavailable")
        local h=joaat(acid.sale)
        local function get(i) return assert(math.tointeger(SCRIPT.GET_LOCAL_I(h,i)),"Invalid Acid Lab local: "..i) end
        local function identity()
            assert(sale_monitor.session() and PLAYER.PLAYER_ID()==pid and A.getstat("MPPLY_LAST_MP_CHAR")==char,"Session or player changed")
            assert(A.threads(acid.sale)==1 and A.threads(acid.source)==0,"Acid Lab mission changed or source active")
            assert(get(5614)==1 and get(5616)==pid,"Local player is not verified Acid Lab host")
            assert(A.global_read(1893070+1+pid*615+10+36)==pid,"Local player is not sale organisation owner")
        end
        local function verify()
            identity(); assert(get(7098)==1 and get(7099)==0,"Sale not in active delivery stage")
        end
        verify()
        local subtype,phase,required,delivered=get(7164),get(7104),get(162),get(163)
        assert(delivered>=0 and delivered<=required,"Invalid delivery counter")
         
         
        if subtype==2 then
            assert(required==5 and get(7167)==1 and get(304)==1,"Unexpected Acid Lab Stash layout")
            if delivered==required and phase==2 then return "Acid Lab deliveries already complete; check exit objective" end
            assert(phase==1 and delivered<required,"Stash sale not in active delivery phase")
            local function check_stash()
                verify()
                assert(get(7164)==2 and get(162)==required and get(7167)==1 and get(304)==1,"Stash mission layout changed")
            end
            check_stash()
            assert(get(7104)==1 and get(163)==delivered,"Stash delivery state changed; retry")
            assert(SCRIPT.SET_LOCAL_I(h,163,required)~=false and get(163)==required,"Stash delivery count readback mismatch")
            check_stash()
            assert(get(163)==required,"Stash delivery count changed")
            local current_phase=get(7104)
            assert(current_phase==1 or current_phase==2,"Stash phase changed unexpectedly")
            if current_phase==1 then
                assert(SCRIPT.SET_LOCAL_I(h,7104,2)~=false and get(7104)==2,"Stash phase readback mismatch")
            end
            return "Acid Lab Stash delivery completion requested; follow exit objective and verify payout"
        end
        local multi=subtype==0 and required==10 and get(7167)==10
        local single=subtype==1 and required==1 and get(304)==1
        assert(multi or single,"Unsupported Acid Lab sale subtype")
        local writes={}
        if multi then
            local progress,flags=get(7166),get(7162)
            assert(progress>=0 and progress<=9 and (phase==1 or phase==2),"Reach active delivery phase first")
            assert(delivered==progress and (flags&2)==0,"Acid Lab delivery progress disagrees")
            writes={{7166,9},{7162,flags|2},{163,required}}
        else
            local flags=get(5777)
            assert(phase>=1 and phase<=3,"Reach active single cargo phase first")
            assert(delivered==0 and (flags&16)==0,"Cargo progress disagrees or already delivered")
            writes={{5777,flags|16},{163,required}}
        end
        for _,w in ipairs(writes) do
            verify(); assert(get(7164)==subtype and get(162)==required,"Sale subtype or target changed")
            assert(SCRIPT.SET_LOCAL_I(h,w[1],w[2])~=false and get(w[1])==w[2],"Acid Lab local readback mismatch: "..w[1])
            log("Acid Lab delivery local "..w[1].." verified")
        end
        verify(); assert(get(163)==required,"Delivery total not confirmed")
        if multi then assert(get(7166)==9 and (get(7162)&2)~=0,"Final drop not confirmed")
        else assert((get(5777)&16)~=0,"Cargo completion not confirmed") end
         
        assert(SCRIPT.SET_LOCAL_I(h,7099,1)~=false,"Sale result write rejected")
        if A.threads(acid.sale)==1 then assert(get(7099)==1,"Sale result readback mismatch") end
        log("Acid Lab experimental completion requested; check game transaction")
        return "Acid Lab completion requested; verify sale payout"
    end

M.acid_inspect=function(source) return acid.inspect(source and acid.source or acid.sale) end
M.acid_finish=acid.finish_sale
 
local experiment={biker="gb_biker_contraband_sell",bunker="gb_gunrunning",hangar_air="gb_smuggler",nightclub="business_battles_sell",acid_sell="fm_content_acid_lab_sell"}
function M.experimental_status(id)
 if id=="bunker" then return "Experimental: sale subtypes 14-19; active delivery phases only." end
 if id=="nightclub" then return "Experimental: checked per-vehicle drops; subtypes 6-15." end
 if id=="acid_sell" then return "Existing experimental Acid Lab subtypes 0-2." end
 if experiment[id] then return "Existing completion path; live variant coverage unverified." end
 return "Unavailable: completion transition not mapped."
end
function M.experimental_available(id) return experiment[id]~=nil end
function M.experimental(id)
 local n=assert(experiment[id],"No mapped experimental completion for this controller")
 A.ready(); assert(A.threads(n)==1,"Expected one active "..n.." instance")
 if id=="acid_sell" then return M.finish(false,n) end
 if id=="biker" or id=="hangar_air" then return M.finish(id=="hangar_air",n) end
 local active,unknown=sale_monitor.scan();assert(#unknown==0 and #active==1 and active[1].name==n and active[1].count==1,"A single matching sale is required")
 local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),"Player unavailable")
 local char=A.getstat("MPPLY_LAST_MP_CHAR");assert(char==0 or char==1,"Invalid character")
 local h=joaat(n)
 local function get(i) return assert(math.tointeger(A.local_read(h,i)),"Invalid local: "..i) end
 local function identity()
  A.ready(); assert(PLAYER.PLAYER_ID()==pid and A.getstat("MPPLY_LAST_MP_CHAR")==char,"Player changed")
  assert(A.threads(n)==1,"Mission changed")
  local hosted,reason=sale_host_status(n);assert(hosted==true,reason)
 end
 identity()
 local plan={};local guard
 local function add(i,v) local before=get(i); if before~=v then plan[#plan+1]={i,v,before} end end
 if id=="bunker" then
   
  local b=1275;local subtype,stage,phase,result,vehicles,delivered=get(b+1),get(b+573),get(b+581),get(b+582),get(b+774),get(b+816)
  assert(subtype>=14 and subtype<=19 and stage==1 and result==0,"Not an active Bunker sale")
  assert(phase==4 or phase==10 or (phase==11 and subtype~=14),"Bunker delivery phase not mapped for this subtype")
  assert(vehicles>=1 and vehicles<=8,"Invalid Bunker vehicle count")
  local per=(subtype==14 or subtype==16 or subtype==19) and 5 or 1
  local required=vehicles*per; assert(delivered>=0 and delivered<=required,"Unexpected Bunker progress")
  local arr=b+4+63;assert(get(arr)==8,"Bunker flags array mismatch")
  guard=function() assert(get(b+1)==subtype and get(b+573)==stage and get(b+581)==phase and get(b+582)==result and get(b+774)==vehicles,"Bunker state changed") end
  add(b+816,required)
  for i=0,vehicles-1 do
   local row=arr+1+i*3; assert(get(row)==2,"Bunker flag row mismatch")
   local f=get(row+1);assert((f&(1<<5))==0,"Bunker vehicle failed; refusing full delivery")
   add(row+1,f|(1<<6))
  end
 elseif id=="nightclub" then
   
  local b=2395;local subtype,stage,phase,result,vehicles,delivered,required=get(b+30),get(b),get(b+27),get(b+28),get(b+33),get(b+204),get(b+205)
  assert(subtype>=6 and subtype<=15 and stage==1 and result==0,"Not an active Nightclub goods sale")
  assert(phase>=1 and phase<30,"Nightclub phase outside active range")
  assert(vehicles>=1 and vehicles<=4 and get(b+34)==4,"Nightclub vehicle array mismatch")
  assert(required>=1 and required<=100 and delivered>=0 and delivered<=required,"Invalid Nightclub target")
  guard=function() assert(get(b+30)==subtype and get(b)==stage and get(b+27)==phase and get(b+28)==result and get(b+33)==vehicles and get(b+205)==required,"Nightclub state changed") end
  local sum,done=0,0;local rows={}
  for i=0,vehicles-1 do
   local row=b+34+1+i*42;local count,target=get(row+29),get(row+30)
   assert(target>=1 and target<=10 and count>=0 and count<=target,"Nightclub drop layout mismatch")
    
   assert(get(row+11)==1,"Nightclub flag array layout mismatch")
   local f=get(row+12);assert((f&(1<<2))==0,"Nightclub vehicle failed")
   sum=sum+target;done=done+count;rows[#rows+1]={row=row,target=target,flags=f}
  end
  assert(sum==required and done==delivered,"Nightclub total disagrees with vehicle rows")
  for _,r in ipairs(rows) do add(r.row+29,r.target) end
  add(b+204,required)
  for _,r in ipairs(rows) do add(r.row+12,r.flags|(1<<1)) end
 end
  
 identity();guard();for _,w in ipairs(plan) do assert(get(w[1])==w[3],"Mission changed before experimental action") end
 if #plan==0 then return "Delivery counters already complete; check remaining objective" end
 local applied=0
 for _,w in ipairs(plan) do
  local ok,e=pcall(function()
   identity();guard();assert(get(w[1])==w[3],"Mission state changed during request")
   assert(SCRIPT.SET_LOCAL_I(h,w[1],w[2])~=false,"Local write rejected")
   applied=applied+1
   assert(get(w[1])==w[2],"Local readback mismatch")
  end)
  if not ok then error("Experimental request stopped after "..applied.." writes: "..tostring(e)) end
 end
 return "Experimental delivery request applied; check mission objective and result"
end
local jobs={}; local mapping={Biker='gb_biker_contraband_sell',Bunker='gb_gunrunning',CEO='gb_contraband_sell',Hangar='gb_smuggler',Nightclub='business_battles_sell'}
local function category(n) for _,d in ipairs(sale_categories) do if d[1]==n then return d end end;error('Unknown sale category') end
local function access(d) return d[2] and g_tunables.get_float or g_tunables.get_int,d[2] and g_tunables.set_float or g_tunables.set_int,d[2] and 0.0 or 1 end
local function restore(n)
 local j=jobs[n];if not j then return end;j.enabled=false
 local d=category(n);local get,set=access(d);local failures=0
 for key,v in pairs(j.originals) do local ok=pcall(function() local h=joaat(key);if get(h)~=v then assert(set(h,v)~=false) end;assert(get(h)==v) end);if ok then j.originals[key]=nil else failures=failures+1 end end
 j.last=failures==0 and 'Original weights restored' or 'Restore pending: '..failures
 return failures==0
end
local function apply(n,j) local d=category(n);local get,set,target=access(d);for _,key in ipairs(d[3]) do local h=joaat(key);if get(h)~=target then assert(set(h,target)~=false,'Filter rejected: '..key);assert(get(h)==target,'Filter readback mismatch: '..key) end end end
function M.status(n) return jobs[n] and jobs[n].last or 'Off' end
function M.enabled(n) return jobs[n] and jobs[n].enabled or false end
function M.set(n,v)
 if not v then return restore(n) end
 local char=F.ready();local pid=PLAYER.PLAYER_ID();for other,j in pairs(jobs) do assert(other==n or not j.enabled,'Another sale filter is active') end;assert(restore(n)~=false,'Previous restore pending');local active,unknown=sale_monitor.scan();assert(#active==0 and #unknown==0,'Enable before launching a sale')
 local d=category(n);local get=access(d);local j={originals={},enabled=true,char=char,pid=pid,armed=A.now(),next=0,last='Armed for one sale'}
 for _,key in ipairs(d[3]) do local x=get(joaat(key));assert(type(x)=='number' and x==x and math.abs(x)<math.huge,'Invalid tunable: '..key);j.originals[key]=x end
 jobs[n]=j;local ok,e=pcall(apply,n,j);if not ok then restore(n);error(e) end
end
function M.stop_all() for n in pairs(jobs) do restore(n) end end
function M.tick(now)
 for n,j in pairs(jobs) do if j.enabled and (type(now)~='number' or now~=now or math.abs(now)==math.huge or now<j.armed) then restore(n) elseif j.enabled and now>=j.next then
 j.next=now+1000;local ok,e=pcall(function()
 A.ready();assert(PLAYER.PLAYER_ID()==j.pid and A.getstat('MPPLY_LAST_MP_CHAR')==j.char,'Player or character changed');local active,unknown=sale_monitor.scan();assert(#unknown==0,'Sale query unavailable');assert(#active<=1,'Multiple sale scripts')
 if #active==1 then assert(active[1].name==mapping[n] and active[1].count==1,'Different sale detected');j.seen=true;j.last='Sale running';j.missing=0
 elseif j.seen then j.missing=(j.missing or 0)+1;if j.missing>=2 then restore(n) end
 elseif now-j.armed>=300000 or now<j.armed then restore(n)
 elseif now>=(j.apply_at or 0) then apply(n,j);j.apply_at=now+5000 end
 end);if not ok then restore(n);j.last=j.last..'; '..tostring(e) end
 end end
end
function M.summary() local a,u=sale_monitor.scan();if #u>0 then return 'Mission query unavailable' end;if #a==0 then return 'No active sale' end;return a[1].name..' ('..#a..' active)' end
return M
