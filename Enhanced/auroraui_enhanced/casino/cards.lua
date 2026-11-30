 
local M={}
local ranks={'A','2','3','4','5','6','7','8','9','10','J','Q','K'}
local suits={'Clubs','Diamonds','Hearts','Spades'}
function M.rank(c) assert(type(c)=='number' and c%1==0 and c>=1 and c<=52,'Invalid card'); return (c-1)%13+1 end
function M.suit(c) M.rank(c); return (c-1)//13+1 end
function M.name(c) return ranks[M.rank(c)]..' '..suits[M.suit(c)] end
function M.names(cards) local a={}; for i,c in ipairs(cards) do a[i]=M.name(c) end; return table.concat(a,', ') end
function M.blackjack(cards)
 local total,aces=0,0
 for _,c in ipairs(cards) do local r=M.rank(c); total=total+math.min(r,10); if r==1 then aces=aces+1 end end
 local soft=aces>0 and total+10<=21
 if soft then total=total+10 end
 return {total=total,soft=soft,bust=total>21,natural=#cards==2 and total==21}
end
function M.hit_risk(cards)
 local bust=0; for c=1,52 do local hand={table.unpack(cards)}; hand[#hand+1]=c; if M.blackjack(hand).bust then bust=bust+1 end end
 return bust/52  
end
function M.poker(cards)
 assert(#cards==3,'Exactly three cards required')
 local seen,values={},{}; local flush=true
 for i,c in ipairs(cards) do assert(not seen[c],'Duplicate card'); seen[c]=true; local r=M.rank(c); values[i]=r==1 and 14 or r; flush=flush and M.suit(c)==M.suit(cards[1]) end
 table.sort(values,function(a,b) return a>b end)
 local a,b,c=table.unpack(values); local straight=a==b+1 and b==c+1; if a==14 and b==3 and c==2 then straight=true; a=3 end
 local category,score,tie
 if straight and flush then category,score,tie='Straight flush',6,{a}
 elseif a==b and b==c then category,score,tie='Three of a kind',5,{a}
 elseif straight then category,score,tie='Straight',4,{a}
 elseif flush then category,score,tie='Flush',3,values
 elseif a==b then category,score,tie='Pair',2,{a,c}
 elseif b==c then category,score,tie='Pair',2,{b,a}
 else category,score,tie='High card',1,values end
 local play=score>1 or values[1]>12 or (values[1]==12 and (values[2]>6 or values[2]==6 and values[3]>=4))
 return {category=category,score=score,tie=tie,qualifies=score>1 or values[1]>=12,play=play}
end
function M.compare(a,b) local x,y=M.poker(a),M.poker(b); if x.score~=y.score then return x.score>y.score and 1 or -1 end; for i=1,#x.tie do if x.tie[i]~=y.tie[i] then return x.tie[i]>y.tie[i] and 1 or -1 end end; return 0 end
 
 
function M.blackjack_advice(hand,dealer)
 assert(type(dealer)=='number' and dealer>=1 and dealer<=10 and dealer%1==0,'Invalid dealer up-card')
 if #hand<2 then return 'Select at least two cards' end
 local v=M.blackjack(hand); if v.bust then return 'Bust' elseif v.total==21 then return 'Stand' end
 local d=dealer==1 and 11 or dealer
 local two=#hand==2
 if two then
  local a,b=M.rank(hand[1]),M.rank(hand[2]); if a==b then
   if a==1 or a==8 then return 'Split' end
   if a==9 then return (d>=2 and d<=6 or d==8 or d==9) and 'Split' or 'Stand' end
   if (a==2 or a==3 or a==7) and d>=2 and d<=7 then return 'Split' end
   if a==4 and (d==5 or d==6) then return 'Split' end
   if a==6 and d>=2 and d<=6 then return 'Split' end
  end
 end
 local t=v.total
 local function dbl(test,fallback) return test and two and 'Double (if allowed)' or fallback end
 if v.soft then
  if t>=19 then return 'Stand' end
  if t==18 then if d>=3 and d<=6 then return dbl(true,'Stand') end; return (d==2 or d==7 or d==8) and 'Stand' or 'Hit' end
  if t==17 then return dbl(d>=3 and d<=6,'Hit') end
  if t==15 or t==16 then return dbl(d>=4 and d<=6,'Hit') end
  return dbl(d==5 or d==6,'Hit')
 end
 if t>=17 then return 'Stand' end
 if t>=13 then return d>=2 and d<=6 and 'Stand' or 'Hit' end
 if t==12 then return d>=4 and d<=6 and 'Stand' or 'Hit' end
 if t==11 then return dbl(d<=10,'Hit') end
 if t==10 then return dbl(d<=9,'Hit') end
 if t==9 then return dbl(d>=3 and d<=6,'Hit') end
 return 'Hit'
end
return M
