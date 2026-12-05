 
local M={}
local names={[0]='Cash',[1]='Gold',[2]='Artwork',[3]='Diamonds'}
function M.name(v) return names[math.tointeger(v or -1)] or 'Unavailable/unknown' end
function M.raw(v) return v==nil and '?' or tostring(v) end
function M.read(fn,...)
    local ok,v=pcall(fn,...); if ok then return math.tointeger(v) end
end
local root_index=4718592+139431
local controller='fm_mission_controller'
local function known(A,id)
    if not id or id==0 or id==0xffffffff then return false end
    for i=0,20 do local v=M.read(A.global_read,262145+6060+i); if v and (v&0xffffffff)==id then return true end end
    return false
end
function M.context(A)
    local active=M.read(A.threads,controller)==1
    if active then
        if M.read(A.threads,'fm_mission_controller_2020')~=0 or M.read(A.threads,'fm_mission_controller_v3')~=0 then return nil end
        local root=M.read(A.global_read,root_index)
        if root and known(A,root&0xffffffff) then
            return {root=root&0xffffffff,phase=M.read(A.local_read,A.hash(controller),20412),controller=true}
        end
    end
    if M.read(A.threads,'fmmc_launcher')==1 then
        local h=A.hash('fmmc_launcher'); local v=M.read(A.local_read,h,20196+34)
        if v and v>=0 and v<1518 and M.read(A.local_read,h,20196+33)==63 then
            local root=M.read(A.global_read,794989+144215+1+v*14+1)
            if root and known(A,root&0xffffffff) then return {root=root&0xffffffff,variation=v,controller=false} end
        end
    end
end
 
 
function M.launch_source(A)
    local board_owner=M.read(A.global_read,1973762+4356)
    local board_step=M.read(A.threads,'gb_casino_heist_planning')==1 and M.read(A.global_read,1973762+4358) or nil
    local launcher_player
    if M.read(A.threads,'fmmc_launcher')==1 then launcher_player=M.read(A.local_read,A.hash('fmmc_launcher'),17871+2280) end
    local function valid(n)return n and n>=0 and n<32 end
    local owner=valid(board_owner) and board_owner or (board_owner==-1 and valid(launcher_player) and launcher_player or nil)
    local target
    if owner and M.read(A.global_read,1978125)==32 then target=M.read(A.global_read,1978125+1+owner*68+18+7) end
    return ('boardOwner=%s setupStep=%s launcherPlayer=%s sourcePlayer=%s sourceTarget=%s(%s)'):format(M.raw(board_owner),M.raw(board_step),M.raw(launcher_player),M.raw(owner),M.raw(target),M.name(target))
end
function M.flags(A,c)
    if not c or not c.controller then return 'not active',nil end
    local h=A.hash(controller)
     
     
    if M.read(A.local_read,h,25170)~=4 then return 'header unavailable',nil end
    local word=M.read(A.local_read,h,25173); if not word then return 'word unavailable',nil end
    local list,first={},nil
    for n=0,3 do
        if (word&(1<<(23+n)))~=0 then list[#list+1]=M.name(n); if first==nil then first=n end end
    end
    if #list==0 then return 'unset',nil end
    return table.concat(list,'+')..(#list>1 and ' (conflict; engine first='..M.name(first)..')' or ''),first
end
local models={}
for _,suffix in ipairs({'a','b','c'}) do
    models['ch_prop_ch_cash_trolly_01'..suffix]=0
    models['ch_prop_cash_low_trolly_01'..suffix]=0
    models['ch_prop_gold_trolly_01'..suffix]=1
    models['ch_prop_diamond_trolly_01'..suffix]=3
end
for n=97,106 do models['ch_prop_vault_painting_01'..string.char(n)]=2 end
 
function M.props(A,c)
    if not c or not c.controller or c.phase~=9 then return 'not active gameplay' end
    local base=4980736+7128
    if M.read(A.global_read,base)~=32 then return 'prop table unavailable' end
    local lookup={}
    for model,n in pairs(models) do local hash=M.read(A.hash,model); if hash then lookup[hash&0xffffffff]={name=model,target=n} end end
    if next(lookup)==nil then return 'model hashes unavailable' end
    local parts,counts,linked={}, {[0]=0,[1]=0,[2]=0,[3]=0}, {[0]=0,[1]=0,[2]=0,[3]=0}
    for i=0,31 do
        local hash=M.read(A.global_read,base+1+i*668+16)
        local entry=hash and lookup[hash&0xffffffff]
        if entry then
            counts[entry.target]=counts[entry.target]+1
            local a=M.read(A.global_read,base+1+i*668+150)
            local b=M.read(A.global_read,base+1+i*668+151)
            local dependent=(a and (a&(1<<23))~=0) or (b and (b&(1<<5))~=0)
            if dependent then linked[entry.target]=linked[entry.target]+1 end
            parts[#parts+1]=i..':'..entry.name..(dependent and '[target-linked]' or '')
        end
    end
    local after=M.context(A)
    if not after or not after.controller or after.root~=c.root or after.phase~=9 then return 'identity changed during scan' end
    return ('Cash=%d Gold=%d Artwork=%d Diamonds=%d | targetLinked Cash=%d Gold=%d Artwork=%d Diamonds=%d | configuredModels=%s'):format(counts[0],counts[1],counts[2],counts[3],linked[0],linked[1],linked[2],linked[3],#parts>0 and table.concat(parts,',') or 'none observed')
end
return M
