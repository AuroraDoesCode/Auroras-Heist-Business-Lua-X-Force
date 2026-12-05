 
 
 
local A=require('auroraui_enhanced.heists.runtime_api')
local function native() return require('auroraui_enhanced.native_registry') end
local trace=require('auroraui_enhanced.mission_trace')
local M={}
local buyers={
 [0]={880.8726, -2919.058, 4.9006},
 [1]={928.5625, -2920.3914, 4.9021},
 [2]={972.3794, -2920.4219, 4.9021},
 [3]={1091.0553, -2920.2886, 4.9021},
 [4]={1148.9227, -2920.1045, 4.9021},
 [5]={1180.0854, -2970.068, 4.9021},
 [6]={-1082.496, -500.419, 35.432},
 [7]={165.3373, 2284.9287, 92.178},
 [8]={-2221.172, 3484.129, 29.1695},
 [9]={2906.9385, 4345.6797, 49.3003},
 [10]={1579.1799, 6438.3135, 23.7935},
 [11]={477.29, -1889.14, 25.0946},
 [12]={2534.13, 2584.07, 36.9449},
 [13]={452.3711, 3573.6724, 32.2386},
 [14]={-222.6743, 6249.4775, 30.4912},
 [15]={-65.6218, 81.307, 70.5533},
 [16]={-28.1873, -1083.637, 25.5732},
 [17]={2510.956, 4109.7046, 37.5692},
 [18]={-763.496, -243.3722, 36.2426},
 [19]={-2597.4106, 1930.1073, 166.3086},
 [20]={-1920.1527, 2048.6018, 139.7356},
 [21]={-68.3441, 894.488, 234.5414},
 [22]={1407.5625, 1118.5055, 113.8377},
 [23]={-1788.9834, 455.5039, 127.3081},
 [24]={217.052, 757.9442, 203.6637},
 [25]={-1615.4044, 17.2934, 61.1779},
 [26]={-3102.533, 716.4913, 19.297},
}
local script_name='gb_vehicle_export'
local function integer(v,msg) return assert(math.tointeger(v),msg) end
local function get(h,i) return integer(A.local_read(h,i),'Invalid Vehicle Cargo local '..i) end
local function call(key,...) return native().call(key,...) end
local function context(verify)
 A.ready(false);verify()
 local pid=integer(PLAYER.PLAYER_ID(),'Player unavailable');assert(pid>=0 and pid<32,'Invalid player')
 local char=A.getstat('MPPLY_LAST_MP_CHAR');assert(char==0 or char==1,'Invalid character')
 local base=1893070+1+pid*615+10;local mission,instance=A.global_read(base+37),A.global_read(base+53)
 assert((mission==73 or mission==74) and math.tointeger(instance) and instance>=-1 and instance<=31,'Vehicle Cargo instance unavailable')
 assert(A.global_read(base)==pid,'Start your own Vehicle Cargo sale as CEO')
 local h=A.hash(script_name)
 local stage,phase,result,subtype,mode,count=get(h,1341),get(h,1348),get(h,1349),get(h,898),get(h,895),get(h,1539)
 assert(subtype==8 and mode==1,'Vehicle Cargo sourcing is not an export sale')
 assert(stage==1 and (phase==4 or phase==11 or phase==12) and result==0,'Vehicle Cargo sale is not in a delivery phase')
 assert(count>=1 and count<=4,'Invalid Vehicle Cargo vehicle count')
 assert(get(h,918)==4 and get(h,937)==4 and get(h,1533)==4,'Vehicle Cargo array layout mismatch')
 local ped=integer(call('PLAYER.PLAYER_PED_ID'),'Player ped unavailable')
 assert(ped>0 and call('ENTITY.DOES_ENTITY_EXIST',ped)==true,'Player ped unavailable')
 local car=integer(call('PED.GET_VEHICLE_PED_IS_IN',ped,false),'Vehicle unavailable')
 assert(car>0 and call('ENTITY.DOES_ENTITY_EXIST',car)==true and call('VEHICLE.GET_PED_IN_VEHICLE_SEAT',car,-1,false)==ped,'Drive the export vehicle first')
 assert(call('VEHICLE.IS_VEHICLE_DRIVEABLE',car,false)==true,'Export vehicle not driveable')
 assert(call('VEHICLE.GET_VEHICLE_NUMBER_OF_PASSENGERS',car,false,true)==0,'Passengers must exit before delivery assist')
 assert(call('NETWORK.NETWORK_HAS_CONTROL_OF_ENTITY',car)==true,'No network control of export vehicle')
 local net=integer(call('NETWORK.NETWORK_GET_NETWORK_ID_FROM_ENTITY',car),'Vehicle network ID unavailable');assert(net>0,'Vehicle not networked')
 local index,delivered=nil,0
 for i=0,count-1 do
  assert(get(h,938+2*i)==1,'Vehicle flag layout mismatch')
  local flags=get(h,939+2*i)
  if (flags&(1<<18))~=0 then delivered=delivered+1 end
  if get(h,919+i)==net then assert(index==nil,'Duplicate export vehicle ID');index=i end
 end
 assert(index~=nil,'Current vehicle is not assigned to this sale')
 local flags=get(h,939+2*index)
 local terminal=(1<<5)|(1<<6)|(1<<18)|(1<<19)|(1<<21)|(1<<26)
 assert((flags&terminal)==0,'Vehicle already delivered, lost or resolved')
 local dest=get(h,1534+index);local xyz=assert(buyers[dest],'Destination is not a mapped sale buyer')
 return {pid=pid,char=char,mission=mission,instance=instance,ped=ped,car=car,net=net,index=index,flags=flags,dest=dest,xyz=xyz,count=count,delivered=delivered,phase=phase}
end
function M.deliver(verify)
 local ok,res=pcall(function()
  local x=context(verify);local v=x.xyz
  trace.event('VEHICLE EXPORT TARGET',string.format('subtype=8 instance=%d vehicle=%d/%d delivered=%d buyer=%d phase=%d net=%d',x.instance,x.index+1,x.count,x.delivered,x.dest,x.phase,x.net))
  call('STREAMING.REQUEST_COLLISION_AT_COORD',v[1],v[2],v[3]+1)
  assert(g_util and type(g_util.yield)=='function','Yield API unavailable');g_util.yield(300)
  local y=context(verify)
  for _,k in ipairs({'pid','char','mission','instance','ped','car','net','index','dest','count','phase','flags'}) do assert(x[k]==y[k],'Export state changed: '..k) end
  assert(call('PED.SET_PED_COORDS_KEEP_VEHICLE',x.ped,v[1],v[2],v[3]+1)~=false,'Buyer teleport rejected')
  trace.event('VEHICLE EXPORT DELIVERY ASSIST',string.format('vehicle=%d/%d buyer=%d; waiting for normal delivery event and payout',x.index+1,x.count,x.dest))
  return string.format('Vehicle Cargo %d/%d: moved to buyer %d; drive into marker if needed and check payout',x.index+1,x.count,x.dest)
 end)
 if not ok then trace.event('VEHICLE EXPORT STOP',tostring(res));error(res) end
 return res
end
return M
