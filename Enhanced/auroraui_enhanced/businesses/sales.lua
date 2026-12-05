 
local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local M={}
local function joaat(n) return A.hash(n) end
local trace=require('auroraui_enhanced.mission_trace')
local function log(message) trace.detail('SALE TRANSPORT',message) end
local scripts={'gb_smuggler','gb_gunrunning','gb_contraband_sell','gb_biker_contraband_sell','business_battles_sell','fm_content_smuggler_sell','fm_content_acid_lab_sell','gb_vehicle_export'}
local sale_monitor={names={gb_smuggler="Hangar air",gb_gunrunning="Bunker",gb_contraband_sell="Special Cargo",gb_biker_contraband_sell="Biker",business_battles_sell="Nightclub",fm_content_smuggler_sell="Hangar land",fm_content_acid_lab_sell="Acid Lab",gb_vehicle_export="Vehicle Cargo"}}
function sale_monitor.session() local ok=pcall(A.ready);return ok end
function sale_monitor.scan()
 local active,unknown={},{}
 for i,n in ipairs(scripts) do local c=A.threads(n);if type(c)~='number' then unknown[#unknown+1]=n elseif c>0 then active[#active+1]={name=n,count=c,supported=true} end end
 return active,unknown
end
 
 
local function hangar_host_status()
 local function valid(v) return type(v)=='number' and math.tointeger(v)~=nil and v>=0 and v<32 end
 local ok,pid=pcall(function() return PLAYER.PLAYER_ID() end)
 if not ok or not valid(pid) then return nil,'Hangar local player ID unavailable',true end
 local base=1893070+1+pid*615+10+37
 local readok,mission,instance=pcall(function() return A.global_read(base),A.global_read(base+16) end)
 log(string.format('Hangar host metadata player=%s mission=%s instance=%s read_ok=%s',tostring(pid),tostring(mission),tostring(instance),tostring(readok)))
 if not readok or (mission~=110 and mission~=111 and mission~=112) then return nil,nil,false end
 if type(instance)~='number' or not math.tointeger(instance) or instance< -1 or instance>31 then
  return nil,'Hangar mission instance ID invalid',true
 end
 local function query(fn,label,name)
  if type(fn)~='function' then log('Hangar host '..label..'=unavailable');return nil end
  local success,h=pcall(fn,name,instance,0)
  log('Hangar host '..label..' name='..name..' instance='..instance..' host='..tostring(h)..' ok='..tostring(success))
  if success and valid(h) then return h end
 end
 local wrapper=NETWORK and NETWORK.NETWORK_GET_HOST_OF_SCRIPT
 local native=type(A.binding)=='function' and A.binding('NETWORK','NETWORK_GET_HOST_OF_SCRIPT',nil) or nil
 local a=query(wrapper,'wrapper','GB_SMUGGLER')
 local b=query(native,'registry','GB_SMUGGLER')
 if a==nil then a=query(wrapper,'wrapper','gb_smuggler') end
 if b==nil then b=query(native,'registry','gb_smuggler') end
 if a~=nil and b~=nil and a~=b then return nil,'Conflicting Hangar host results',true end
 local host=a or b
 if host==nil then return nil,'No verified script host returned for gb_smuggler (mission '..mission..', instance '..instance..'); see config/log.txt',true end
 if host~=pid then return false,'Hangar instance host is player '..host..', local player '..pid,true end
 return true,'Hangar instance host verified (instance '..instance..', player '..pid..')',true
end
 
local classic_missions={gb_vehicle_export={[73]=true,[74]=true},gb_contraband_sell={[67]=true},gb_biker_contraband_sell={[91]=true},gb_gunrunning={[107]=true,[108]=true}}
local function classic_host_status(n)
 local ids=classic_missions[n];if not ids then return nil,nil,false end
 local pid=PLAYER.PLAYER_ID();local base=1893070+1+pid*615+10+37
 local ok,mission,instance=pcall(function() return A.global_read(base),A.global_read(base+16) end)
 if not ok or not ids[mission] then return nil,nil,false end
 if type(instance)~='number' or not math.tointeger(instance) or instance< -1 or instance>31 then return nil,'Invalid sale instance',true end
 local hosts={}
 for _,fn in ipairs({NETWORK and NETWORK.NETWORK_GET_HOST_OF_SCRIPT or false,A.binding('NETWORK','NETWORK_GET_HOST_OF_SCRIPT',nil) or false}) do
  if type(fn)=='function' then
   for _,name in ipairs({n:upper(),n}) do
    local good,h=pcall(fn,name,instance,0)
    log(n..' instance='..instance..' lookup='..name..' host='..tostring(h)..' ok='..tostring(good))
    if good and type(h)=='number' and math.tointeger(h) and h>=0 and h<32 then hosts[h]=true;break end
   end
  end
 end
 local host,count=nil,0;for h in pairs(hosts) do host=h;count=count+1 end
 if count~=1 then return nil,'No unique verified instance host for '..n,true end
 return host==pid,'Sale instance '..instance..' host '..host..' local '..pid,true
end
local function sale_host_status(n)
 local known,why,resolved=classic_host_status(n);if resolved then return known,why end
 if n=='gb_smuggler' then
  local hosted,reason,resolved=hangar_host_status()
  if resolved then return hosted,reason end
 end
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
    {"Hangar", true, {"SMUG_SELL_HEAVY_LIFTING_WEIGHTING", "SMUG_SELL_CONTESTED_WEIGHTING", "SMUG_SELL_AGILE_DELIVERY_WEIGHTING", "SMUG_SELL_FLYING_FORTRESS_WEIGHTING", "SMUG_SELL_AIR_DELIVERY_WEIGHTING", "SMUG_SELL_AIR_POLICE_WEIGHTING", "SMUG_SELL_UNDER_THE_RADAR_WEIGHTING", "SMUG_SELL_FLY_LOW_WEIGHTING", "SMUG_SELL_PRECISION_DELIVERY_WEIGHTING"}},
    {"Nightclub", true, {"BB_SELL_MISSIONS_WEIGHTING_MULTI_DROP", "BB_SELL_MISSIONS_WEIGHTING_HACK_DROP", "BB_SELL_MISSIONS_WEIGHTING_ROADBLOCK", "BB_SELL_MISSIONS_WEIGHTING_PROTECT_BUYER", "BB_SELL_MISSIONS_WEIGHTING_UNDERCOVER_COPS", "BB_SELL_MISSIONS_WEIGHTING_OFFSHORE_TRANSFER", "BB_SELL_MISSIONS_WEIGHTING_NOT_A_SCRATCH", "BB_SELL_MISSIONS_WEIGHTING_FOLLOW_HELI", "BB_SELL_MISSIONS_WEIGHTING_FIND_BUYER"}},
}
    function M.finish(air_confirmed,expected_script,expected_subtype) 
        assert(g_util.is_enhanced_version(), "Enhanced only")
        assert(SCRIPT.SET_LOCAL_I and SCRIPT.GET_LOCAL_I, "Script local API unavailable")
        assert(sale_monitor.session(), "Stable online session required")
        local found,unknown=sale_monitor.scan()
        assert(#unknown==0,"Sale thread query unavailable: "..table.concat(unknown,", "))
        if #found==0 then
            local details={};for _,name in ipairs(scripts) do local count,method=A.threads(name);details[#details+1]=name..'='..tostring(count)..' ('..tostring(method)..')' end
            trace.event('SALE DETECTION REJECTED',table.concat(details,' | '))
        end
        assert(#found==1 and found[1].count==1,#found==0 and "No sale active according to thread query; see log.txt" or "Multiple sale scripts or instances active")
        assert(found[1].supported,"Completion unsupported: "..sale_monitor.names[found[1].name])
        local active=found[1].name
        assert(not expected_script or active==expected_script,"No active "..(sale_monitor.names[expected_script] or "matching").." sale")
        if active=="gb_vehicle_export" then return M.finish_vehicle_export() end
        if active=="gb_contraband_sell" then return M.finish_warehouse() end
        if active=="fm_content_acid_lab_sell" then return M.acid_finish() end
        if active=="fm_content_smuggler_sell" then return M.finish_land() end
        local hosted,reason=sale_host_status(active)
        assert(hosted==true,reason)
        log(active..': '..reason)
        local hash=joaat(active)
        local function read(i)
            local v=SCRIPT.GET_LOCAL_I(hash,i)
            assert(type(v)=="number" and v%1==0,"Invalid script local")
            return v
        end
        local writes,finish_message
        if active=="gb_smuggler" then
            assert(air_confirmed, "Use Finish Hangar Air Sale only during an air sale")
            local base=1998  
            local subtype,stage,phase,result=read(base+2),read(base+761),read(base+770),read(base+771)
            assert(subtype>=15 and subtype<=25 and stage==1 and phase>0 and phase<18 and result==0,"Hangar air sale not in active delivery phase")
            if expected_subtype then assert(subtype==expected_subtype,"Expected Seabreeze (subtype 16), found "..subtype) end
            local vehicles=read(base+1035)
            if expected_subtype==16 then assert(vehicles>=1 and vehicles<=3,"Unexpected Seabreeze aircraft count") end
            assert(vehicles>0 and vehicles<=8,"Invalid Hangar vehicle count")
            local per=({[15]=2,[16]=5,[17]=5,[20]=5,[21]=3,[22]=5,[24]=2,[25]=5})[subtype] or 1
            local required=vehicles*per; local delivered=read(base+1078)
            finish_message=string.format("Hangar subtype %d: %d/%d requested; check mission result",subtype,required,required)
            trace.event("HANGAR FINISH TARGET",string.format("subtype=%d aircraft=%d deliveries=%d/%d -> %d/%d",subtype,vehicles,delivered,required,required,required))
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
        elseif active=="gb_biker_contraband_sell" then
            local target,delivered=read(912),read(860); assert(target>0 and delivered>=0 and delivered<=target,"Delivery target inactive or inconsistent"); trace.event("BIKER FINISH TARGET",string.format("subtype=%d progress=%d/%d",read(755),delivered,target)); writes={{860,target}}
        elseif active=="business_battles_sell" then
            local base=2395  
            local subtype,stage,result=read(base+30),read(base),read(base+28)
            assert(subtype>=6 and subtype<=15 and stage==1 and result==0,"Nightclub goods sale not in active delivery phase")
            local target=read(base+205); local drops=read(base+34+1+30)
            assert(read(base+33)==1 and target>0 and target<100 and drops==target,"Unsupported Nightclub delivery layout")
            writes={{base+204,target},{base+34+1+29,drops},{base+28,4},{base+27,30}}
        end
        for _,w in ipairs(writes) do
            assert(A.threads(active)==1,"Sale ended or thread count changed");local still_host,host_reason=sale_host_status(active);assert(still_host==true,host_reason or "Sale host changed")
            assert(SCRIPT.SET_LOCAL_I(hash,w[1],w[2])~=false,"Script local write rejected: "..w[1])
            local value=read(w[1])
            log(active.." local "..w[1].." requested "..w[2]..", readback "..tostring(value))
            assert(value==w[2],"Sale local readback mismatch: "..w[1])
        end
        return finish_message or "Sale completion requested; check mission result"
    end
     
     
     
     
     
    function M.finish_land()
        local n='fm_content_smuggler_sell'; local h=joaat(n)
        assert(g_util.is_enhanced_version(), 'Enhanced only')
        assert(SCRIPT.SET_LOCAL_I and SCRIPT.GET_LOCAL_I,'Script local API unavailable')
        A.ready()
        local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable')
        local char=A.getstat('MPPLY_LAST_MP_CHAR')
        assert(pid>=0 and pid<32 and (char==0 or char==1),'Invalid player or character')
        local function read(i) return assert(math.tointeger(SCRIPT.GET_LOCAL_I(h,i)),'Invalid land local '..i) end
        local instance=read(4080);local participant=read(4069)
        assert(instance>=-1 and instance<=31 and participant>=0 and participant<8,'Invalid land mission identity')
        local row=4880+participant*189
        local config=read(4789);local target=read(213)
        assert(config>=0 and config<=14,'Unknown Hangar land configuration '..config)
        local family_id=math.floor(config/5)
        local family=({'Trailer','Dune Buggy','Agile'})[family_id+1]
        local owner=1893070+1+pid*615+10+36
        local function identity()
            A.ready();assert(PLAYER.PLAYER_ID()==pid and A.getstat('MPPLY_LAST_MP_CHAR')==char,'Player or character changed')
            local active,unknown=sale_monitor.scan()
            assert(#unknown==0 and #active==1 and active[1].name==n and active[1].count==1,'Exactly one Hangar land sale required')
            assert(read(4079)==315 and read(4080)==instance and read(4065)==pid and read(4069)==participant and read(4070)==participant,'Land mission identity changed')
            assert(read(4061)==1 and read(4063)==1 and read(4064)==1,'Land script-context host not verified')
            assert(A.global_read(owner)==pid,'Local player is not the sale owner')
             
             
            local fns={NETWORK and NETWORK.NETWORK_GET_HOST_OF_SCRIPT or false, type(A.binding)=='function' and A.binding('NETWORK','NETWORK_GET_HOST_OF_SCRIPT',nil) or false}
            for _,fn in ipairs(fns) do
                if type(fn)=='function' then
                    local ok,host=pcall(fn,n,instance,0)
                    if not ok or type(host)~='number' or not math.tointeger(host) or host<0 or host>=32 then ok,host=pcall(fn,'FM_CONTENT_SMUGGLER_SELL',instance,0) end
                    if ok and type(host)=='number' and math.tointeger(host) and host>=0 and host<32 then assert(host==pid,'Land named script host disagrees with controller') end
                end
            end
        end
        local function guard()
            identity()
            assert(read(4789)==config and read(4788)==family_id and read(213)==target and read(4879)==8,'Land configuration changed')
            assert(read(4727)==1 and read(4728)==0 and read(row+112)==1 and read(4733)>=1,'Land sale not in active delivery stage; collect vehicle first')
        end
        guard()
        local delivered=read(214);assert(delivered>=0 and delivered<=target,'Unexpected land payout progress')
        local plan={}
        local function add(i,v) local old=read(i); if old~=v then plan[#plan+1]={i,v,old} end end
        if family=='Trailer' then
            assert(target==1,'Unexpected Trailer delivery target')
            assert(read(4733)>=1,'Collect the Trailer first')
             
            assert(read(4083)==4,'Land success bitfield layout mismatch')
            add(4084,read(4084)|(1<<11))
        elseif family=='Dune Buggy' then
            assert(read(4795)>=1 and target==(read(4795)==1 and 5 or 10),'Unexpected Dune Buggy delivery target')
            assert(read(4766)==1 and read(row+161)==1,'Dune Buggy bitfield layout mismatch')
             
            local hostflags,playerflags=read(4766+1),read(row+162)
            local mask=(1<<target)-1
             
            assert(((hostflags|playerflags)&0x3ff&(~mask))==0,'Unexpected Dune Buggy drop flags')
            add(row+162,playerflags|mask)
        else
             
            assert(target>=1 and target<=10 and read(1050)==target,'Unexpected Agile checkpoint layout')
            local progress=read(row+187)
            assert(progress>=0 and progress<=target,'Unexpected Agile delivery progress')
            add(row+187,target)
        end
        add(214,target)
        trace.event('HANGAR LAND FINISH TARGET',string.format('configuration=%d family=%s instance=%d participant=%d delivered=%d/%d',config,family,instance,participant,delivered,target))
        for _,w in ipairs(plan) do
            guard();assert(read(w[1])==w[3],'Land state changed before write')
            assert(SCRIPT.SET_LOCAL_I(h,w[1],w[2])~=false and read(w[1])==w[2],'Land local write/readback failed '..w[1])
            log(n..' local '..w[1]..' verified')
        end
        guard();assert(read(214)==target,'Land delivery count not verified')
         
         
        assert(SCRIPT.SET_LOCAL_I(h,4728,3)~=false,'Land result write rejected')
        if A.threads(n)==1 then assert(read(4728)==3,'Land result readback mismatch') end
        trace.event('HANGAR LAND FINISH REQUEST',family..' '..target..'/'..target..' configuration='..config)
        return string.format('Hangar land %s (%d): %d/%d requested; check mission result',family,config,target,target)
    end
    function M.finish_hangar()
        local air,land=A.threads('gb_smuggler'),A.threads('fm_content_smuggler_sell')
        assert(air~=nil and land~=nil and air+land==1,'Exactly one active Hangar air or land sale required')
        if air==1 then return M.finish(true,'gb_smuggler') end
        return M.finish(false,'fm_content_smuggler_sell')
    end
    function M.finish_seabreeze() return M.finish(true,"gb_smuggler",16) end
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
         
         
         
        local exit_phase=({[0]=3,[1]=4,[2]=2})[subtype]
        assert(exit_phase,"Unsupported Acid Lab sale subtype")
        local multi=subtype==0 and required==10 and get(7167)==10
        local single=subtype==1 and required==1 and get(304)==1
        local stash=subtype==2 and required==5 and get(7167)==1 and get(304)==1
        assert(multi or single or stash,"Unexpected Acid Lab sale layout")
        if phase==exit_phase then
            return "Acid Lab already in exit stage; leave the area and verify payout"
        end
        assert(phase>=1 and phase<exit_phase,"Reach active delivery phase first")
        local function write(index,value)
            verify()
            assert(get(7164)==subtype and get(162)==required,"Sale subtype or target changed")
            local current=get(7104)
            assert(current>=1 and current<=exit_phase,"Unexpected Acid Lab phase")
            assert(SCRIPT.SET_LOCAL_I(h,index,value)~=false and get(index)==value,"Acid Lab local readback mismatch: "..index)
        end
        local writes={}
        if multi then
            local progress,flags=get(7166),get(7162)
            assert(progress>=0 and progress<=9 and (flags&2~=0 or delivered==progress),"Acid Lab delivery progress disagrees")
             
            writes={{7166,9},{7162,flags|2}}
        elseif single then
             
            local flags=get(5777)
            writes={{5777,flags|16}}
        else
             
            assert(get(7251)==5,"Unexpected stash record array length")
            for i=0,4 do
                local v=get(7252+i)
                assert(v==-1 or (v>=i*3 and v<=i*3+2),"Invalid stash record "..i)
                if v==-1 then writes[#writes+1]={7252+i,i*3} end
            end
        end
        for _,w in ipairs(writes) do write(w[1],w[2]) end
        write(163,required)
         
        local current=get(7104)
        if current~=exit_phase then
            write(7105,current)
            write(7106,get(7106)|(1<<exit_phase))
            if get(7104)~=exit_phase then write(7104,exit_phase) end
        end
        log(string.format("ACID EXIT REQUEST subtype=%d phase=%d->%d delivered=%d/%d result=unchanged",subtype,phase,exit_phase,get(163),required))
        return "Acid Lab delivery completion requested; leave the area and verify payout"
    end

M.acid_inspect=function(source) return acid.inspect(source and acid.source or acid.sale) end
M.acid_finish=acid.finish_sale
 
 
 
 
function M.finish_warehouse()
 local n='gb_contraband_sell';local h=joaat(n)
 A.ready()
 local pid=assert(math.tointeger(PLAYER.PLAYER_ID()),'Player unavailable')
 assert(pid>=0 and pid<32,'Invalid player')
 local char=A.getstat('MPPLY_LAST_MP_CHAR');assert(char==0 or char==1,'Invalid character')
 local function get(i) return assert(math.tointeger(A.local_read(h,i)),'Invalid warehouse local '..i) end
 local meta=1893070+1+pid*615+10+37
 local mission,instance=A.global_read(meta),A.global_read(meta+16)
 local function identity()
  A.ready();assert(PLAYER.PLAYER_ID()==pid and A.getstat('MPPLY_LAST_MP_CHAR')==char,'Player or character changed')
  local active,unknown=sale_monitor.scan()
  assert(#unknown==0 and #active==1 and active[1].name==n and active[1].count==1,'Exactly one active warehouse sale required')
  assert(A.global_read(meta)==mission and A.global_read(meta+16)==instance,'Warehouse mission instance changed')
  local hosted,reason=sale_host_status(n);assert(hosted==true,reason)
 end
 identity()
 local stage,phase,result,subtype,configuration,quantity=get(576),get(581),get(582),get(583),get(1159),get(1171)
 local warehouse=get(630);local flags=get(577);local progress=get(633)
 assert(stage==1 and phase==1 and result==0,'Warehouse not in active delivery phase')
 assert(subtype>=0 and subtype<=13,'Warehouse subtype not mapped: '..subtype)
 assert(quantity>=1 and quantity<=111 and A.global_read(1951061)==quantity,'Warehouse cargo quantity unavailable or inconsistent')
 assert(warehouse~=-1,'Warehouse identity unavailable')
 assert((flags&(1<<1))~=0 and (flags&(1<<17))==0 and get(637)==-1,'Warehouse vehicles not ready or failure pending')
 local vehicle_counts={[0]=1,[1]=2,[2]=1,[3]=1,[4]=1,[5]=2,[6]=3,[7]=3}
 local vehicles=assert(vehicle_counts[configuration],'Warehouse configuration not mapped: '..configuration)
  
 assert((subtype<=6 and configuration>=4 and configuration<=6) or (subtype>=7 and subtype<=11 and (configuration==0 or configuration==1 or configuration==2 or (subtype==9 and configuration==7))) or (subtype>=12 and configuration==3),'Warehouse subtype/configuration mismatch')
 local per=1
 if subtype==7 or subtype==8 or subtype==11 then per=quantity<=4 and 3 or quantity<=9 and 6 or 10
 elseif subtype==1 or subtype==2 or subtype==10 then per=5 end
 local target=vehicles*per
 assert(progress>=0 and progress<=target,'Warehouse delivery progress outside mapped range')
 assert(get(611)==3 and get(638)==3,'Warehouse vehicle/drop array mismatch')
 local plan={};local function add(i,v) local old=get(i);if old~=v then plan[#plan+1]={i,v,old} end end
 local split=configuration==1 or configuration==5 or configuration==6 or configuration==7
 local sum=0
 local oldflags=flags
 local assigned=get(643)
 for i=0,vehicles-1 do
  local count=get(634+i);local mask=get(639+i)
  assert(mask>=0 and (mask&(~0xfffff))==0 and (mask&(~assigned))==0,'Warehouse drop mask not mapped')
  assert(count>=0 and count<=per,'Warehouse vehicle delivery count outside range')
  if split then sum=sum+count;add(634+i,per) end
  add(639+i,mask&(~0xfffff))
  flags=flags|(1<<(19+i))|(1<<(23+i))
 end
 if split then assert(sum==progress,'Warehouse split counters disagree with total') end
 local completed=get(1172);assert(completed>=0 and completed<=vehicles,'Warehouse completed vehicle count invalid')
 add(633,target);add(1172,vehicles);add(577,flags)
  
 add(582,6)
 local function guard()
  assert(get(576)==stage and get(581)==phase and get(582)==result and get(583)==subtype and get(1159)==configuration and get(1171)==quantity and get(630)==warehouse and A.global_read(1951061)==quantity,'Warehouse sale changed during request')
 end
 identity();guard();for _,w in ipairs(plan) do assert(get(w[1])==w[3],'Warehouse state changed before request') end
 trace.event('WAREHOUSE FINISH TARGET',string.format('subtype=%d config=%d cargo=%d vehicles=%d drops=%d/%d flags=%d completed=%d',subtype,configuration,quantity,vehicles,progress,target,oldflags,completed))
 local applied=0
 for _,w in ipairs(plan) do
  local ok,e=pcall(function()
   identity();guard();assert(get(w[1])==w[3],'Warehouse local changed: '..w[1])
   assert(SCRIPT.SET_LOCAL_I(h,w[1],w[2])~=false,'Warehouse write rejected: '..w[1]);applied=applied+1
   assert(get(w[1])==w[2],'Warehouse readback mismatch: '..w[1])
  end)
  if not ok then trace.event('WAREHOUSE FINISH STOP','writes='..applied..' | '..tostring(e));error('Warehouse request stopped after '..applied..' writes: '..tostring(e)) end
 end
 trace.event('WAREHOUSE FINISH REQUEST',string.format('subtype=%d config=%d drops=%d/%d vehicles=%d cargo=%d result=6',subtype,configuration,target,target,vehicles,quantity))
 return string.format('Warehouse subtype %d: %d/%d requested; check mission result',subtype,target,target)
end
 
local vehicle_export=require('auroraui_enhanced.businesses.vehicle_export')
function M.finish_vehicle_export()
 return vehicle_export.deliver(function()
  local active,unknown=sale_monitor.scan()
  assert(#unknown==0 and #active==1 and active[1].name=='gb_vehicle_export' and active[1].count==1,'Exactly one active Vehicle Cargo controller required')
  local hosted,reason,resolved=classic_host_status('gb_vehicle_export')
  assert(resolved and hosted==true,reason or 'Vehicle Cargo instance metadata unavailable')
 end)
end
local experiment={vehicle_export="gb_vehicle_export",special_cargo="gb_contraband_sell",biker="gb_biker_contraband_sell",bunker="gb_gunrunning",hangar_air="gb_smuggler",hangar_land="fm_content_smuggler_sell",nightclub="business_battles_sell",acid_sell="fm_content_acid_lab_sell"}
function M.experimental_status(id)
 if id=="vehicle_export" then return "Delivery assist: drive an export car; moves to its actual buyer. Normal payout required." end
 if id=="special_cargo" then return "Experimental: warehouse subtypes 0-13; host, cargo and delivery configuration checked." end
 if id=="hangar_land" then return "Experimental: all 15 land configurations; host and delivery state checked." end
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
 if id=="acid_sell" or id=="hangar_land" or id=="special_cargo" or id=="vehicle_export" then return M.finish(false,n) end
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
 
 
local auto_routes={gb_vehicle_export="vehicle_export",gb_contraband_sell='special_cargo',gb_smuggler='hangar_air',fm_content_smuggler_sell='hangar_land',gb_biker_contraband_sell='biker',gb_gunrunning='bunker',business_battles_sell='nightclub',fm_content_acid_lab_sell='acid_sell'}
function M.finish_auto()
 A.ready()
 local active,unknown=sale_monitor.scan()
 assert(#unknown==0,'Sale thread query unavailable: '..table.concat(unknown,', '))
 if #active==0 then
  local C=require('auroraui_enhanced.businesses.sale_coverage.init')
  local other={}
  for _,d in ipairs(C.list()) do
   if d.kind=='Sale' or d.kind=='Delivery' or d.kind=='Sale / source' then
    local r=C.inspect(d.id,false);if r.count and r.count>0 then other[#other+1]=d.script end
   end
  end
  if #other>0 then trace.event('SALE AUTO UNMAPPED',table.concat(other,', '));error('Completion not mapped: '..table.concat(other,', ')) end
 end
 assert(#active==1 and active[1].count==1,'Exactly one active sale required')
 local n=active[1].name
 local id=assert(auto_routes[n],'Completion not mapped: '..n)
 trace.event('SALE AUTO ROUTE',n..' | '..id)
 if id=='hangar_air' or id=='hangar_land' then return M.finish_hangar() end
 if id=='biker' or id=='acid_sell' or id=='special_cargo' or id=='vehicle_export' then return M.finish(false,n) end
  
  
 local h=joaat(n)
 if id=='bunker' and A.local_read(h,1276)==16 then return M.finish(false,n) end
 if id=='nightclub' and A.local_read(h,2428)==1 then return M.finish(false,n) end
 return M.experimental(id)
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
 
 
local function seabreeze_eligible(pid)
 local base=1893070+1+pid*615+10
 if F.stat('HANGAR_CONTRABAND_TOTAL')<=0 then return false,'No Hangar cargo available' end
 local count=g_tunables.get_int(joaat('SMUG_SELL_HISTORY_LIST'))
 if not math.tointeger(count) or count<0 or count>9 then return false,'Hangar history unavailable' end
 for i=0,count-1 do if A.global_read(base+407+1+i)==16 then return false,'Seabreeze excluded by recent mission history' end end
 return true,'Seabreeze preferred (solo eligible); start an air sale'
end
local function apply(n,j)
 local d=category(n);local get,set,target=access(d)
 if n=='Hangar' then
  local eligible,why=seabreeze_eligible(j.pid);trace.event('HANGAR EASY SELL ELIGIBILITY',why)
  assert(eligible,why);j.last=why
 end
 for _,key in ipairs(d[3]) do
  local h=joaat(key);local wanted=n=='Hangar' and key=='SMUG_SELL_AIR_DELIVERY_WEIGHTING' and 1.0 or target
  if get(h)~=wanted then assert(set(h,wanted)~=false,'Filter rejected: '..key);assert(get(h)==wanted,'Filter readback mismatch: '..key) end
 end
end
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
 
local hangar_trace={next=0,last={},raw={}}
local coverage=require('auroraui_enhanced.businesses.sale_coverage.init')
local function tick_hangar_trace(now)
 if type(now)~='number' or now~=now or math.abs(now)==math.huge then return end
 if hangar_trace.clock and now<hangar_trace.clock then hangar_trace.next=0;hangar_trace.last={};hangar_trace.raw={} end
 hangar_trace.clock=now
 if now<hangar_trace.next then return end;hangar_trace.next=now+1000
 local session=sale_monitor.session()
 if not session then hangar_trace.last={} end
 for _,id in ipairs({'hangar_air','hangar_land'}) do
  local name=id=='hangar_air' and 'gb_smuggler' or 'fm_content_smuggler_sell'
  local q,count,method=pcall(A.threads,name)
  local raw=string.format('%s count=%s transport=%s stable_session=%s',name,tostring(q and count or 'error'),tostring(q and method or count),tostring(session))
  if id=='hangar_air' and q and count==0 and session then
    
   local fields={};for _,index in ipairs({2000,2759,2768,2769,3033,3076}) do
    local got,v=pcall(function() return A.local_read(A.hash(name),index) end)
    fields[#fields+1]=index..'='..(got and tostring(v) or 'unavailable')
   end
   raw=raw..' | unverified local probe: '..table.concat(fields,', ')
  end
  if hangar_trace.raw[id]~=raw then trace.event('HANGAR SCRIPT DETECTION',raw);hangar_trace.raw[id]=raw end
  local ok,r=pcall(coverage.sample_state,id)
  if ok then
   local previous=hangar_trace.last[id]
   if r.count==1 then
    local fields={};for _,f in ipairs(r.fields or {}) do fields[#fields+1]=f[1]..'='..tostring(f[2]) end
    local detail=r.descriptor.script..' | '..table.concat(fields,' | ')
    if r.variant_name then detail=detail..' | variant='..r.variant_name end
    if r.raw_subtype then detail=detail..' | raw_subtype='..r.raw_subtype end
    if #fields==0 then detail=detail..' | fields not stable: '..tostring(r.field_error or r.variant_state) end
    if id=='hangar_air' then detail=detail..' | sale_subtype_verified='..tostring(r.raw_subtype~=nil and r.raw_subtype>=15 and r.raw_subtype<=25) end
    if not previous then
     trace.event('HANGAR MISSION ACTIVE',detail)
     if id=='hangar_air' then
      local weights={};for _,key in ipairs(category('Hangar')[3]) do
       local got,value=pcall(function() return g_tunables.get_float(joaat(key)) end)
       weights[#weights+1]=key..'='..(got and tostring(value) or 'unavailable')
      end
      trace.event('HANGAR SALE WEIGHTS','easy_sell='..tostring(M.enabled('Hangar'))..' | '..table.concat(weights,' | '))
     end
    elseif previous~=detail then trace.event('HANGAR MISSION STATE',detail) end
    hangar_trace.last[id]=detail
   elseif r.count==0 and previous then trace.event('HANGAR MISSION ENDED',r.descriptor.script);hangar_trace.last[id]=nil end
  else trace.detail('HANGAR MISSION SAMPLE ERROR',name..' | '..tostring(r)) end
 end
end
local sale_trace={next=0,last={}}
local function tick_all_sale_trace(now)
 if type(now)~='number' then return end
 if sale_trace.clock and now<sale_trace.clock then sale_trace.next=0;sale_trace.last={} end
 sale_trace.clock=now
 if now<sale_trace.next then return end;sale_trace.next=now+2000
 if not sale_monitor.session() then sale_trace.last={};return end
 for _,d in ipairs(coverage.list()) do
  if d.id~='hangar_air' and d.id~='hangar_land' and (d.kind=='Sale' or d.kind=='Delivery' or d.kind=='Sale / source') then
   local ok,r=pcall(coverage.sample_state,d.id)
   if ok and r.count==1 then
    local fields={};for _,f in ipairs(r.fields or {}) do fields[#fields+1]=f[1]..'='..tostring(f[2]) end
    local msg=d.script..' | '..(r.variant_name or tostring(r.raw_subtype or r.variant_state))..' | '..table.concat(fields,' | ')
    if r.field_error then msg=msg..' | '..r.field_error end
    if sale_trace.last[d.id]~=msg then trace.event('SALE CONTROLLER STATE',msg);sale_trace.last[d.id]=msg end
   elseif ok and r.count==0 and sale_trace.last[d.id] then trace.event('SALE CONTROLLER ENDED',d.script);sale_trace.last[d.id]=nil end
  end
 end
end
function M.tick(now)
 local ok_all,err_all=pcall(tick_all_sale_trace,now);if not ok_all then trace.detail('SALE TRACE ERROR',err_all) end
 local trace_ok,trace_err=pcall(tick_hangar_trace,now);if not trace_ok then trace.detail('HANGAR TRACE ERROR',trace_err) end
 for n,j in pairs(jobs) do if j.enabled and (type(now)~='number' or now~=now or math.abs(now)==math.huge or now<j.armed) then restore(n) elseif j.enabled and now>=j.next then
 j.next=now+1000;local ok,e=pcall(function()
 A.ready();assert(PLAYER.PLAYER_ID()==j.pid and A.getstat('MPPLY_LAST_MP_CHAR')==j.char,'Player or character changed');local active,unknown=sale_monitor.scan();assert(#unknown==0,'Sale query unavailable');assert(#active<=1,'Multiple sale scripts')
 if #active==1 then if n=='Hangar' and active[1].name=='fm_content_smuggler_sell' then restore(n);j.last='Land sale active; air weights restored';return end;assert(active[1].name==mapping[n] and active[1].count==1,'Different sale detected');j.seen=true;j.last='Sale running';j.missing=0
 if n=='Hangar' then local subtype=SCRIPT.GET_LOCAL_I(joaat('gb_smuggler'),2000);j.last=subtype==16 and 'Seabreeze active' or ('Other Hangar subtype: '..tostring(subtype));if not j.logged then trace.event('HANGAR EASY SELL RESULT',j.last);j.logged=true end end
 elseif j.seen then j.missing=(j.missing or 0)+1;if j.missing>=2 then restore(n) end
 elseif now-j.armed>=300000 or now<j.armed then restore(n)
 elseif now>=(j.apply_at or 0) then apply(n,j);j.apply_at=now+5000 end
 end);if not ok then restore(n);j.last=j.last..'; '..tostring(e) end
 end end
end
function M.summary() local a,u=sale_monitor.scan();if #u>0 then return 'Mission query unavailable' end;if #a==0 then return 'No active sale' end;return a[1].name..' ('..#a..' active)' end
return M
