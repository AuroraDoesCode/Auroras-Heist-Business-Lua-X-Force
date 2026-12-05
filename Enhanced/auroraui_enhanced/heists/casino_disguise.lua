 
 
local T=require('auroraui_enhanced.heists.casino_loot_trace')
local Registry=require('auroraui_enhanced.native_registry')
return function(A,log)
    local h={}
    local G=2686124; local F=4718592; local C='fm_mission_controller'
    local ranges={{1585,1590},{1595,1600},{1579,1584},{1591,1594}}
    local outfit_families={[48]={1530,1535},[51]={1548,1553},[58]={1489,1494},[61]={1507,1512}}
    local initial_slots={[1]=0,[2]=6,[3]=13}
    local function read(i)return T.read(A.global_read,i) end
    local function lr(i)return T.read(A.local_read,A.hash(C),i) end
    local function emit(tag,msg)log('CASINO DISGUISE '..tag,msg)end
    local function wait(msg)if h.wait~=msg then h.wait=msg;emit('WAIT',msg)end end
    local function call(ns,n,...)
        local wrapper=_G[ns] and _G[ns][n]
        local ok,fn=pcall(A.binding,ns,n,wrapper,true)
        if ok and type(fn)=='function' then local good,v=pcall(fn,...);if good and v~=nil then return v end end
        local key=ns..'.'..n
        if Registry.has(key) then local good,v=pcall(Registry.call,key,...);if good then return v end end
    end
    local function num(v) return type(v)=='number' and math.tointeger(v)~=nil end
    local function missing(v)return v==0 or v==-1 or v==-2 end
    local function inside(v,r)return num(v) and v>=r[1] and v<=r[2] end
    local function raw(v)return T.raw(v)end
    local function unchanged(ctx)
        local q=T.context(A)
        return q and q.root==ctx.root and q.controller==ctx.controller and q.phase==ctx.phase
    end
    function h.stop(reason)
         
        local e=h.pending
        if e and not h.entered and A.online() and T.read(A.threads,C)==0 then
            local q=T.context(A)
            local live=read(F+139431)
            if q and not q.controller and q.root==e.root and live and (live&0xffffffff)==e.root and call('PLAYER','PLAYER_ID')==e.player and read(e.index)==e.value then
                A.global_write(e.index,e.old)
                if read(e.index)==e.old then emit('RESTORED',reason) else emit('ERROR','cancel restoration readback mismatch') end
            end
        end
        h.pending=nil;h.entered=false;h.last=nil;h.wait=nil;h.failed=false;h.next=0;h.appearance_next=0;h.appearance_last=nil
    end
    local function update(p,ctx,now)
        local group,r
        if p.approach==1 then
            local gear=p.runtime[5]; if gear==nil then gear=read(1973728+5) end
            if gear~=0 and gear~=1 then return end
            group=gear==1 and 51 or 48;r=outfit_families[group]
        elseif p.approach==2 then
            r=ranges[p.runtime[22]];if not r then return end
            group=53+p.runtime[22]
        elseif p.approach==3 then
            local gear=p.runtime[26];if gear==nil then gear=read(1973728+26) end
            if gear~=0 and gear~=1 then return end
            group=gear==1 and 61 or 58;r=outfit_families[group]
        else return end
        if now<(h.next or 0) then return end;h.next=now+100
        if ctx.controller then h.entered=true end
        if not A.online() or call('NETWORK','NETWORK_GET_NUM_CONNECTED_PLAYERS')~=1 or call('PLAYER','PLAYER_ID')~=p.player then wait('solo player not verified');return end
        if read(F+3772)~=1 or read(F+3773)~=1 then wait('single team not verified');return end
        if read(G+6523)~=4 then wait('outfit array header not initialized');return end
        local root=read(F+139431)
        if not root or (root&0xffffffff)~=ctx.root then wait('live root not synchronized');return end
        local initial=read(262145+6060+initial_slots[p.approach])
        local is_initial=initial and (initial&0xffffffff)==ctx.root
        local phase=ctx.phase
        local team=read(1845347+1+p.player*884+97+28)
        if team~=0 then wait('occupied team not verified');return end
        h.wait=nil
        local index=G+6523+1
        local selected=read(index)
        local preview=2682482+1+p.player*13
        local preview_group,preview_outfit=read(preview+4),read(preview+5)
        local continuation=read(2685155+46+4)
        local carry=read(G+6886+11)
        local participant,applied,outfit_local,objective,alarm
        if ctx.controller then
            if A.host(C)~=true then return end
            h.entered=true
            local a,b=lr(3284),lr(3285)
            if num(a) and a>=0 and a<32 and a==b and lr(32785)==32 and lr(32785+1+a*294+1)==0 then
                participant=a;applied=lr(32785+1+a*294+149)
            end
            outfit_local=lr(16954+1);objective=lr(29326+1)
            local flags=lr(20412+2);alarm=flags and ((flags>>24)&15)
        end
        local signature=('root=%u phase=%s approach=%d group=%d expected=%d-%d previewGroup=%s previewOutfit=%s teamOutfit=%s carriedOutfit=%s participant=%s registeredOutfit=%s localOutfit=%s objective=%s alert=%s continuation=%s'):format(ctx.root,raw(phase),p.approach,group,r[1],r[2],raw(preview_group),raw(preview_outfit),raw(selected),raw(carry),raw(participant),raw(applied),raw(outfit_local),raw(objective),raw(alarm),raw(continuation))
        if signature~=h.last then h.last=signature;emit('TRACE',signature) end
         
         
        if ctx.controller and phase==9 and now>=(h.appearance_next or 0) then
            h.appearance_next=now+1000
            local ped=call('PLAYER','PLAYER_PED_ID')
            if num(ped) and ped>0 then
                local values={}
                for _,comp in ipairs({3,4,6,8,11}) do
                    local drawable=call('PED','GET_PED_DRAWABLE_VARIATION',ped,comp)
                    local texture=call('PED','GET_PED_TEXTURE_VARIATION',ped,comp)
                    values[#values+1]=comp..':'..raw(drawable)..'/'..raw(texture)
                end
                local appearance=('root=%u ped=%d registered=%s components=%s'):format(ctx.root,ped,raw(applied),table.concat(values,','))
                if appearance~=h.appearance_last then h.appearance_last=appearance;emit('APPEARANCE',appearance) end
            end
        end
         
         
        if not is_initial or continuation==nil or (continuation&1)~=0 or (ctx.controller and phase~=0) then return end
        if ctx.controller then
            local n=lr(20412+1777)
            if n~=0 and n~=1 then return end
            if lr(25170)~=4 then return end
            local entryword,approachword=lr(25171),lr(25173)
            if not entryword or not approachword then return end
            local entries=(entryword>>22)&15
            local approaches=(approachword>>20)&7
            if approaches~=0 and approaches~=(1<<(p.approach-1)) then return end
            if p.approach==2 and entries~=0 and entries~=(1<<(p.runtime[22]-1)) then return end
        end
        if not missing(selected) or not unchanged(ctx) then return end
        if ctx.controller and num(applied) and not missing(applied) then return end
         
         
        local wanted=preview_group==group and inside(preview_outfit,r) and preview_outfit or r[1]
        if not h.pending then h.pending={index=index,root=ctx.root,old=selected,value=wanted,player=p.player} end
        h.pending.value=wanted
        A.global_write(index,wanted)
        assert(read(index)==wanted,'initial outfit readback mismatch')
        emit('VERIFIED',('root=%u phase=%s teamOutfit=%d -> %d'):format(ctx.root,raw(phase),selected,wanted))
    end
    function h.tick(p,ctx,now)
        if h.failed then return end
        local ok,err=pcall(update,p,ctx,now)
        if not ok then h.failed=true;emit('ERROR',tostring(err)..' | settings/loot hold unaffected') end
    end
    return h
end
