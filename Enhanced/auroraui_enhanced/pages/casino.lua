 
local Cards=require('auroraui_enhanced.casino.cards')
return function(S,ui,root)
 local C,panel,button,label,dropdown=ui.C,ui.panel,ui.button,ui.label,ui.dropdown
 local rt=require('auroraui_enhanced.casino.runtime')(ui.note,S.trace)
 local selected=1; local names={'Overview','Blackjack','Three Card Poker','Roulette','Slots','Lucky Wheel','History','Services','Inside Track'}
 local journal=require('auroraui_enhanced.expansion.journal').new(root); local hist_kind,hist_outcome,hist_page=1,1,1;local chip_input='0';local balance_delta=nil;local reset_armed=false
 local hands={blackjack={},poker={}}; local card=1; local confirm=nil
 local dealer=1; local dealer_names={'Ace','2','3','4','5','6','7','8','9','10 / face card'}
 local choices={}; for i=1,52 do choices[i]=Cards.name(i) end
 local needs_confirm={['Force Dealer Bust']=true,['Reset Casino Cooldown']=true,['Force Red 18']=true,['Rig Slot Machines']=true,['Lose Slot Machines']=true,['Apply Lucky Wheel Prize']=true,['Request low dealer hand']=true,['Apply selected pocket']=true,['Arm single-race result']=true}
 local function reset_confirmation() confirm=nil end
 local function rows(group,px,py,pw)
  local arr=rt.groups[group] or {}; local yy=py
  for i,row in ipairs(arr) do
   local item=row; local key='casino:legacy:'..selected..':'..i
   if row.items then
    label(px,yy+9,row.title,15,C.muted,false,pw); dropdown(key,px,yy+22,pw,row.items,row.get,function(v) row.set(v); reset_confirmation() end); yy=yy+68
   else
    local armed=confirm==item
    button(key,px,yy,pw,34,armed and 'Confirm: '..item.title or item.title,function()
     if needs_confirm[item.title] and confirm~=item then confirm=item; ui.note('Press again to confirm','warning'); return end
     reset_confirmation(); rt.run(item)
    end,armed); yy=yy+42
   end
  end
  return yy
 end
 local function hand_panel(kind,px,py,pw)
  local hand=hands[kind]; local max=kind=='blackjack' and 7 or 3
  label(px,py+10,'Manually select a card or capture your dealt hand.',15,C.muted,false,pw)
  local fw=(pw-8)*.67
  dropdown('casino:card',px,py+26,fw,choices,function() return card end,function(i) card=i end)
  button('casino:add',px+fw+8,py+26,pw-fw-8,36,'Add card',function()
   if #hand>=max then ui.note('Hand is full','warning'); return end
   if kind=='poker' then for _,v in ipairs(hand) do if v==card then ui.note('Duplicate card','warning');return end end end
   hand[#hand+1]=card
  end)
  local bw=(pw-8)/2
  button('casino:undo',px,py+70,bw,32,'Remove last',function() table.remove(hand) end)
  button('casino:clear',px+bw+8,py+70,bw,32,'Clear hand',function() hands[kind]={} end)
  if kind=='blackjack' then
   button('casino:capture',px,py+110,bw,34,'Capture own hand',function() local v=rt.capture('blackjack',false); if v then hands[kind]=v end end,true)
   button('casino:capturesplit',px+bw+8,py+110,bw,34,'Capture split hand',function() local v=rt.capture('blackjack',true); if v then hands[kind]=v end end)
  else
   button('casino:capture',px,py+110,pw,34,'Capture own hand',function() local v=rt.capture('poker'); if v then hands[kind]=v end end,true)
  end
  local labels={}; for i,c in ipairs(hand) do labels[i]=Cards.name(c) end
  for i=1,#labels do
   local col=(i-1)%2; local line=(i-1)//2
   label(px+col*(bw+8),py+162+line*20,labels[i],15,C.white,false,bw)
  end
  if #hand==0 then label(px,py+163,'No cards selected',16,C.dim,false,pw) end
  if kind=='blackjack' and #hand>0 then
   local v=Cards.blackjack(hand)
   label(px,py+253,(v.bust and 'Bust' or v.natural and 'Blackjack' or v.soft and 'Soft total' or 'Hard total')..': '..v.total,20,v.bust and C.warn or C.green,false,pw)
   label(px,py+286,string.format('Approx. next-card bust risk: %.1f%%',100*Cards.hit_risk(hand)),16,C.muted,false,pw)
   label(px,py+311,'Independent draw approximation; not live deck odds.',14,C.dim,false,pw)
  elseif kind=='poker' and #hand==3 then
   local ok,v=pcall(Cards.poker,hand)
   if ok then
    label(px,py+230,v.category,22,C.green,false,pw)
    label(px,py+265,v.play and 'Basic strategy: Play' or 'Basic strategy: Fold',17,C.white,false,pw)
    label(px,py+293,'Queen-6-4 threshold (standard Three Card Poker).',14,C.dim,false,pw)
   else label(px,py+230,tostring(v):gsub('^.-:%d+: ',''),16,C.warn,false,pw) end
  elseif kind=='poker' then label(px,py+230,'Select three cards to evaluate the hand.',16,C.muted,false,pw) end
 end
 local page_epoch
 local function render(x,y,w)
  if S.route and S.route.group=="casino" then selected=S.route.index;S.route=nil;reset_confirmation()end
  if page_epoch~=S.page_epoch then page_epoch=S.page_epoch; confirm=nil end
  if S.trace then S.trace.stage('CASINO SUBTAB',names[selected] or 'unknown') end
  local short_names={'Overview','Blackjack','3 Card Poker','Roulette','Slots','Lucky Wheel','History','Services','Inside Track'}
  local tw=(w-(#names-1)*8)/#names
  for i,name in ipairs(names) do local k=i; button('casino:tab:'..i,x+(i-1)*(tw+8),y,tw,36,short_names[i],function() selected=k; reset_confirmation(); S.popup=nil; S.scroll=0 end,selected==i) end
  local top=y+48; local left=(w-12)*.5; local rx=x+left+12; local right=w-left-12
  if selected==1 then
   panel(x,top,left,400,'Casino account',function(px,py,pw)
    label(px,py+12,'CHIP BALANCE',15,C.muted,false,pw)
    label(px,py+42,tostring(rt.balance or 'Not read'),28,C.white,false,pw)
    label(px,py+82,'Daily winnings: '..tostring(rt.winnings or '--'),17,C.muted,false,pw)
    label(px,py+110,'Daily limit: '..tostring(rt.limit or '--'),17,C.muted,false,pw)
    button('casino:refresh',px,py+135,pw,38,'Refresh casino stats',rt.refresh,true)
    rows('Casino Tools',px,py+180,pw)
   end)
   panel(rx,top,right,400,'Games & status',function(px,py,pw)
    for i=2,6 do local k=i; button('casino:quick:'..i,px,py+(i-2)*42,pw,34,names[i],function() selected=k; reset_confirmation(); S.popup=nil; S.scroll=0 end) end
    label(px,py+230,'Latest result',15,C.muted,false,pw)
    label(px,py+260,rt.status,16,C.white,false,pw)
    button('casino:services:quick',px,py+296,(pw-8)/2,34,'Chip services',function() selected=8;reset_confirmation();S.popup=nil;S.scroll=0 end)
    button('casino:track:quick',px+(pw+8)/2,py+296,(pw-8)/2,34,'Inside Track',function() selected=9;reset_confirmation();S.popup=nil;S.scroll=0 end)
   end)
  elseif selected==2 or selected==3 then
   local group=selected==2 and 'Blackjack' or 'Three Card Poker'; local kind=selected==2 and 'blackjack' or 'poker'
   panel(x,top,left,400,group..' tools',function(px,py,pw)
    local yy=rows(group,px,py,pw)
    label(px,yy+14,'Latest result',15,C.muted,false,pw)
    label(px,yy+42,rt.status,16,C.white,false,pw)
    label(px,yy+80,'Enter a live table for runtime operations.',15,C.dim,false,pw)
    if selected==2 then
     label(px,py+212,'Visible dealer up-card (manual)',15,C.muted,false,pw)
     dropdown('casino:upcard',px,py+226,pw,dealer_names,function() return dealer end,function(i) dealer=i end)
     label(px,py+282,Cards.blackjack_advice(hands.blackjack,dealer),20,C.green,false,pw)
     label(px,py+311,'Reference: S17, DAS, no surrender.',14,C.dim,false,pw)
    else
     label(px,yy+107,'Dealer edit: during play/fold decision only.',14,C.warn,false,pw)
     label(px,py+223,'Three-card probabilities (single deck)',15,C.muted,false,pw)
     label(px,py+249,'Straight flush 0.22% | Trips 0.24%',15,C.white,false,pw)
     label(px,py+273,'Straight 3.26% | Flush 4.96%',15,C.white,false,pw)
     label(px,py+297,'Pair 16.94% | High card 74.39%',15,C.white,false,pw)
    end
   end)
   panel(rx,top,right,400,'Hand analysis',function(px,py,pw) hand_panel(kind,px,py,pw) end)
  elseif selected==8 then
   panel(x,top,left,400,'Chip services',function(px,py,pw)
    label(px,py+12,'Acquire limits (reference fields)',15,C.muted,false,pw)
    label(px,py+43,'Acquire 1: '..tostring(rt.service.limit1 or '--'),20,C.white,false,pw)
    label(px,py+76,'Acquire 2: '..tostring(rt.service.limit2 or '--'),20,C.white,false,pw)
    label(px,py+113,'Trade-in: '..tostring(rt.service.limit3 or '--'),20,C.white,false,pw)
    button('casino:services:refresh',px,py+143,pw,38,'Refresh services and scripts',rt.refresh_services,true)
    button('casino:services:account',px,py+190,pw,34,'Refresh account balance',rt.refresh)
    label(px,py+242,'Chip balance: '..tostring(rt.balance or '--'),17,C.white,false,pw)
    label(px,py+270,'Read-only fields; not live-validated.',14,C.dim,false,pw)
    label(px,py+296,'Latest: '..rt.status,15,C.muted,false,pw)
   end)
   panel(rx,top,right,400,'Script status (manual snapshot)',function(px,py,pw)
    local scripts={'Blackjack','Three Card Poker','Roulette','Slots','Lucky Wheel','Vehicle reward'}
    for i,name in ipairs(scripts) do
     local count=rt.service[i];local state=count==nil and 'Not read' or count==0 and 'Inactive' or count==1 and 'Active' or ('Threads: '..count)
     label(px,py+12+(i-1)*43,name,16,C.white,false,pw*.65)
     label(px+pw*.66,py+12+(i-1)*43,state,15,count==1 and C.green or C.muted,false,pw*.34)
    end
    label(px,py+280,'Active does not confirm table or reward eligibility.',14,C.dim,false,pw)
   end)
  elseif selected==7 then
   local function attempt(f) local ok,e=pcall(f);if not ok then ui.note(tostring(e),'warning') end end
   panel(x,top,left,400,'Session journal',function(px,py,pw)
    dropdown('casino:history:game',px,py,pw,{'Blackjack','Three Card Poker','Other'},function()return hist_kind end,function(v)hist_kind=v end)
    dropdown('casino:history:outcome',px,py+45,pw,{'Recorded','Win','Loss','Push'},function()return hist_outcome end,function(v)hist_outcome=v end)
    button('casino:history:delta',px,py+91,pw,34,'Net chips: '..chip_input,function()ui.search(chip_input,function(v) local n=tonumber(v);if math.tointeger(n) and math.abs(n)<=100000000 then chip_input=tostring(math.tointeger(n)) else ui.note('Enter signed whole chip amount','warning') end end)end)
    button('casino:history:record',px,py+132,pw,34,'Record selected hand / outcome',function()attempt(function()local game=({'Blackjack','Three Card Poker','Other'})[hist_kind];local h=hist_kind==1 and hands.blackjack or hist_kind==2 and hands.poker or {};local cards={};for _,c in ipairs(h)do cards[#cards+1]=Cards.name(c) end;journal.record(game,table.concat(cards,' '),({'Recorded','Win','Loss','Push'})[hist_outcome],tonumber(chip_input));hist_page=math.max(1,math.ceil(#journal.entries/4));ui.note('Hand recorded')end)end,true)
    button('casino:history:balance',px,py+174,pw,34,'Sample chip balance',function()attempt(function()local previous=rt.balance;rt.balance=nil;rt.refresh();assert(rt.balance~=nil,'Balance unavailable');balance_delta=journal.balance(rt.balance)end)end)
    label(px,py+231,'Recorded net: '..journal.net..' chips',18,C.white,false,pw)
    label(px,py+263,'Balance change: '..tostring(balance_delta or '--'),16,C.muted,false,pw)
    label(px,py+299,'Manual entries; balance includes other transactions.',14,C.dim,false,pw)
   end)
   panel(rx,top,right,400,'Hand history',function(px,py,pw)
    local pages=math.max(1,math.ceil(#journal.entries/4));hist_page=math.min(hist_page,pages)
    for i=(hist_page-1)*4+1,math.min(hist_page*4,#journal.entries) do local e=journal.entries[i];local yy=py+((i-1)%4)*45;label(px,yy+10,e.game..' | '..e.outcome..' | '..e.delta,16,C.white,false,pw);label(px,yy+28,e.hand,14,C.muted,false,pw)end
    local bw=(pw-8)/2
    button('casino:history:prev',px,py+185,bw,32,'Previous',function()hist_page=math.max(1,hist_page-1)end)
    button('casino:history:next',px+bw+8,py+185,bw,32,'Next',function()hist_page=math.min(pages,hist_page+1)end)
    label(px,py+230,#journal.entries..' hands | page '..hist_page..'/'..pages,15,C.muted,false,pw)
    button('casino:history:export',px,py+246,bw,34,'Export CSV',function()attempt(function()journal.export();ui.note('Saved casino_history.csv')end)end)
    button('casino:history:reset',px+bw+8,py+246,bw,34,reset_armed and 'Confirm reset' or 'Reset session',function()if not reset_armed then reset_armed=true;return end;journal.reset();balance_delta=nil;hist_page=1;reset_armed=false end,reset_armed)
   end)
  else
   local group=({'','','','Roulette','Slot machines','Lucky Wheel','','','Inside Track'})[selected]
   panel(x,top,left,400,group..' tools',function(px,py,pw) rows(group,px,py,pw) end)
   panel(rx,top,right,400,'Game status',function(px,py,pw)
    label(px,py+12,'Latest result',15,C.muted,false,pw); label(px,py+42,rt.status,18,C.white,false,pw)
    label(px,py+86,'Requires a compatible active game script.',15,C.dim,false,pw)
    label(px,py+115,'Live actions use previous Enhanced controls.',15,C.dim,false,pw)
    if selected==9 then label(px,py+155,'Single-event race only; no shared main-event writes.',15,C.warn,false,pw); label(px,py+188,'If safe window is missed, no result is changed.',15,C.muted,false,pw) end
    if selected==5 then label(px,py+155,'Restore saved reels before leaving the machine.',15,C.warn,false,pw) end
   end)
  end
  return 448
 end
 return render,rt
end
