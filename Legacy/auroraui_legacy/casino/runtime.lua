-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
-- Casino tables: adapted from Samurai's Scripts v2.0.4 (xesdoog and contributors;
-- original CasinoPacino authors gir489/spankerincrease, GPL-3.0-or-later,
-- https://www.gnu.org/licenses/) and Ultimate Menu Legacy 1.73.
-- Legacy mission sources checked separately; no Enhanced offsets are reused.
do
    local C={prize=1,slot_original=nil}
    local function player()
        local c=slot(); local p=read(PLAYER.PLAYER_ID)
        assert(math.tointeger(p) and p>=0 and p<32,'Invalid player ID')
        return p,c
    end
    local function host(n,p)
        assert(threads(n)==1,'Expected one active '..n..' thread')
        local function query()
            g_native.start(); g_native.push_string(n); g_native.push_int(-1); g_native.push_int(0)
            return g_native.call_int(0x1D6A14F1F9A736FC)
        end
        assert(read(query)==p,'Local player is not verified script host')
    end
    local function table_at(n,base,stride,offset,count,exclusive)
        local p,c=player()
        assert(local_int(n,base)==32,'Unexpected player array size')
        local t=local_int(n,base+1+p*stride+offset)
        assert(t>=0 and t<count,'Join the relevant casino table first')
        if exclusive then
            host(n,p)
            for i=0,31 do
                if i~=p then assert(local_int(n,base+1+i*stride+offset)~=t,'Another player is at this table') end
            end
        end
        return t,p,c
    end
    local function put(n,i,v)
        assert(threads(n)==1,'Casino script ended or changed')
        if local_int(n,i)==v then return end
        assert(SCRIPT.SET_LOCAL_I(g_util.joaat(n),i,v)~=false,'Casino local write rejected: '..i)
        assert(local_int(n,i)==v,'Casino local readback mismatch: '..i)
    end
    local function card_name(n)
        if not math.tointeger(n) or n<1 or n>52 then return 'Not dealt' end
        local ranks={[0]='King',[1]='Ace',[11]='Jack',[12]='Queen'}
        return (ranks[n%13] or tostring(n%13))..' of '..({'Clubs','Diamonds','Hearts','Spades'})[math.floor((n-1)/13)+1]
    end
    local function bj(exclusive)
        local n='blackjack'; local t,p,c=table_at(n,1805,8,4,4,exclusive)
        local b=145+846+1+t*13
        assert(local_int(n,145+846)==4 and local_int(n,b)==11,'Unexpected blackjack dealer array')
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
        -- UM/SSV2 reference changes the dealer hand; only permit a dealt hand.
        assert(count>=2,'Wait for the dealer hand to be dealt')
        for _,f in ipairs({{1,11},{2,12},{3,13},{12,3}}) do put(n,b+f[1],f[2]) end
        log('Blackjack dealer hand write verified; table='..t)
        notice('Dealer bust requested; verify round result')
    end
    local function poker_info()
        local n='three_card_poker'; local t=table_at(n,778,9,2,4,false)
        local b=145+168+1+t*55
        assert(local_int(n,145+168)==4 and local_int(n,b+2)==52,'Unexpected poker deck layout')
        local hand=145+389+1+t*5
        local count=local_int(n,hand)
        local cards={}; if count==3 then for i=1,3 do cards[i]=card_name(local_int(n,hand+1+i)) end end
        return t,local_int(n,145+576+1+t),#cards>0 and table.concat(cards,', ') or 'Not dealt'
    end
    local function roulette(exclusive)
        local n='casinoroulette'; local t=table_at(n,153+1652,33,1,6,exclusive)
        local header=153+1357+153
        assert(local_int(n,header)==6,'Unexpected roulette result array')
        local index=header+1+t; local v=local_int(n,index)
        assert(v>=0 and v<=37,'Unexpected roulette outcome')
        return index,t,v
    end
    local function roulette_red()
        local index,t=roulette(true)
        put('casinoroulette',index,18)
        log('Roulette red 18 readback verified; table='..t)
        notice('Red 18 requested for current table; verify round result')
    end
    local function slot_layout()
        local n='casino_slots'; local p,c=player(); local machine=local_int(n,2156)
        assert(machine>=0 and machine<54,'Sit at a slot machine first')
        local flags=local_int(n,1669)
        assert((flags&1)~=0,'Sit at a slot machine first')
        assert((flags&(1<<24))==0,'Wait until the reels stop spinning')
        assert(local_int(n,1380)==3,'Unexpected reel count')
        local fields={}
        for reel=0,2 do
            local header=1381+reel*65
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
        for _,f in ipairs(fields) do put(n,f[1],value) end
        C.slot_original.last=value
        log('Slots: '..#fields..' reel symbols set to '..value..'; machine='..m)
        notice('Slot reel write verified; spin normally to test')
    end
    local function restore_slots()
        local s=assert(C.slot_original,'No saved reel snapshot')
        local fields,m,p,c=slot_layout()
        assert(m==s.machine and p==s.player and c==s.char,'Original slot context no longer active')
        assert(s.last~=nil,'No completed reel write')
        for _,f in ipairs(fields) do assert(f[2]==s.last,'Reels changed since last write; refusing restore') end
        for _,f in ipairs(s.fields) do put('casino_slots',f[1],f[2]) end
        C.slot_original=nil; notice('Original reel symbols restored')
    end
    local prizes={'Vehicle','Mystery','Cash','Chips','RP','Discount','Clothing','Random'}
    local prize_ids={18,11,19,15,17,4,8}
    local function wheel()
        local n='casino_lucky_wheel'; local p=player(); local spinner=local_int(n,146)
        assert(spinner==p,'Start your own Lucky Wheel spin first')
        local phase=local_int(n,309+45)
        assert(phase==9 or phase==10,'Wait until your wheel is spinning')
        local id=assert(prize_ids[C.prize==8 and math.random(1,7) or C.prize],'Invalid prize selection')
        put(n,309+14,id); put(n,309+45,11)
        log('Lucky Wheel prize '..id..' requested')
        notice('Wheel prize requested; verify reward')
    end
    function P.casino_tables()
        return {
            child('Blackjack',function()
                local ok,card=pcall(bj_card)
                return {info('Dealer card',ok and card or 'Not dealt'),info('Script threads',thread_info('blackjack')),
                    safe_action('Reveal Blackjack Dealer Card',function() local msg=bj_card(); notice('Dealer card: '..msg); log('Blackjack: '..msg) end),
                    safe_action('Force Dealer Bust',bj_bust),info('Scope','Current table, verified host, no other players')}
            end),
            child('Three Card Poker',function()
                local ok,t,phase,cards=pcall(poker_info)
                return {info('Table',ok and t or '--'),info('Round state',ok and phase or '--'),info('Dealer cards',ok and cards or 'Not dealt'),
                    safe_action('Log poker table diagnostics',function() local table_id,stage,hand=poker_info(); log('Poker | table='..table_id..' | stage='..stage..' | dealer='..hand); notice('Poker layout read verified') end),
                    info('Royal flush / dealer bad beat','Unavailable: reference shadow-hand layout mismatch')}
            end),
            child('Roulette',function()
                local ok,_,t=pcall(roulette,false)
                return {info('Table',ok and t or '--'),info('Script threads',thread_info('casinoroulette')),
                    safe_action('Force Red 18',roulette_red),info('Scope','Current table only; verified host')}
            end),
            child('Slot machines',function()
                return {info('Script threads',thread_info('casino_slots')),
                    safe_action('Rig Slot Machines',function() rig_slots(6) end),
                    safe_action('Lose Slot Machines',function() rig_slots(0) end),
                    safe_action('Restore Original Reels',restore_slots),
                    safe_action('Clear Saved Reel Snapshot',function() C.slot_original=nil; notice('Reel snapshot cleared; no game writes') end),
                    safe_action('Log reel layout diagnostics',function() local f,m=slot_layout(); log('Slots | machine='..m..' | verified symbols='..#f); notice('Slot layout read verified') end),
                    info('Scope','Seated, idle machine only; no autoplay')}
            end),
            child('Lucky Wheel',function()
                return {info('Script threads',thread_info('casino_lucky_wheel')),
                    feature.named('Prize',C.prize,1,#prizes,function(v) C.prize=v end,function(v) return prizes[v] end),
                    safe_action('Apply Lucky Wheel Prize',wheel),
                    safe_action('Log Lucky Wheel diagnostics',function() player(); local n='casino_lucky_wheel'; log('Wheel | spinner='..local_int(n,146)..' | prize='..local_int(n,309+14)..' | stage='..local_int(n,309+45)); notice('Wheel layout read verified') end),
                    info('Scope','Your own active spin only')}
            end)
        }
    end
end
function P.casino()
    local n=peek('CASINO_CHIPS'); local w=peek('MPPLY_CASINO_CHIPS_WON_GD'); local limit=read(g_tunables.get_int,g_util.joaat('VC_CASINO_CHIP_MAX_WIN_DAILY'))
    return {info('Chip balance',n),info('Daily chips won',w),info('Daily win limit',limit),safe_action('Teleport to Casino',function() tp(924.638,46.6918,81.1063,false) end),child('Casino diagnostics',function() return report({'CASINO_CHIPS','MPPLY_CASINO_CHIPS_WON_GD','MPPLY_CASINO_CHIPS_WONTIM','MPPLY_CASINO_CHIPS_PUR_GD'}) end),child('Table script status',function() local a={}; for _,k in ipairs({'three_card_poker','blackjack','casinoroulette','casino_slots','casino_lucky_wheel'}) do a[#a+1]=info(k,thread_info(k)) end; return a end),child('Table controls and diagnostics',P.casino_tables),info('Table controls','Legacy references; runtime testing required')}
end
end
