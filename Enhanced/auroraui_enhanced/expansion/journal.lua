 
local M={}
function M.new(root)
 local s={entries={},net=0,baseline=nil,last=nil}
 function s.record(game,hand,outcome,delta)
  assert(game=='Blackjack' or game=='Three Card Poker' or game=='Other','Unknown game');assert(type(hand)=='string' and #hand<=256,'Invalid hand');assert(outcome=='Win' or outcome=='Loss' or outcome=='Push' or outcome=='Recorded','Invalid outcome');assert(math.tointeger(delta) and math.abs(delta)<=100000000,'Invalid chip change')
  assert(#s.entries<1000,'Export or reset before adding more records');s.entries[#s.entries+1]={game=game,hand=hand,outcome=outcome,delta=delta};s.net=s.net+delta
 end
 function s.balance(value) assert(math.tointeger(value) and value>=0,'Refresh chip balance first');s.baseline=s.baseline or value;s.last=value;return value-s.baseline end
 function s.reset() s.entries={};s.net=0;s.baseline=nil;s.last=nil end
 function s.export()
  local f=assert(io.open(root..'/casino_history.csv','wb'),'Cannot open history export');local lines={'Game,Hand,Outcome,ChipChange'};local function q(v) return '"'..tostring(v):gsub('"','""')..'"' end
  for _,a in ipairs(s.entries) do lines[#lines+1]=table.concat({q(a.game),q(a.hand),q(a.outcome),a.delta},',') end
  local ok,e=f:write(table.concat(lines,'\r\n')..'\r\n');local c,ce=f:close();assert(ok,e);assert(c,ce)
 end
 return s
end
return M
