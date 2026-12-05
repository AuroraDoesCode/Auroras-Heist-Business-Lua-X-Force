return function(note,trace)
    local M={groups={},order={},status="Ready"}
    local A=require("auroraui_enhanced.heists.runtime_api")
    local Native=require("auroraui_enhanced.native_compat")
    local Cards=require("auroraui_enhanced.casino.cards")
    local function notify(v) M.status=tostring(v); note(M.status) end
    local function log(message)
        if trace then trace.event('CASINO DETAIL',message) end
    end
    local function event(name,detail)
        if trace then trace.event('CASINO '..name,detail) end
    end
    local joaat=A.hash
    local visual={script_host_status=A.host,heist_teleport=A.teleport}
    local stats={get_int=A.getstat,set_int=function(n,v) A.setstat(n,v); return true end,get_character_slot=function() return A.getstat("MPPLY_LAST_MP_CHAR") end}
    local sale_monitor={session=function() A.ready(false); return true end}
    local function add(group,row) if not M.groups[group] then M.order[#M.order+1]=group; M.groups[group]={} end; M.groups[group][#M.groups[group]+1]=row end
    local Menu={}
    function Menu.submenu(_,group) if not M.groups[group] then M.order[#M.order+1]=group; M.groups[group]={} end end
    function Menu.submenus(_,groups) for _,group in ipairs(groups) do Menu.submenu(nil,group) end end
    function Menu.button(group,title,fn) add(group,{title=title,run=fn}) end
    function Menu.slider(group,title,items,set,get) add(group,{title=title,items=items,get=get,set=function(i) set(i-1) end}) end
    local parent = "Casino Tools"
    Menu.submenu(nil, parent)
    local function active(name)
        return A.threads(name)==1
    end
    local function hosted(name)
        if not active(name) then return false end
        return visual.script_host_status(name)==true
    end
    local function read(name,index) return A.local_read(A.hash(name),index) end
    Menu.button(parent,"Teleport to Casino",function()
        A.ready(false); visual.heist_teleport(924.638,46.6918,81.1063,false,false)
        notify('Casino teleport requested')
    end)
    Menu.button(parent,"Read Chip Balance",function() A.ready(false); notify("Chips: "..stats.get_int("MPX_CASINO_CHIPS")) end)
    Menu.button(parent,"Read Casino Cooldown",function()
        A.ready(false); local won=stats.get_int("MPPLY_CASINO_CHIPS_WON_GD")
        local limit=g_tunables.get_int(joaat("VC_CASINO_CHIP_MAX_WIN_DAILY"))
        notify("Casino winnings: "..won.." / "..limit)
    end)
    Menu.button(parent,"Reset Casino Cooldown",function()
        A.ready(false); for _,key in ipairs({"MPPLY_CASINO_CHIPS_WON_GD","MPPLY_CASINO_CHIPS_WONTIM","MPPLY_CASINO_GMBLNG_GD","MPPLY_CASINO_BAN_TIME","MPPLY_CASINO_CHIPS_PURTIM","MPPLY_CASINO_CHIPS_PUR_GD","MPPLY_CASINO_CHIPS_SOLD","MPPLY_CASINO_CHIPS_SELTIM"}) do
            assert(stats.set_int(key,0),"Stat write failed: "..key)
        end
    end)
     
     
    local C={prize=1,slot_original=nil,roulette=19,horse=1}
    local function player()
        assert(g_util.is_enhanced_version(), 'Enhanced only')
        assert(sale_monitor.session(), 'Stable online session required')
        local p=math.tointeger(Native.call("PLAYER","PLAYER_ID")); local c=math.tointeger(stats.get_character_slot())
        assert(p and p>=0 and p<32 and (c==0 or c==1),'Invalid player or character')
        return p,c
    end
    local function local_int(n,i)
        assert(A.threads(n)==1,'Expected one active '..n..' thread')
        return assert(math.tointeger(read(n,i)), 'Invalid casino local '..i)
    end
    local function table_at(n,base,stride,offset,count,exclusive)
        local p,c=player()
        assert(local_int(n,base)==32,'Unexpected player array size')
        local t=local_int(n,base+1+p*stride+offset)
        assert(t>=0 and t<count,'Join the relevant casino table first')
        if exclusive then
            assert(hosted(n),'Local player is not verified script host')
            for i=0,31 do
                if i~=p then assert(local_int(n,base+1+i*stride+offset)~=t,'Another player is at this table') end
            end
        end
        return t,p,c
    end
    local function put(n,i,v)
        if local_int(n,i)==v then return end
        assert(SCRIPT.SET_LOCAL_I(joaat(n),i,v)~=false,'Casino local write rejected: '..i)
        assert(local_int(n,i)==v,'Casino local readback mismatch: '..i)
    end
    local function batch(n,changes,check)
        local previous={}; for i,f in ipairs(changes) do previous[i]=local_int(n,f[1]) end
        if check then check() end
        local applied=0
        local ok,e=pcall(function() for i,f in ipairs(changes) do applied=i; put(n,f[1],f[2]) end end)
        if not ok then
            local safe=not check or pcall(check)
            if safe then for i=applied,1,-1 do local f=changes[i]; pcall(function() if local_int(n,f[1])==f[2] then put(n,f[1],previous[i]) end end) end end
            error(e,0)
        end
    end
    local function card_name(n)
        if not math.tointeger(n) or n<1 or n>52 then return 'Not dealt' end
        local ranks={[0]='King',[1]='Ace',[11]='Jack',[12]='Queen'}
        return (ranks[n%13] or tostring(n%13))..' of '..({'Clubs','Diamonds','Hearts','Spades'})[math.floor((n-1)/13)+1]
    end
    local function bj(exclusive)
        local n='blackjack'; local t,p,c=table_at(n,1807,8,4,4,exclusive)
        local b=147+846+1+t*13
        assert(local_int(n,147+846)==4 and local_int(n,b)==11,'Unexpected blackjack dealer array')
        local count=local_int(n,b+12)
        assert(count>=1 and count<=11,'Dealer hand not dealt')
        return b,t,count,p,c
    end
    local function bj_card()
        local b,t,count=bj(false); local card=local_int('blackjack',b+1)
        assert(card>=1 and card<=52,'Dealer card not dealt')
        return card_name(card),t,count
    end
    local function bj_bust()
        local n='blackjack'; local b,t,count=bj(true)
         
        assert(count>=2,'Wait for the dealer hand to be dealt')
        assert(count>=3,'Wait until dealer draws a third card; hand size is not modified')
        assert(local_int(n,147+1515+1+t)==8,'Wait for the active dealer draw stage')
        local changes={}; for i=1,count do changes[i]={b+i,({10,23,36,49})[(i-1)%4+1]} end
        batch(n,changes,function() local bb,tt,cc=bj(true); assert(bb==b and tt==t and cc==count and local_int(n,147+1515+1+t)==8,'Dealer hand changed') end)
        log('Blackjack dealer hand write verified; table='..t)
        notify('Dealer bust requested; verify round result')
    end
    local function poker_info()
        local n='three_card_poker'; local t=table_at(n,780,9,2,4,false)
        local b=147+168+1+t*55
        assert(local_int(n,147+168)==4 and local_int(n,b+2)==52,'Unexpected poker deck layout')
        local hand=147+389+1+t*5
        local count=local_int(n,hand)
        local cards={}; if count==3 then for i=1,3 do cards[i]=card_name(local_int(n,hand+1+i)) end end
        return t,local_int(n,147+576+1+t),#cards>0 and table.concat(cards,', ') or 'Not dealt'
    end
    local function poker_weak()
        local n='three_card_poker'; local t,p=table_at(n,780,9,2,4,true)
        local phase=147+576+1+t; local dealer=147+389+1+t*5; local hand=147+410+1+p*5
        local function check()
            local tt,pp=table_at(n,780,9,2,4,true); assert(tt==t and pp==p and local_int(n,phase)==9,'Wait for your play/fold decision')
            assert(local_int(n,147+389)==4 and local_int(n,dealer)==3 and local_int(n,dealer+1)==3,'Dealer hand layout unavailable')
            assert(local_int(n,147+410)==32 and local_int(n,hand)==3 and local_int(n,hand+1)==3,'Player hand layout unavailable')
            local row=780+1+p*9; assert(local_int(n,row+3)>0 and (local_int(n,row)&((1<<1)|(1<<3)))==0,'Ante and undecided hand required')
        end
        check(); local used={}; for i=1,3 do local v=local_int(n,hand+1+i); Cards.rank(v); used[v]=true; Cards.rank(local_int(n,dealer+1+i)) end
        local picked={}; for i=1,3 do local rank=({2,4,7})[i]; for j=0,3 do local v=rank+13*((i-1+j)%4); if not used[v] then picked[i]=v; break end end; assert(picked[i],'No unused dealer card') end
        assert(not Cards.poker(picked).qualifies,'Dealer selection is not a weak hand')
        local changes={}; for i=1,3 do changes[i]={dealer+1+i,picked[i]} end
        batch(n,changes,check); log('Poker dealer hand updated; table='..t..' cards='..Cards.names(picked)); notify('Dealer low hand requested; play normally to verify')
    end
    local function roulette(exclusive)
        local n='casinoroulette'; local t=table_at(n,155+1652,33,1,6,exclusive)
        local header=155+1357+153
        assert(local_int(n,header)==6,'Unexpected roulette result array')
        local index=header+1+t; local v=local_int(n,index)
        assert(v>=0 and v<=37,'Unexpected roulette outcome')
        return index,t,v
    end
    local function roulette_selected()
        local index,t=roulette(true); local v=C.roulette-1
        put('casinoroulette',index,v)
        log('Roulette selected result '..v..'; table='..t); notify('Selected pocket requested; verify spin')
    end
    local function roulette_red()
        local index,t=roulette(true)
        put('casinoroulette',index,18)
        log('Roulette red 18 readback verified; table='..t)
        notify('Red 18 requested for current table; verify round result')
    end
    local function slot_layout()
        local n='casino_slots'; local p,c=player(); local machine=local_int(n,2158)
        assert(machine>=0 and machine<54,'Sit at a slot machine first')
        local flags=local_int(n,1671)
        assert((flags&1)~=0,'Sit at a slot machine first')
        assert((flags&(1<<24))==0,'Wait until the reels stop spinning')
        assert(local_int(n,1382)==3,'Unexpected reel count')
        local fields={}
        for reel=0,2 do
            local header=1383+reel*65
            assert(local_int(n,header)==64,'Unexpected reel length')
            for pos=1,64 do
                local i=header+pos; local v=local_int(n,i)
                assert(v>=0 and v<=7,'Unexpected reel symbol')
                fields[#fields+1]={i,v}
            end
        end
        return fields,machine,p,c
    end
    local function rig_slots(value)
        local n='casino_slots'; local fields,m,p,c=slot_layout()
        if C.slot_original then
            local s=C.slot_original
            assert(s.machine==m and s.player==p and s.char==c,'Previous slot context changed; clear saved snapshot')
        else C.slot_original={fields=fields,machine=m,player=p,char=c} end
        local changes={}; for i,f in ipairs(fields) do changes[i]={f[1],value} end
        batch(n,changes,function() local _,mm,pp,cc=slot_layout(); assert(mm==m and pp==p and cc==c,'Slot context changed') end)
        C.slot_original.last=value
        log('Slots: '..#fields..' reel symbols set to '..value..'; machine='..m)
        notify('Slot reel write verified; spin normally to test')
    end
    local function restore_slots()
        local s=assert(C.slot_original,'No saved reel snapshot')
        local fields,m,p,c=slot_layout()
        assert(m==s.machine and p==s.player and c==s.char,'Original slot context no longer active')
        assert(s.last~=nil,'No completed reel write')
        for _,f in ipairs(fields) do assert(f[2]==s.last,'Reels changed since last write; refusing restore') end
        batch('casino_slots',s.fields,function() local _,mm,pp,cc=slot_layout(); assert(mm==m and pp==p and cc==c,'Slot context changed') end)
        C.slot_original=nil; notify('Original reel symbols restored')
    end
    local prizes={'Vehicle','Mystery','Cash','Chips','RP','Discount','Clothing','Random'}
    local prize_ids={18,11,19,15,17,4,8}
    local function wheel()
        local n='casino_lucky_wheel'; local p=player(); local spinner=local_int(n,148)
        assert(spinner==p,'Start your own Lucky Wheel spin first')
        local phase=local_int(n,311+45)
        assert(phase==9 or phase==10,'Wait until your wheel is spinning')
        local id=assert(prize_ids[C.prize==8 and math.random(1,7) or C.prize],'Invalid prize selection')
        batch(n,{{311+14,id},{311+45,11}},function() assert(local_int(n,148)==p and (local_int(n,311+45)==9 or local_int(n,311+45)==10),'Spin changed') end)
        log('Lucky Wheel prize '..id..' requested')
        notify('Wheel prize requested; verify reward')
    end
    local horse_base=245+628; local race=horse_base+129
    local function horse_context()
        local n='am_mp_casino'; local p,c=player(); local flags=local_int(n,race+1); local phase=local_int(n,race+2); local state=local_int(n,horse_base+191)
        assert((flags&3)==2 and state>=6 and state<12,'Join a single-event Inside Track race')
        assert(local_int(n,race+3)==6 and local_int(n,race+10)==6,'Unexpected race arrays')
        local bet=local_int(n,horse_base+40+16); local chips=local_int(n,horse_base+40+17)
        assert(bet>=0 and bet<6 and chips>0,'Place a single-event bet first')
        return n,p,c,phase,bet
    end
    local function horse_apply()
        local n,p,c,phase,bet=horse_context(); assert(phase==3,'Pre-race result generation window not active')
        local winner=local_int(n,race+17); assert(winner>=0 and winner<6,'Race result not generated')
        local times={}; local min,idx,max=math.huge,nil,0
        for i=0,5 do local t=local_int(n,race+11+i); assert(t>0 and t<600000,'Invalid horse time'); times[i]=t; if t<min then min,idx=t,i end; max=math.max(max,t) end
        assert(idx==winner and local_int(n,race+19)==max,'Race timing mismatch'); local desired=C.horse-1
        assert(desired==bet,'Select the horse you bet on')
        if desired~=winner then
            assert(times[desired]>times[winner],'Ambiguous race time')
            batch(n,{{race+11+desired,times[winner]},{race+11+winner,times[desired]},{race+17,desired}},function() local _,pp,cc,ph,b=horse_context(); assert(pp==p and cc==c and ph==3 and b==bet,'Race changed') end)
        end
        log('Single-event race winner requested before start; horse='..(desired+1)); notify('Single-event result requested; verify race normally')
    end
    function M.tick(now)
        local arm=C.horse_arm; if not arm then return end
        if now>=arm.deadline then C.horse_arm=nil; notify('Inside Track: no safe race window observed'); return end
        if now<(arm.next or 0) then return end; arm.next=now+16
        local ok,n,p,c,phase,bet=pcall(horse_context)
        if not ok then if arm.seen then C.horse_arm=nil; notify('Inside Track: race context ended') end; return end
        if p~=arm.player or c~=arm.char or bet~=C.horse-1 then C.horse_arm=nil; notify('Inside Track: bet/player changed'); return end
        arm.seen=true
        if phase==3 then C.horse_arm=nil; local good,e=pcall(horse_apply); if not good then log('Inside Track error: '..tostring(e)); notify(tostring(e)) end
        elseif phase>=4 then C.horse_arm=nil; notify('Inside Track: missed pre-race window; no writes') end
    end
    Menu.submenus(parent,{'Blackjack','Three Card Poker','Roulette','Slot machines','Lucky Wheel','Inside Track'})
    Menu.button('Blackjack','Reveal Blackjack Dealer Card',function() local msg=bj_card(); notify('Dealer card: '..msg); log('Blackjack: '..msg) end)
    Menu.button('Blackjack','Force Dealer Bust',bj_bust)
    Menu.button('Three Card Poker','Read Poker Dealer Cards',function() local t,phase,cards=poker_info(); notify('Dealer: '..cards); log('Poker | table='..t..' | stage='..phase..' | dealer='..cards) end)
    Menu.button('Three Card Poker','Request low dealer hand',poker_weak)
    local pockets={}; for i=0,36 do pockets[#pockets+1]=tostring(i) end; pockets[38]='00'
    Menu.slider('Roulette','Pocket',pockets,function(i) C.roulette=i+1 end,function()return C.roulette end)
    Menu.button('Roulette','Apply selected pocket',roulette_selected)
    Menu.button('Roulette','Force Red 18',roulette_red)
    Menu.button('Roulette','Inspect current result',function() local _,t,v=roulette(false); notify('Table '..(t+1)..' | result '..(v==37 and '00' or v)) end)
    Menu.button('Slot machines','Rig Slot Machines',function() rig_slots(6) end)
    Menu.button('Slot machines','Lose Slot Machines',function() rig_slots(0) end)
    Menu.button('Slot machines','Restore Original Reels',restore_slots)
    Menu.button('Slot machines','Clear Saved Reel Snapshot',function() C.slot_original=nil; notify('Reel snapshot cleared; no game writes') end)
    Menu.button('Slot machines','Inspect Reel Layout',function() local f,m=slot_layout(); log('Slots | machine='..m..' | verified symbols='..#f); notify('Slot layout read verified') end)
    Menu.slider('Lucky Wheel','Lucky Wheel Prize',prizes,function(i) C.prize=i+1 end,function() return C.prize end)
    Menu.button('Lucky Wheel','Apply Lucky Wheel Prize',wheel)
    Menu.slider('Inside Track','Selected horse',{'Horse 1','Horse 2','Horse 3','Horse 4','Horse 5','Horse 6'},function(i) C.horse=i+1; C.horse_arm=nil end,function() return C.horse end)
    Menu.button('Inside Track','Arm single-race result',function() local p,c=player(); C.horse_arm={player=p,char=c,deadline=A.now()+60000}; notify('Single-event result armed for 60 seconds; place matching bet') end)
    Menu.button('Inside Track','Cancel armed result',function() C.horse_arm=nil; notify('Inside Track result cancelled') end)
    Menu.button('Inside Track','Inspect single-event state',function() local n,_,_,phase,bet=horse_context(); notify('Phase '..phase..' | bet horse '..(bet+1)..' | result '..(local_int(n,race+17)+1)) end)
    Menu.button('Lucky Wheel','Inspect Wheel State',function() player(); local n='casino_lucky_wheel'; log('Wheel | spinner='..local_int(n,148)..' | prize='..local_int(n,311+14)..' | stage='..local_int(n,311+45)); notify('Wheel layout read verified') end)

    function M.run(row)
        event('ACTION BEGIN',row.title)
        local ok,err=xpcall(row.run,require('auroraui_enhanced.ui_trace').traceback)
        if not ok then event('ACTION ERROR',err); M.status=tostring(err):match('^[^\n]+'):gsub('^.-:%d+: ',''); note(M.status,'error'); return false end
        event('ACTION END',row.title)
        return true
    end
    local function own_blackjack(split)
        local n='blackjack'; local _,p=table_at(n,1807,8,4,4,false)
        local header=147+(split and 1188 or 899); assert(local_int(n,header)==32,'Unexpected player hand array')
        local b=header+1+p*9; assert(local_int(n,b)==7,'Unexpected blackjack hand capacity')
        local count=local_int(n,b+8); assert(count>=1 and count<=7,'Hand not dealt')
        local cards={}; for i=1,count do local v=local_int(n,b+i); Cards.rank(v); cards[i]=v end
        return cards
    end
    local function own_poker()
        local n='three_card_poker'; local _,p=table_at(n,780,9,2,4,false)
        local header=147+410; assert(local_int(n,header)==32,'Unexpected player poker array')
        local b=header+1+p*5; assert(local_int(n,b)==3 and local_int(n,b+1)==3,'Hand not dealt or layout unavailable')
        local cards={}; for i=1,3 do local v=local_int(n,b+1+i); Cards.rank(v); cards[i]=v end
        return cards
    end
    function M.capture(kind,split)
        event('HAND BEGIN',kind..(split and ' split' or ''))
        local ok,cards=pcall(kind=='blackjack' and own_blackjack or own_poker,split)
        if not ok then event('HAND ERROR',cards); M.status=tostring(cards):gsub('^.-:%d+: ',''); note(M.status,'warning'); return nil end
        event('HAND END',kind); M.status='Captured own dealt hand'; note(M.status,'success'); return cards
    end
     
    local script_names={'blackjack','three_card_poker','casinoroulette','casino_slots','casino_lucky_wheel','am_mp_vehicle_reward'}
    local chip_indices={262145+26643,262145+26644,262145+26645}
    M.service={}
    function M.refresh_services()
        M.service={}
        event('SERVICE BEGIN','read status')
        local ok,err=pcall(function()
            A.ready(false)
            assert(A.threads('freemode')==1,'Freemode script unavailable')
            for i,n in ipairs(script_names) do
                event('SERVICE READ',n)
                M.service[i]=A.threads(n)
            end
            for i,index in ipairs(chip_indices) do
                event('SERVICE READ','chip limit '..i)
                local v=math.tointeger(A.global_read(index)); assert(v and v>=0 and v<=2147483647,'Invalid limit field')
                M.service['limit'..i]=v
            end
        end)
        if not ok then M.service={};event('SERVICE ERROR',err);notify(tostring(err));return false end
        event('SERVICE END','read status');notify('Casino service status refreshed');return true
    end
    function M.refresh()
        event('ACCOUNT BEGIN','read stats')
        local ok,err=pcall(function()
            A.ready(false); M.balance=assert(math.tointeger(A.getstat('MPX_CASINO_CHIPS')),'Chip stat unavailable')
            M.winnings=math.tointeger(A.getstat('MPPLY_CASINO_CHIPS_WON_GD'))
            M.limit=math.tointeger(g_tunables.get_int(A.hash('VC_CASINO_CHIP_MAX_WIN_DAILY')))
        end)
        if not ok then event('ACCOUNT ERROR',err); M.balance=nil; M.winnings=nil; M.limit=nil; M.status=tostring(err):gsub('^.-:%d+: ',''); note(M.status,'warning') else event('ACCOUNT END','read stats'); M.status='Casino stats refreshed'; note(M.status,'success') end
    end
    function M.shutdown()
        C.horse_arm=nil
        if C.slot_original then local ok,e=pcall(restore_slots); if not ok then log('Slot restore skipped: '..tostring(e)) end; C.slot_original=nil end
    end
    return M
end
