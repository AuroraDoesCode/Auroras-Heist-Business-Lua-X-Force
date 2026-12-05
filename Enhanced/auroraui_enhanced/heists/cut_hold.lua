local M={}
local classic='fm_mission_controller'
local modern='fm_mission_controller_2020'
local launcher='fmmc_launcher'
local root_index=4718592+139431
local own_cut=2686124+6802
local apartment_cut=2686124+6563
local configs={
 fleeca={apartment=true,root=9188},prison={apartment=true,root=9200},humane={apartment=true,root=9193},series_a={apartment=true,root=9206},pacific={apartment=true,root=9212},
 doomsday_i={act={3}},doomsday_ii={act={8}},doomsday_iii={act={14,15}},casino={casino=true},cayo={cayo=true}
}
local function int(v) return type(v)=='number' and math.tointeger(v) or nil end
local function native(A,g,n)
 local ok,v=pcall(function() local f=A.binding(g,n,nil,true); if f then return f() end end)
 if ok and int(v) then return int(v) end
 ok,v=pcall(function() return require('auroraui_enhanced.native_registry').call(g..'.'..n) end)
 if ok then return int(v) end
end
function M.install(h,A,ready,log)
 local cfg=assert(configs[h.id]); local state=nil; local next_tick=0
 local board=cfg.apartment and launcher or cfg.act and 'gb_gang_ops_planning' or cfg.casino and 'gb_casino_heist_planning' or 'heist_island_planning'
 local base=cfg.apartment and 1938374+3008 or cfg.act and 1969071+812+50 or cfg.casino and 1973762+1497+736+92 or 1980570+831+56
 local owner=cfg.act and 1969071+812+41 or cfg.casino and 1973762+4356 or cfg.cayo and 1980570+1092
 local index=cfg.apartment and apartment_cut or own_cut
 local controller=cfg.cayo and modern or classic
 local phase_index=cfg.cayo and 56504 or 20412
 local gameplay=cfg.cayo and 6 or 9
 local function report(tag,msg) log('HEIST CUT '..tag,h.id..' | '..msg) end
 local function root(v) return v and (v&0xffffffff) end
 local function matches(id)
  if not id or id==0 or id==0xffffffff then return false end
  if cfg.root then return root(A.global_read(262145+cfg.root))==id end
  if cfg.act then for _,i in ipairs(cfg.act) do if root(A.global_read(262145+4708+1+i))==id then return true end end;return false end
  if cfg.casino then for i=0,20 do if root(A.global_read(262145+6060+i))==id then return true end end;return false end
  return A.global_read(2685155+25)==1
 end
 local function live_controller()
  local found
  for _,n in ipairs({classic,modern,'fm_mission_controller_v3'}) do local t=A.threads(n); assert(t==0 or t==1,'Controller count unavailable or ambiguous');if t==1 then assert(not found,'Multiple controllers active');found=n end end
  return found
 end
 local function launcher_root()
  if A.threads(launcher)~=1 then return nil end
  local hash=A.hash(launcher);local v=int(A.local_read(hash,20196+34))
  if not v or v<0 or v>=1518 or A.local_read(hash,20196+33)~=63 then return nil end
  local id=root(A.global_read(794989+144215+1+v*14+1))
  if matches(id) then return id end
 end
 local function pid_count()
  local pid=native(A,'PLAYER','PLAYER_ID');local count=native(A,'NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS')
  assert(pid and pid>=0 and pid<32,'Player index unavailable');assert(count and count>=1 and count<=32,'Player count unavailable');return pid,count
 end
 local function board_context()
  ready(nil);assert(not live_controller(),'Finish active gameplay before applying cuts')
  local pid,count=pid_count();local id=launcher_root();local present=A.threads(board)==1
  if cfg.apartment then assert(id,'Open the matching apartment finale lobby');assert(A.host(launcher)==true or count==1,'Launcher host not verified');return pid,count,true,id end
  if present and A.global_read(owner)==pid then
   if id then assert(matches(id),'Wrong finale selected') end
   if (cfg.act or cfg.casino) and A.threads(launcher)==1 then assert(id,'Open the matching finale') end
   return pid,count,true,id
  end
  if cfg.cayo and not present then ready(false);return pid,count,false,nil end
  assert(not cfg.cayo and id and count==1,'Open the matching heist board as leader')
  return pid,count,false,id
 end
 local function stop(reason)
  if state then report('STOP',reason);state=nil end
 end
 local function values(force_solo)
  local v={};local total=0;local active=0
  for i=1,4 do
   local n=0
   if i<=h.player_slots and (i==1 or not force_solo) then n=int(h.cuts[i]) end
   assert(n and n>=0 and n<=500 and n%5==0 and (n==0 or n>=h.cut_min),'Invalid cut: player '..i)
   v[i]=n;total=total+n;if n>0 then active=active+1 end
  end
  assert(v[1]>=h.cut_min,'Player 1 cut required')
  local solo=active==1
  assert(solo or total==100,'Multiplayer board cuts must total 100%')
  return v,solo
 end
 function h.apply_cuts()
  local pid,count,present,id=board_context();local v,solo=values(count==1)
  if solo and count==1 then for i=2,h.player_slots do h.cuts[i]=0 end end
  if solo and count>1 and id then error('Solo cut requires a solo finale lobby') end
  if cfg.cayo and not present then assert(solo,'Open the matching heist board for multiplayer cuts') end
  stop('replaced by new request')
  if present then
   local board_values=solo and {100,0,0,0} or v
   assert(A.global_read(base)==5,'Cut array not verified')
   for i=1,4 do A.global_write(base+i,board_values[i]) end
   A.global_write(base+5,0)
   for i=1,4 do assert(A.global_read(base+i)==board_values[i],'Board cut readback mismatch: '..i) end
   report('BOARD',table.concat(board_values,' / '))
  end
  if solo then
   state={value=v[1],pid=pid,root=id,armed=A.now(),last_seen=nil,last_phase=nil}
   next_tick=0;report('ARM','requested='..v[1]..'% board='..(present and '100%' or 'unchanged')..' root='..tostring(id))
   return ('Solo cut %d%% armed for finale; %s'):format(v[1],present and 'board stays at 100%' or 'lobby board unchanged')
  end
  assert(present,'Multiplayer board unavailable');return 'Board cuts applied: '..table.concat(v,' / ')
 end
 function h.read_cuts()
  local _,_,present=board_context();assert(present,'Planning cut array unavailable')
  assert(A.global_read(base)==5,'Cut array not verified')
  if state then return 'Requested solo cut: '..state.value..'%; board: '..A.global_read(base+1)..'%' end
  for i=1,h.player_slots do local n=A.global_read(base+i);if n>=0 and n<=500 and n%5==0 then h.cuts[i]=n end end
  h.preset=3;return 'Board cuts read'
 end
 function h.reset_cuts()
  local _,count=board_context();for i=1,h.player_slots do h.cuts[i]=count==1 and (i==1 and 100 or 0) or 100//h.player_slots end
  h.preset=count==1 and 2 or 1;return h.apply_cuts()
 end
 h.cut_hold_status=function() return state and ('Solo cut armed: '..state.value..'%') or 'Cut hold off' end
 h.stop_cut_hold=function() stop('manual stop');return 'Cut hold stopped; game controls subsequent cut values' end
 local function tick(now)
  if not state then return end
  now=now or A.now();if now<next_tick then return end;next_tick=now+100
  if now-state.armed>1200000 and not state.last_seen then stop('launch timeout');return end
  if not A.online() then if not A.transition() then stop('session ended') end;return end
  if A.transition() then if state.last_seen and now-state.last_seen>30000 then stop('transition timeout') end;return end
  local active=live_controller()
  if not active then
   if state.last_seen and now-state.last_seen>(cfg.casino and 30000 or 2500) then stop('finale ended') end
   if not state.last_seen and not cfg.cayo then local id=launcher_root();if id then if state.root and state.root~=id then stop('launcher root changed') else state.root=id end end end
   return
  end
  if active~=controller then stop('wrong controller');return end
  local id=root(A.global_read(root_index));if not id or id==0 or id==0xffffffff then return end
  if cfg.cayo and A.global_read(2685155+25)~=1 then if state.last_seen then stop('Cayo finale ended') end;return end
  if not matches(id) then stop('wrong finale root');return end
  if state.root and id~=state.root then
   if not (cfg.casino and state.last_seen and h.solo_busy and h.solo_busy() and (A.global_read(2685155+46+4)&1)==1) then stop('finale root changed');return end
   report('HANDOFF',state.root..' -> '..id);state.root=id
  end
  state.root=id;state.last_seen=now
  local pid,count=pid_count();if pid~=state.pid or count~=1 then stop('not the original solo player');return end
  if A.host(controller)~=true then return end
  local hash=A.hash(controller);local phase=A.local_read(hash,phase_index)
  if phase~=gameplay then state.last_phase=phase;return end
  if not cfg.cayo and A.local_read(hash,20412+1777)~=1 then return end
  local previous=A.global_read(index)
  if previous~=state.value then
   A.global_write(index,state.value);assert(A.global_read(index)==state.value,'Finale cut readback mismatch')
   report('VERIFIED','root='..id..' phase='..phase..' global='..index..' '..previous..' -> '..state.value)
  elseif state.last_phase~=gameplay then report('VERIFIED','root='..id..' phase='..phase..' cut='..state.value..'% already set') end
  state.last_phase=phase
 end
 local old_tick=h.tick;h.tick=function(now) if old_tick then old_tick(now) end;local ok,err=pcall(tick,now);if not ok then stop('error: '..tostring(err)) end end
 local old_stop=h.shutdown;h.shutdown=function(...) stop('cleanup');if old_stop then return old_stop(...) end end
end
return M
