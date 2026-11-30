local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local M={}
function M.popularity()
 local char=F.ready(); assert(F.stat('NIGHTCLUB_OWNED')>0,'Nightclub not owned')
 assert(F.ready()==char,'Character changed')
 A.setstat('MPX_CLUB_POPULARITY',1000); return 'Nightclub popularity set to 100%'
end
local Reports=require('auroraui_enhanced.business_reports')
local pending,identity,enabled,cursor,next_tick,last_clock=nil,nil,false,0,0,nil
local status='Off'
local function snapshot()
 local char=F.ready();local d=Reports.nightclub_snapshot();assert(d.slot==char and d.owned and d.setup,'Complete Nightclub setup first');return d
end
local function same(a,b) return a.slot==b.slot and a.player==b.player and a.property==b.property end
local function eligible(h) return h and h.tech_known and not h.conflict and h.tech~=nil and h.active==true and h.stock~=nil and h.live==h.stock and h.cap and h.cap>0 and h.stock<h.cap and h.timer and h.timer>=1000 end
local function idle()
 local function busy(fn) if type(fn)~='function' then return false end;local ok,v=pcall(fn);return ok and (v==true or v==1) end
 if busy(CAMERA and CAMERA.IS_SCREEN_FADED_OUT) or busy(CAMERA and CAMERA.IS_SCREEN_FADING_OUT) or busy(AUDIO and AUDIO.IS_MOBILE_PHONE_CALL_ONGOING) then return false end
 return A.threads('freemode')==1 and A.threads('business_battles_sell')==0 and A.threads('appInternet')==0 and A.global_read(2709208)==0 and A.global_read(2708938)==-1 and A.global_read(2709006)==-1 and A.global_read(2708933)==0 and A.global_read(2708939)~=2
end
local function verify(d,now)
 if not pending then return true end;assert(same(d,pending),'Nightclub identity changed');local h=d.hubs[pending.index]
 if h.stock and h.live==h.stock and h.stock>pending.before then status=h.name..' production confirmed';pending=nil;return true end
 assert(now-pending.started<30000,h.name..' production not confirmed');return false
end
local function step(d,index,now)
 if not verify(d,now) then return 'Awaiting stock confirmation' end
 assert(idle(),'Wait for Freemode transactions and sales to finish')
 if not index then for n=1,7 do local i=(cursor+n-1)%7+1;if eligible(d.hubs[i]) then index=i;break end end end
 if not index then return 'No eligible warehouse category' end
 local h=d.hubs[index];assert(eligible(h),'Needs active technician, matching stock and free storage')
 local fresh=snapshot();local r=fresh.hubs[index];assert(same(d,fresh) and eligible(r) and r.stock==h.stock and r.cap==h.cap and r.tech==h.tech and r.timer==h.timer,'Warehouse state changed; retry')
 assert(idle(),'Transaction state changed');A.global_write(2709197+index,100);pending={index=index,before=h.stock,slot=d.slot,player=d.player,property=d.property,started=now};cursor=index;return h.name..' requested; awaiting confirmation'
end
function M.produce(index) local d=snapshot();if enabled then assert(same(d,identity),'Nightclub identity changed') end;status=step(d,index,A.now());return status end
function M.enabled() return enabled end
function M.status() return status end
function M.set(v) if not v then enabled=false;identity=nil;status=pending and 'Verifying last request' or 'Off';return end;identity=snapshot();enabled=true;next_tick=0;status='Waiting for check' end
function M.stop_all(reason) enabled=false;identity=nil;pending=nil;status=reason or 'Stopped' end
function M.tick(now)
 if not enabled and not pending then return end
 if type(now)~='number' or (last_clock and now<last_clock) then M.stop_all('Clock unavailable or reset');last_clock=nil;return end;last_clock=now
 if now<next_tick then return end;next_tick=now+(pending and 1000 or 5000)
 local ok,v=pcall(function() local d=snapshot();if enabled then assert(same(d,identity),'Nightclub identity changed') end;if not verify(d,now) then return 'Awaiting stock confirmation' end;if enabled then if not idle() then return 'Waiting for idle transactions' end;return step(d,nil,now) end;return status end)
 if ok then status=v else M.stop_all('Stopped: '..tostring(v):gsub('^.-:%d+: ','')) end
end
return M
