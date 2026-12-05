 
 
 
 
 
local T=require('auroraui_enhanced.heists.casino_loot_trace')
return function(A,log)
    local h={enabled=true};local R=1973728;local P=1978125;local B=1973762
    local disguise=require("auroraui_enhanced.heists.casino_disguise")(A,log)
    local function read(i)return T.read(A.global_read,i) end
    local function stat(n)return T.read(A.getstat,'MPX_'..n) end
    local function valid(v,lo,hi)return type(v)=='number' and v>=lo and v<=hi end
    local function emit(tag,msg)log('CASINO SETTINGS HOLD '..tag,msg)end
    local function wait(msg)if h.last~=msg then h.last=msg;emit('WAIT',msg)end end
    local function pid()
        local fn=A.binding('PLAYER','PLAYER_ID',PLAYER and PLAYER.PLAYER_ID,true)
        return fn and T.read(fn)
    end
    local direct={
        {0,4,'H3OPT_APPROACH',1,3,'approach'},
        {4,8,'H3OPT_DISRUPTSHIP',0,3,'guard disruption'},
        {13,10,'H3OPT_CREWWEAP',1,5,'gunman'},
        {14,11,'H3OPT_WEAPS',0,1,'weapon loadout'},
        {15,12,'H3OPT_CREWDRIVER',1,5,'driver'},
        {16,13,'H3OPT_VEHS',0,3,'getaway vehicle'},
        {17,14,'H3OPT_CREWHACKER',1,5,'hacker'},
        {18,15,'H3OPT_KEYLEVELS',0,2,'security passes'},
        {21,16,'H3OPT_MASKS',0,12,'masks'},
    }
    local function name(n)for _,f in ipairs(direct) do if f[1]==n then return f[6] end end;return ({[2]='cameras',[3]='patrol routes',[5]='gear',[6]='equipment',[7]='drills',[8]='buyer',[10]='decoy',[11]='clean vehicle',[12]='additional prep',[19]='entrance',[20]='exit',[22]='entry disguise',[23]='exit disguise',[24]='infiltration prep',[25]='access point flags',[26]='approach equipment',[27]='hard mode'})[n] or tostring(n)end
    function h.stop(reason)
        local ok,err=pcall(disguise.stop,reason);if not ok then log('CASINO DISGUISE ERROR',tostring(err)) end
        if h.plan then emit('STOP',reason) end
        h.plan=nil;h.next=0;h.last=nil;h.stage=nil;h.alert=nil;h.flags=nil;h.observe_next=0
    end
    function h.capture()
        h.stop('new planning selection')
        if not h.enabled then return end
        local player,slot=pid(),T.read(A.getstat,'MPPLY_LAST_MP_CHAR')
        local approach,target=stat('H3OPT_APPROACH'),stat('H3OPT_TARGET')
        if not valid(player,0,31) or not valid(slot,0,1) or not valid(approach,1,3) or not valid(target,0,3) then return end
        local p={player=player,slot=slot,approach=approach,target=target,row={},runtime={},locked=false}
        for _,f in ipairs(direct) do
            local v=stat(f[3]);if valid(v,f[4],f[5]) and stat(f[3])==v then p.row[f[2]]=v;p.runtime[f[1]]=v end
        end
        if p.runtime[0]~=approach then return end
         
        local hard=stat('H3_HARD_APPROACH');if valid(hard,0,3) and stat('H3_HARD_APPROACH')==hard then p.row[6]=hard;p.runtime[27]=hard==approach and 1 or 0 end
        h.plan=p;h.next=0
        emit('CAPTURE',('approach=%d target=%s player=%d slot=%d'):format(approach,T.name(target),player,slot))
    end
    local function same_player(p)
        return A.online() and pid()==p.player and T.read(A.getstat,'MPPLY_LAST_MP_CHAR')==p.slot
    end
    local function source_row(p)return P+1+p.player*68+18 end
    local function confirmed(v,i)return v~=nil and read(i)==v end
    local function describe(p)
        local out={};for i=0,27 do if p.runtime[i]~=nil then out[#out+1]=name(i)..'='..p.runtime[i] end end
        return table.concat(out,', ')
    end
    local function route(p,entry,exit,entrance,exit_route,buyer)
        local a=p.approach
        if a==2 then
            if valid(entry,1,4) then
                p.runtime[22]=entry;p.row[20]=entry
                 
                local expected=({1,2,9,0})[entry]
                if entrance==expected or not valid(entrance,0,10) or entrance==0 then p.runtime[19]=expected;p.row[18]=expected end
            end
            if valid(exit,5,8) then p.runtime[23]=exit;p.row[21]=exit end
        else
            p.runtime[22]=0;p.runtime[23]=5
            if valid(entrance,0,10) and (a==1 and entrance>=1 and entrance<=8 or a==3 and entrance~=9) then p.runtime[19]=entrance;p.row[18]=entrance end
        end
        if valid(exit_route,0,8) and (a==3 or exit_route~=0) then p.runtime[20]=exit_route;p.row[19]=exit_route end
        if valid(buyer,0,8) then p.runtime[8]=buyer;p.row[17]=buyer end
    end
    function h.observe(now)
        if now and now<(h.observe_next or 0) then return end
        if now then h.observe_next=now+250 end
        local p=h.plan;if not h.enabled or not p or p.locked or not same_player(p) then return end
        if read(P)~=32 or stat('H3OPT_APPROACH')~=p.approach or stat('H3OPT_TARGET')~=p.target then return end
        local r=source_row(p)
        local owner=read(B+4356)
        local board=T.read(A.threads,'gb_casino_heist_planning')==1 and owner==p.player
         
         
        local route_coherent=read(r+4)==p.approach and read(r+7)==p.target
        local coherent=route_coherent
        for _,f in ipairs(direct) do if p.row[f[2]]~=nil and read(r+f[2])~=p.row[f[2]] then coherent=false end end
        if coherent and not p.preps then
            local bits,access,cameras,prep=read(r),read(r+2),read(r+22),read(r+9)
            if confirmed(bits,r) and confirmed(access,r+2) and confirmed(cameras,r+22) and valid(prep,0,3) and confirmed(prep,r+9) then
                local function bit(v,n)return (v>>n)&1 end
                local mask=(1<<1)|(1<<3)|(1<<4)|(1<<5)|(1<<6)|(1<<7)|(1<<9)|(1<<20)
                p.bitset=bits&mask;p.bitmask=mask;p.access=access&2047;p.cameras=cameras&(1<<22)
                p.runtime[2]=bit(cameras,22);p.runtime[3]=bit(bits,1);p.runtime[5]=bit(bits,3);p.runtime[6]=bit(bits,4);p.runtime[7]=bit(bits,5)
                p.runtime[10]=bit(bits,6);p.runtime[11]=bit(bits,7);p.runtime[12]=prep;p.row[9]=prep;p.runtime[24]=bit(bits,9);p.runtime[25]=p.access
                if p.approach==1 then p.runtime[26]=bit(bits,3) elseif p.approach==3 then p.runtime[26]=bit(bits,20) end
                p.preps=true
            end
        end
        local committed=false
        if board then
            local q=B+1497
             
            local e,x,n,o,b=read(q+1025),read(q+1026),read(q+1022),read(q+1023),read(q+1024)
            if e~=nil and x~=nil and n~=nil and o~=nil and b~=nil and e==read(q+1020) and x==read(q+1021) and n==read(q+1017) and o==read(q+1018) and b==read(q+1019) and valid(b,0,8) and valid(o,0,8) and (p.approach==3 or o~=0) and valid(n,0,10) and (p.approach~=2 or valid(e,1,4) and valid(x,5,8) and n==({1,2,9,0})[e]) then
                route(p,e,x,n,o,b);committed=true
            end
        end
        if route_coherent and not committed then
            local e,x,n,o,b=read(r+20),read(r+21),read(r+18),read(r+19),read(r+17)
            if confirmed(e,r+20) and confirmed(x,r+21) and confirmed(n,r+18) and confirmed(o,r+19) and confirmed(b,r+17) then
                 
                 
                if board or p.runtime[19]==nil or p.runtime[20]==nil or p.runtime[22]==nil or p.runtime[23]==nil then
                    local prior={};for _,i in ipairs({8,19,20,22,23})do prior[i]=p.runtime[i] end
                    route(p,e,x,n,o,b)
                    if not board then
                        local reverse={[8]=17,[19]=18,[20]=19,[22]=20,[23]=21}
                        for i,v in pairs(prior) do p.runtime[i]=v;p.row[reverse[i]]=v end
                    end
                end
            end
        end
        local msg=describe(p);if msg~=p.detail then p.detail=msg;emit('SNAPSHOT',msg)end
    end
    local function write(i,wanted,label,mask)
        local old=read(i);if old==nil then error(label..' unreadable') end
        if mask then wanted=(old&(~mask))|(wanted&mask) end
        if old==wanted then return end
        A.global_write(i,wanted);assert(read(i)==wanted,label..' readback mismatch')
        emit('VERIFIED',('%s %d -> %d'):format(label,old,wanted))
    end
    local function read_flags()
        local hash=A.hash('fm_mission_controller')
        if T.read(A.local_read,hash,25170)~=4 then return nil end
        local words={};for i=0,3 do words[i]=T.read(A.local_read,hash,25171+i) end
        return words
    end
    local function choices(words,lo,hi)
        if not words then return '?' end
        local values={};for n=lo,hi do local word=words[math.floor(n/31)];if word==nil then return '?' end;if ((word>>(n%31))&1)==1 then values[#values+1]=n end end
        return #values>0 and table.concat(values,'+') or 'unset'
    end
    function h.tick(s,active,id,now)
        local p=h.plan;if not h.enabled or not p or not s.enabled or s.group~=p.approach then return end
        local stage=tostring(id)..':'..tostring(active)
        if now<(h.next or 0) and h.stage==stage then return end
        h.stage=stage;h.next=now+100
        local ctx=T.context(A);if not ctx or ctx.root~=id or ctx.controller~=(active~=nil) then return end
        if not same_player(p) then wait('session or character unavailable');return end
        local saved,loot=stat('H3OPT_APPROACH'),stat('H3OPT_TARGET')
        if active and ctx.phase and ctx.phase>=12 then return end
        if saved~=p.approach or loot~=p.target then wait('saved selection changed/unavailable');return end
        if read(4718592+3772)~=1 or read(4718592+3773)~=1 then return end
        local words
        if active then
            if active~='fm_mission_controller' or A.host(active)~=true then return end
            local initial=T.read(A.local_read,A.hash(active),20412+1777)
            if not valid(initial,0,1) or not valid(ctx.phase,0,11) then return end
            if not p.locked then
                local old=s.casino_plan
                if old and old.approach==p.approach then
                     
                    local prior={};for _,i in ipairs({8,19,20,22,23})do prior[i]=p.runtime[i] end
                    route(p,old.entry,old.exit,old.entrance,old.exit_route,nil)
                    local reverse={[8]=17,[19]=18,[20]=19,[22]=20,[23]=21}
                    for i,v in pairs(prior) do p.runtime[i]=v;p.row[reverse[i]]=v end
                end
                p.locked=true;emit('LOCK',describe(p))
            end
            words=read_flags()
            local signature=('root=%u phase=%s approachFlags=%s entryFlags=%s exitDisguiseFlags=%s entranceFlags=%s exitFlags=%s'):format(id,tostring(ctx.phase),choices(words,82,84),choices(words,22,25),choices(words,48,50),choices(words,62,72),choices(words,73,81))
            if h.flags~=signature then h.flags=signature;emit('CONTROLLER',signature)end
            local alarm=read(4718592+36)
            local detection=T.read(A.local_read,A.hash(active),20412+2)
            if alarm~=nil and detection~=nil then
                local config=alarm&((1<<9)|(1<<11));local detected=(detection>>24)&15
                local key=tostring(id)..':'..config..':'..detected
                if h.alert~=key then
                    h.alert=key
                    local hash=A.hash(active)
                    local objective=T.read(A.local_read,hash,29326+1)
                    local state=T.read(A.local_read,hash,20412+1689+1)
                    local npc=T.read(A.local_read,hash,20412+1699+1)
                    emit('ALARM',('root=%u phase=%d alarmConfig=%d detectionBits24-27=%d team0Objective=%s team0AlertState=%s detectorNPC=%s'):format(id,ctx.phase,config,detected,T.raw(objective),T.raw(state),T.raw(npc)))
                end
            end
        else
            if T.read(A.threads,'fm_mission_controller')~=0 or T.read(A.threads,'fm_mission_controller_2020')~=0 or T.read(A.threads,'fm_mission_controller_v3')~=0 then return end
            local owner=read(B+4356);local launcher=T.read(A.local_read,A.hash('fmmc_launcher'),17871+2280)
            if (owner==-1 and launcher or owner)~=p.player or read(P)~=32 then wait('launcher source unavailable');return end
            if not p.locked then h.observe(now) end
            local r=source_row(p)
            for i=4,21 do if p.row[i]~=nil then write(r+i,p.row[i],'source '..i) end end
            if p.preps then
                write(r,p.bitset,'source prep bits',p.bitmask);write(r+2,p.access,'source access flags',2047);write(r+22,p.cameras,'source camera flag',1<<22)
            end
        end
         
         
        local mismatch=false
        if active and ctx.phase>=9 then
            local approach=choices(words,82,84)
            mismatch=approach~='?' and approach~=tostring(81+p.approach)
            if mismatch then wait('controller approach flags do not match captured plan; no late metadata rewrite');return end
        end
        for i=0,27 do if p.runtime[i]~=nil then write(R+i,p.runtime[i],'runtime '..name(i),i==25 and 2047 or nil) end end
        disguise.tick(p,ctx,now)
        if h.last~='holding '..stage then h.last='holding '..stage;emit('ACTIVE',('root=%u %s'):format(id,describe(p)))end
    end
    return h
end
