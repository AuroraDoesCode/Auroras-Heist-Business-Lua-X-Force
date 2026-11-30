local IO=require('auroraui_enhanced.profile_io')
local Auto=require('auroraui_enhanced.businesses.automation')
local Cargo=require('auroraui_enhanced.businesses.cargo')
local Reports=require('auroraui_enhanced.business_reports')
local M={}
function M.new(root,note)
 local s={notice=false,last='Defaults',next=0,full={}}
 local path=root..'/business_preferences_v1.txt'
 local function capture()local d={supply=Auto.interval('supply'),production=Auto.interval('production'),cargo=Cargo.interval(),notice=s.notice and 1 or 0};for i,n in ipairs(Auto.names())do d['threshold'..i]=Auto.threshold(n)end;return d end
 function s.save()IO.write(path,IO.encode('AURORA_BUSINESS_PREFS_1',capture()));s.last='Automation preferences saved';return s.last end
 function s.load()
  local raw=IO.read(path);if not raw then s.last='No saved preferences';return s.last end
  local d=IO.decode(raw,'AURORA_BUSINESS_PREFS_1');local valid={supply={[60000]=true,[120000]=true,[300000]=true},production={[5000]=true,[10000]=true,[15000]=true,[30000]=true},cargo={[300000]=true,[600000]=true,[900000]=true},notice={[0]=true,[1]=true}}
  for i in ipairs(Auto.names())do valid['threshold'..i]={[10]=true,[20]=true,[30]=true,[50]=true}end
  for k,allowed in pairs(valid)do assert(allowed[d[k]],'Invalid preference: '..k)end;for k in pairs(d)do assert(valid[k],'Unknown preference')end
  Auto.set_interval('supply',d.supply);Auto.set_interval('production',d.production);Cargo.set_interval(d.cargo);s.notice=d.notice==1;s.full={};for i,n in ipairs(Auto.names())do Auto.set_threshold(n,d['threshold'..i])end
  s.last='Preferences loaded; no jobs automatically enabled';return s.last
 end
 function s.tick(now)
  if not s.notice or now<s.next then return end;s.next=now+5000
  local ok,report=pcall(Reports.snapshot);if not ok or not report then return end
  local full={};for _,d in ipairs(report.cards or {})do if d.category=='Business' and type(d.stock)=='number' and type(d.cap)=='number' and d.cap>0 and d.stock>=d.cap then full[d.name]=true;if not s.full[d.name]then note(d.name..' stock full','info')end end end;s.full=full
 end
 local ok,e=pcall(s.load);if not ok then s.last='Preferences unavailable: '..tostring(e)end
 return s
end
return M
