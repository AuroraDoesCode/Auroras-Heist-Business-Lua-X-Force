 
local Scheduler=require('auroraui_enhanced.lib.scheduler')
local M={}
function M.new(stages,report,unregister)
 local s={started=false,attempted=false,failures={},finished=false}
 local function emit(event,detail) pcall(report,event,detail) end
 local function fail(name,why)
  s.failures[#s.failures+1]=name..': '..tostring(why);emit('UNLOAD STAGE FAILED',s.failures[#s.failures])
 end
 local worker=Scheduler.new{budget=1,clock=function() return 0 end,report=function(n,e) fail(n,e) end}
 function s.begin()
  if s.started then return false end
  s.started=true;emit('UNLOAD BEGIN','normal workers stopped; callbacks locked')
  assert(worker.spawn('shutdown',function()
   for _,stage in ipairs(stages) do
    emit('UNLOAD STAGE BEGIN',stage[1])
    local ok,result=pcall(stage[2],function(detail)
     if detail then emit('UNLOAD STEP',stage[1]..' | '..tostring(detail)) end
     coroutine.yield()
    end)
    if not ok or result==false then fail(stage[1],result) else emit('UNLOAD STAGE END',stage[1]) end
    coroutine.yield()
   end
  end));worker.seal();return true
 end
 function s.tick()
  if not s.started or s.attempted then return end
  if worker.is_running('shutdown') then
   worker.tick(0);return  
  end
  worker.kill_all();s.finished=true;s.attempted=true
  emit('UNLOAD CLEANUP COMPLETE',#s.failures==0 and 'all stages returned successfully' or table.concat(s.failures,'; '))
  emit('UNREGISTER BEGIN','single attempt')
  local ok,result=pcall(unregister)
  if not ok or result==false then fail('unregister',result) end
   
 end
 return s
end
return M
