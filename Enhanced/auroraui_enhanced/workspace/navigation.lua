 
local IO=require('auroraui_enhanced.profile_io')
local M={}
local data={}
local function add(page,group,labels,keywords)
 for i,label in ipairs(labels) do data[#data+1]={id=page..'_'..group..'_'..i,page=page,group=group,index=i,label=label,keywords=keywords and keywords[i] or ''} end
end
add(1,'page',{'Overview'},{'stock production property value'})
add(2,'player',{'Character status','Animations','Scenarios','Walking styles','Clothing and props','Basic player controls','Weapons','Character model','Face editor','Outfit presets','Player utilities','Tattoos','Face presets','Character preferences','Activity playlist'},{'health armour','dance emote','activity','walk clipset','wardrobe hats glasses accessories','health wanted','inventory','ped','heritage makeup hair eyes','save restore outfit','movement','body decoration','appearance','regeneration crouch hands up head accessories action mode lockpick','queue favourite animation'})
add(3,'vehicle',{'Vehicle spawner','Vehicle tuning','Personal vehicle','Vehicle information','Speedometer','Vehicle presets','Driving utilities','Vehicle body controls'},{'model manufacturer','mods wheels paint suspension lights','garage','stats telemetry','HUD mph kmh','design save load','drift acceleration radio locks','doors windows headlights condition'})
add(3,'tuning',{'Performance','Bodywork and wheels','Paint and glass','Paint library','Lighting','Extras and finish'},{'engine brakes transmission suspension','rims body kit','tint colour','manufacturer colour','xenon neon','livery extras'})
add(3,'drive',{'Driving preferences','Drift and acceleration practice','Vehicle and aircraft telemetry','Number plate editor'},{'radio door lock','score 0-100 timer','pitch yaw speed health altitude vertical speed engine passengers heading live refresh','license registration text design'})
add(4,'business',{'Production','Properties','Cargo','Terminal','Sales','Sale coverage diagnostics','Automation preferences'},{'stock supplies factory','ownership safe','warehouse hangar','business terminal','delivery missions acid lab bunker weed nightclub hangar special cargo','variant controller status acid lab bunker weed nightclub hangar','group resupply restock production intervals stock full save settings'})
add(6,'heist',{'Apartment heists','Diamond Casino heist','Cayo Perico','Doomsday','Kortz Center','Dr Dre Contract','Auto Shop','Cluckin Bell','Oscar Guzman','Salvage Yard'},{'fleeca prison humane series pacific','planning','island','act','mission','agency','contracts','raid','aircraft','robbery'})
add(6,'heist_screen',{'Heist mission tools','Heist diagnostics'},{'compact action filter selected heist edit take payout hold auto shop','script controller yacht lsa agency reference status'})
add(7,'casino',{'Casino overview','Blackjack','Three Card Poker','Roulette','Slots','Lucky Wheel','Casino history','Casino services','Inside Track'},{'chips stats','hand analysis strategy','hand rank','table','reels','prizes','journal records','chip acquire trade in limits script status vehicle reward','horse single race betting'})
add(8,'online',{'Session information','Mission tools','Timers','Stat reader'})
add(10,'world',{'World catalogue','Blueprint slots','Location snapshot','Blueprint editor'},{'objects peds models','save load','coordinates','duplicate undo redo rotation attachments'})
add(11,'extras',{'Business records','Gun Van','Collectibles','Business ledger'},{'ownership stock heat capacity warehouse','map','tracker','sales revenue earnings production estimate history'})
add(13,'page',{'Credits'},{'development contributors references licensing'})
add(9,'page',{'UI settings'},{'theme hotkey scale diagnostics backup restore'})
local by={};for _,d in ipairs(data) do by[d.id]=d end
function M.new(root)
 local s={faves={},recent={},entries=data,status=nil}
 local path=root..'/navigation_v1.txt'
 local recent_path=root..'/navigation_recent_v1.txt'
 local ok_recent,err_recent=pcall(function() local raw=IO.read(recent_path); if not raw then return end; local d=IO.decode(raw,'AURORA_RECENT_1'); local order={};for id,pos in pairs(d) do if by[id] and math.tointeger(pos) and pos>=1 and pos<=20 and not order[pos] then order[pos]=id end end;for i=1,20 do if order[i] then s.recent[#s.recent+1]=order[i] end end end)
 if not ok_recent then s.status=tostring(err_recent) end
 local ok,err=pcall(function() local raw=IO.read(path);if not raw then return end;local d=IO.decode(raw,'AURORA_NAV_1');for k,v in pairs(d)do if by[k] and v==1 then s.faves[k]=true end end end);if not ok then s.status=tostring(err) end
 function s.mark(id)
  assert(by[id],'Unknown route');local nextf={};for k,v in pairs(s.faves)do nextf[k]=v end;nextf[id]=not nextf[id] or nil
  local d={};for k in pairs(nextf)do d[k]=1 end;IO.write(path,IO.encode('AURORA_NAV_1',d));s.faves=nextf
 end
 function s.visit(id) local d=assert(by[id],'Unknown route');for i=#s.recent,1,-1 do if s.recent[i]==id then table.remove(s.recent,i)end end;table.insert(s.recent,1,id);if #s.recent>20 then table.remove(s.recent)end;local records={};for i,key in ipairs(s.recent)do records[key]=i end;local ok,e=pcall(function()IO.write(recent_path,IO.encode('AURORA_RECENT_1',records))end);if not ok then s.status=tostring(e)end;return d end
 function s.find(query,mode)
  local q=tostring(query or ''):lower();local result={};local src=data
  if mode==3 then src={};for _,id in ipairs(s.recent)do src[#src+1]=by[id]end end
  for _,d in ipairs(src)do if mode~=2 or s.faves[d.id] then local hay=(d.label..' '..d.keywords):lower();local match=true;for word in q:gmatch('%S+')do if not hay:find(word,1,true)then match=false;break end end;if match then result[#result+1]=d end end end
  return result
 end
 return s
end
return M
