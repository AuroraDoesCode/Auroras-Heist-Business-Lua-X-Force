 
local IO=require('auroraui_enhanced.profile_io');local M={}
M.names={'MC businesses','Bunker','Hangar','Nightclub','Acid Lab','Special Cargo','Vehicle Cargo','Auto Shop','Salvage Yard','Other'}
function M.new(root)
 local s={items={},estimates={}};local path=root..'/business_ledger.txt'
 local function valid(n,lo,hi)return math.tointeger(n) and n>=lo and n<=hi end
 local function save(items,estimates)local d={count=#items};for i,a in ipairs(items)do d['b'..i]=a.business;d['v'..i]=a.amount;d['k'..i]=a.kind end;for i,v in pairs(estimates)do d['e'..i]=v end;IO.write(path,IO.encode('AURORA_LEDGER_1',d))end
 function s.load()local raw=IO.read(path);if not raw then return end;local d=IO.decode(raw,'AURORA_LEDGER_1');assert(valid(d.count,0,200),'Invalid record count');local items,estimates={},{};for i=1,d.count do local b,v,k=d['b'..i],d['v'..i],d['k'..i];assert(valid(b,1,#M.names) and valid(v,0,100000000) and valid(k,1,2),'Invalid record');items[i]={business=b,amount=v,kind=k}end;for i=1,#M.names do local n=d['e'..i];if n then assert(valid(n,0,10080),'Invalid estimate');estimates[i]=n end end;s.items=items;s.estimates=estimates end
 function s.record(b,v,k)assert(valid(b,1,#M.names) and valid(v,0,100000000) and valid(k,1,2),'Invalid record');assert(#s.items<200,'Export before resetting ledger');local items={table.unpack(s.items)};items[#items+1]={business=b,amount=v,kind=k};save(items,s.estimates);s.items=items end
 function s.estimate(b,n)assert(valid(b,1,#M.names) and valid(n,0,10080),'Invalid estimate');local e={};for i,v in pairs(s.estimates)do e[i]=v end;e[b]=n;save(s.items,e);s.estimates=e end
 function s.total(b)local rev,cost,count=0,0,0;for _,a in ipairs(s.items)do if not b or a.business==b then if a.kind==1 then rev=rev+a.amount else cost=cost+a.amount end;count=count+1 end end;return rev,cost,count end
 function s.export()local lines={'Business,Type,Amount'};for _,a in ipairs(s.items)do lines[#lines+1]=M.names[a.business]..','..(a.kind==1 and 'Income' or 'Expense')..','..a.amount end;IO.write(root..'/business_ledger.csv',table.concat(lines,'\r\n')..'\r\n')end
 local ok,e=pcall(s.load);if not ok then s.error=tostring(e)end;return s
end
return M
