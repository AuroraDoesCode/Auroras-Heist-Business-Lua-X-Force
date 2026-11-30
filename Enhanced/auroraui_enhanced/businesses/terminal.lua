 
local A=require('auroraui_enhanced.heists.runtime_api')
local F=require('auroraui_enhanced.businesses.factory')
local M={};local name='appArcadeBusinessHub';local request,thread,deadline,grace,char=nil,nil,0,0,nil
local status='Idle'
local apps={'apparcadebusiness','apparcadebusinesshub','appavengeroperations','appbailoffice','appbikerbusiness','appbroadcast','appbunkerbusiness','appbusinesshub','appcamera','appchecklist','appcontacts','appcovertops','appemail','appextraction','appfixersecurity','apphackertruck','apphackerden','apphs_sleep','appimportexport','appinternet','appjipmp','appmedia','appmpbossagency','appmpemail','appmpjoblistnew','apporganiser','appprogresshub','apprepeatplay','appsecurohack','appsecuroserv','appsettings','appsidetask','appsmuggler','apptextmessage','apptrackify','appvinewoodmenu','appvlsi','appzit'}
local sales={'gb_smuggler','gb_gunrunning','gb_contraband_sell','gb_biker_contraband_sell','business_battles_sell','fm_content_smuggler_sell','fm_content_acid_lab_sell'}
local function idle() for _,n in ipairs(apps) do assert(A.threads(n)==0,'App active or state unavailable: '..n) end;for _,n in ipairs(sales) do assert(A.threads(n)==0,'Sale active or state unavailable: '..n) end end
function M.status() return status end
function M.open()
 assert(not request and not thread,'Terminal already requested or running');char=F.ready();idle();assert(SCRIPT and SCRIPT.REQUEST_SCRIPT and SCRIPT.HAS_SCRIPT_LOADED and SCRIPT.SET_SCRIPT_AS_NO_LONGER_NEEDED,'Script loading API unavailable');assert((BUILTIN and BUILTIN.START_NEW_SCRIPT) or SCRIPT.START_NEW_SCRIPT,'START_NEW_SCRIPT unavailable');request=true;deadline=A.now()+10000;status='Loading terminal';return status
end
function M.cancel(reason)
 if request then pcall(SCRIPT.SET_SCRIPT_AS_NO_LONGER_NEEDED,name) end
 if thread then local ok,c=pcall(F.ready);if ok and c==char then pcall(A.global_write,1951071,0) end end
 request=nil;thread=nil;status=reason or 'Terminal tracking stopped'
end
function M.tick(now)
 if not request and not thread then return end
 local ok,e=pcall(function()
  assert(type(now)=='number' and F.ready()==char,'Session or character changed')
  if request then assert(now<=deadline,'Terminal loading timed out');idle();SCRIPT.REQUEST_SCRIPT(name);if SCRIPT.HAS_SCRIPT_LOADED(name) then A.global_write(1951071,0);local start=(BUILTIN and BUILTIN.START_NEW_SCRIPT) or SCRIPT.START_NEW_SCRIPT;local t=start(name,1424);SCRIPT.SET_SCRIPT_AS_NO_LONGER_NEEDED(name);request=nil;assert(type(t)=='number' and t>0,'Terminal launch failed');thread=t;grace=now+2000;status='Terminal launched' end end
  if thread then if A.active(name) then if A.global_read(1971195)==-1 then A.global_write(1971195,0) end;for _,n in ipairs(sales) do if A.active(n) then M.cancel('Sale started');return end end elseif now>grace then M.cancel('Terminal closed') end end
 end);if not ok then M.cancel('Stopped: '..tostring(e):gsub('^.-:%d+: ','')) end
end
return M
