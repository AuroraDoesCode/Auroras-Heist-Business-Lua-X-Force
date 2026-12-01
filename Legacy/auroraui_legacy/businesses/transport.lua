-- AuroraUI Legacy business module; private business context.
return function(_ENV)
-- Legacy automation: SSV2 2.0.4 Legacy definitions, not Enhanced addresses.
-- Jobs are bound to a character and local player; invalid live readings never authorize writes.
jobs,job_context={},nil
cfg={threshold=20,production=5,supply=60,cargo=300,full_notice=false}
full_seen={}
mct={status='Ready'}
function invoke(hash,ret,...)
    g_native.start()
    for i=1,select('#',...) do
        local v=select(i,...)
        if type(v)=='string' then g_native.push_string(v)
        elseif type(v)=='boolean' then g_native.push_bool(v)
        else if v>0x7fffffff then v=v-0x100000000 end; g_native.push_int(v) end
    end
    return g_native[ret](hash)
end
function active_script(n)
    return read(invoke,0x2C83A9DA6BFFC4F9,'call_int',g_util.joaat(n))
end
context=function()
    assert(yes(read(NETWORK.IS_SESSION_STARTED)),'Online session required')
    for _,hash in ipairs({0x68049AEFF83D8F0A,0xD9D2CFFF49FAB35F,0x05095437424397FA}) do
        local v=read(invoke,hash,'call_bool')
        assert(v==false or v==0,'Freemode unavailable or transitioning')
    end
    local char=stat('MPPLY_LAST_MP_CHAR'); local pid=read(PLAYER.PLAYER_ID)
    assert((char==0 or char==1) and integer(pid) and pid<32,'Player context unavailable')
    return char,pid
end
function global(i) local v=SCRIPT.GET_GLOBAL_I(i); assert(type(v)=='number' and math.tointeger(v),'Global read unavailable'); return v end
function write_global(i,v) assert(SCRIPT.SET_GLOBAL_I(i,v)~=false,'Global write rejected') end
function write_stat(char,key,value)
    assert(STATS.STAT_SET_INT(g_util.joaat('MP'..char..'_'..key),value,true)~=false,'Stat write rejected')
end
function base(pid) return 1845298+1+pid*881+260 end
function find(name) for _,d in ipairs(M.entries) do if d.name==name then return d end end end
end
