 
local A=require('auroraui_enhanced.heists.runtime_api')
local trace=require('auroraui_enhanced.mission_trace')
local names={'fmmc_launcher','fm_mission_controller','fm_mission_controller_2020','fm_mission_controller_v3',
 'heist_island_planning','gb_casino_heist_planning','gb_gang_ops_planning','tuner_planning','kortz_planning','vehrob_planning',
 'gb_casino_heist','fm_content_vehrob_cargo_ship','fm_content_vehrob_police','fm_content_vehrob_arena','fm_content_vehrob_casino_prize','fm_content_vehrob_submarine',
 'fm_content_smuggler_ops','business_battles_sell','agency_heist1','agency_heist2','agency_heist3a','agency_heist3b','agency_prep1','agency_prep2amb'}
local M={}
function M.new(note)
 local d={rows={},page=1,result='No inspection yet'}
 local function report(s) d.result=s; trace.detail('HEIST REFERENCE',s); note(s) end
 local function threads(name)
  local ok,n=pcall(A.threads,name)
  return ok and type(n)=='number' and n>=0 and n or nil
 end
 function d.scan()
  local rows,active,unknown={},0,0
  for _,name in ipairs(names) do
   local n=threads(name); rows[#rows+1]={name=name,threads=n}
   if n==nil then unknown=unknown+1 elseif n>0 then active=active+1 end
   trace.detail('HEIST REFERENCE SCRIPT',name..': '..tostring(n))
  end
  d.rows=rows; d.page=1; report(active..' active scripts | '..unknown..' unavailable')
 end
 function d.yacht()
  local ok,flow,progress=pcall(function() A.ready(false); return A.getstat('MPX_YACHT_MISSION_FLOW'),A.getstat('MPX_YACHT_MISSION_PROG') end)
  if ok and type(flow)=='number' and type(progress)=='number' then report('Yacht flow: '..flow..' | Progress: '..progress) else report('Yacht progress unavailable: '..tostring(ok and 'missing values' or flow)) end
 end
 function d.lsa()
  local n=threads('fm_content_smuggler_ops'); report(n==nil and 'LSA controller query unavailable' or ('LSA controller: '..n..' running thread(s)'))
 end
 return d
end
return M
