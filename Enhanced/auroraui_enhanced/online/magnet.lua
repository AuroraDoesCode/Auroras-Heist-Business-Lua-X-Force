 
 
local Registry=require('auroraui_enhanced.native_registry')
local Trace=require('auroraui_enhanced.mission_trace')
local M={}
 
 
local function wrappers(name)
 local out={}; local scope=NETWORK
 if scope then
  for _,key in ipairs({name,name:gsub('^NETWORK_',''),name:lower(),(name:gsub('^NETWORK_','')):lower()}) do
   local f=scope[key]; if type(f)=='function' then out[#out+1]={f=f,label='wrapper.'..key} end
  end
 end
 return out
end
local function native(name,...)
 local failures={}
 for _,w in ipairs(wrappers(name)) do
  local ok,v=pcall(w.f,...)
  if ok and v~=false then return true,w.label end
  failures[#failures+1]=w.label..':'..tostring(v)
 end
 local ok,v=pcall(Registry.call,'NETWORK.'..name,...)
 if ok and v~=false then return true,'registry' end
 failures[#failures+1]='registry:'..tostring(v)
 return false,table.concat(failures,' | ')
end
local function read(name,valid,...)
 for _,w in ipairs(wrappers(name)) do
  local ok,v=pcall(w.f,...)
  if ok then local result=valid(v); if result~=nil then return result,w.label end end
 end
 local ok,v=pcall(Registry.call,'NETWORK.'..name,...)
 if ok then local result=valid(v); if result~=nil then return result,'registry' end end
 return nil,'unavailable'
end
local function boolean(name)
 return read(name,function(v)
  if v==true or v==1 then return true end
  if v==false or v==0 then return false end
 end)
end
local function number(name,...)
 return read(name,function(v)
  if type(v)=='number' then local i=math.tointeger(v); if i and i>=0 then return i end end
 end,...)
end
local function eligibility()
 local checks={
  {'NETWORK_IS_SESSION_STARTED',true,'No active online session'},
  {'NETWORK_IS_SESSION_ACTIVE',true,'Session not active'},
  {'NETWORK_IS_IN_TRANSITION',false,'Session transition'},
  {'NETWORK_IS_ACTIVITY_SESSION',false,'Activity session'},
  {'NETWORK_IS_SESSION_BUSY',false,'Session busy'},
  {'NETWORK_IS_HOST',true,'Waiting for session host'},
  {'NETWORK_SESSION_IS_PRIVATE',false,'Private session'},
  {'NETWORK_SESSION_IS_CLOSED_FRIENDS',false,'Friends-only session'},
  {'NETWORK_SESSION_IS_CLOSED_CREW',false,'Crew-only session'},
  {'NETWORK_SESSION_IS_SOLO',false,'Solo session'},
 }
 for _,c in ipairs(checks) do
  local v=boolean(c[1]); if v==nil then return nil,'Check unavailable: '..c[1] end
  if v~=c[2] then return false,c[3] end
 end
 local crew=number('NETWORK_SESSION_GET_UNIQUE_CREW_LIMIT')
 local slots=number('NETWORK_SESSION_GET_PRIVATE_SLOTS')
 if crew==nil or slots==nil or crew<0 or slots<0 then return nil,'Session restrictions unknown' end
 if crew>0 or slots>0 then return false,'Restricted or reserved slots' end
 local players=number('NETWORK_GET_NUM_CONNECTED_PLAYERS')
 if players==nil or players<1 then return nil,'Player count unavailable' end
 if players>32 then return nil,'Player count outside session range' end
 return true
end
function M.new(note)
 local self={enabled=false,status='Off',attempted=false,last=nil,requests=0,last_request=nil,diagnostics={},last_diagnostics=nil}
 local function status(s)
  if self.status~=s then self.status=s; Trace.event('LOBBY MAGNET STATE',s) end
 end
 function self.set(v)
  v=v==true
  if self.enabled==v then return end
  self.enabled=v; self.attempted=false; self.last=nil; self.requests=0; self.last_request=nil; self.diagnostics={};self.last_diagnostics=nil
  status(v and 'Waiting for eligible public lobby' or 'Off')
  Trace.event('LOBBY MAGNET TOGGLE',v and 'on' or 'off')
  if note then note('Lobby Magnet: '..(v and 'On' or 'Off')) end
 end
 function self.tick(now)
  if not self.enabled or type(now)~='number' then return end
  if self.last and now>=self.last and now-self.last<2000 then return end
  self.last=now
  local d={host=boolean('NETWORK_IS_HOST'),visible=boolean('NETWORK_SESSION_IS_VISIBLE'),players=number('NETWORK_GET_NUM_CONNECTED_PLAYERS'),group0=number('NETWORK_SESSION_GET_MATCHMAKING_GROUP_FREE',0),group4=number('NETWORK_SESSION_GET_MATCHMAKING_GROUP_FREE',4)}
  local _,host_transport=boolean('NETWORK_IS_HOST'); local _,visibility_transport=boolean('NETWORK_SESSION_IS_VISIBLE'); local _,players_transport=number('NETWORK_GET_NUM_CONNECTED_PLAYERS')
  d.host_transport=host_transport; d.visibility_transport=visibility_transport; d.players_transport=players_transport; d.requests=self.requests
  local ok,reason=eligibility()
  d.eligible=ok;d.reason=reason
  self.diagnostics=d
  local detail=string.format('host=%s visible=%s players=%s public_free=%s group4_free=%s eligible=%s reason=%s transports=%s/%s/%s requests=%s',tostring(d.host),tostring(d.visible),tostring(d.players),tostring(d.group0),tostring(d.group4),tostring(ok),tostring(reason),tostring(host_transport),tostring(visibility_transport),tostring(players_transport),tostring(self.requests))
  if detail~=self.last_diagnostics then Trace.event('LOBBY MAGNET MATCHMAKING',detail);self.last_diagnostics=detail end
  if ok~=true then status(reason); return end
  local visible=boolean('NETWORK_SESSION_IS_VISIBLE')
  if visible==nil then status('Visibility check unavailable'); return end
  if visible then
   self.attempted=true; self.requests=0; self.last_request=nil
   if d.group0==nil then status('Visible; matchmaking slots unknown')
   elseif d.group0==0 then status('Visible; no public matchmaking slots reported')
   else status('Visible; public matchmaking slots reported') end
   return
  end
   
   
   
  if d.group0==nil then status('Public matchmaking slots unavailable'); return end
  if d.group0==0 then status('Hidden; no public matchmaking slots reported'); return end
  if self.requests>=3 then status('Visibility unconfirmed; toggle again to retry'); return end
  if self.last_request and now>=self.last_request and now-self.last_request<15000 then status('Waiting for visibility confirmation'); return end
  local still,why=eligibility(); if still~=true then status(why); return end
  self.attempted=true; self.requests=self.requests+1; self.last_request=now
  local called,result=native('NETWORK_SESSION_MARK_VISIBLE',true)
  Trace.event('LOBBY MAGNET REQUEST',('attempt=%d transport=%s result=%s'):format(self.requests,tostring(result),tostring(called)))
  if not called then status('Visibility request failed'); return end
  local after=boolean('NETWORK_SESSION_IS_VISIBLE')
  if after==true then
   if d.group0==nil then status('Visible; matchmaking slots unknown')
   elseif d.group0==0 then status('Visible; no public matchmaking slots reported')
   else status('Visible; public matchmaking slots reported') end
  else status('Visibility not yet confirmed') end
 end
 function self.shutdown() self.set(false) end
 return self
end
return M
