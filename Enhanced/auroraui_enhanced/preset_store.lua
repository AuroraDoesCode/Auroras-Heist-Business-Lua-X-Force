 
local M={}
local allowed_flags={'Solo Launch','Bonus preview','Payout preview','Auto'}
function M.valid_name(v) return type(v)=='string' and #v>=1 and #v<=24 and v:match('^[A-Za-z0-9][A-Za-z0-9 _%-]*$')~=nil and v:sub(-1)~=' ' end
function M.new(root,h)
    assert(h.id:match('^[a-z][a-z0-9_]*$'),'Invalid preset folder ID')
    local dir=root..'/'..h.id
    local function path(slot)
        assert(type(slot)=='number' and slot%1==0 and slot>=1 and slot<=8,'Invalid preset slot')
        return dir..'/slot_'..slot..'.txt'
    end
    local function schema()
        local entries={}
        local function add(key,get,set,lo,hi,default) entries[#entries+1]={key=key,get=get,set=set,lo=lo,hi=hi,default=default} end
        add('choice',function(s) return s.choice end,function(s,v) s.choice=v end,1,h.choices and #h.choices or 1)
        add('distribution',function(s) return s.preset end,function(s,v) s.preset=v end,1,3)
        for i=1,h.player_slots do
            add('cut.'..i,function(s) return s.cuts[i] end,function(s,v) s.cuts[i]=v end,0,h.cut_max or 100)
            add('selected.'..i,function(s) return s.selected[i] and 1 or 0 end,function(s,v) s.selected[i]=v==1 end,0,1)
        end
        for _,flag in ipairs(allowed_flags) do
            add('flag.'..flag,function(s) return s.flags[flag] and 1 or 0 end,function(s,v) s.flags[flag]=v==1 end,0,1)
        end
        for _,f in ipairs(h.fields) do
            local key=f.key
            add('field.'..key,function(s) return s.fields[key] end,function(s,v) s.fields[key]=v end,1,#f.items,f.optional and h.field_defaults[key] or nil)
        end
        return entries
    end
    local function valid(v,e) return type(v)=='number' and v%1==0 and v>=e.lo and v<=e.hi end
    local function encode(saved)
        local lines={'AURORA_PRESET_V1','helper='..h.id}
        if saved.name then assert(M.valid_name(saved.name),'Invalid preset name'); lines[#lines+1]='name='..saved.name end
        for _,e in ipairs(schema()) do
            local v=e.get(saved); assert(valid(v,e),'Invalid preset value: '..e.key)
            lines[#lines+1]=e.key..'='..assert(math.tointeger(v))
        end
        return table.concat(lines,'\n')..'\n'
    end
    local function decode(data)
        local values={}; local n=0; local name
        for line in data:gmatch('[^\r\n]+') do
            n=n+1
            if n==1 then assert(line=='AURORA_PRESET_V1','Unsupported preset format')
            elseif n==2 then assert(line=='helper='..h.id,'Preset belongs to another helper')
            elseif line:sub(1,5)=='name=' then
                assert(not name and M.valid_name(line:sub(6)),'Invalid preset name'); name=line:sub(6)
            else
                local key,value=line:match('^([^=]+)=(%d+)$')
                assert(key and not values[key],'Invalid or duplicate preset entry')
                values[key]=tonumber(value)
            end
        end
        assert(n>=2,'Incomplete preset')
        local saved={cuts={},selected={},flags={},fields={},name=name}
        for _,e in ipairs(schema()) do
            local v=values[e.key]
             
            local added={casino={['field.masks']=true,['field.loadout']=true,['field.getaway']=true},kortz={['field.painting']=true},guzman={['field.hard']=true,['field.mogul']=true,['field.mules']=true,['field.insurgent']=true,['field.crate']=true,['field.armor']=true,['field.upgrade']=true}}
            if v==nil and e.default~=nil then v=e.default end
            if v==nil and added[h.id] and added[h.id][e.key] then v=1 end
            assert(valid(v,e),'Missing or invalid preset value: '..e.key)
            e.set(saved,v); values[e.key]=nil
        end
        assert(next(values)==nil,'Unknown preset entry')
        return saved
    end
    local function open_read(p)
        local f,err,code=io.open(p,'rb')
        if not f then if code==2 then return nil,nil end; return nil,err or 'Cannot open preset' end
        return f
    end
    local function read(slot)
        local p=path(slot)
        local f,err=open_read(p)
        if not f and not err then f,err=open_read(p..'.bak') end
        if not f then return nil,err end
        local data,re=f:read(8193); f:close()
        if not data then return nil,re or 'Empty preset' end
        if #data>8192 then return nil,'Preset too large' end
        local ok,saved=pcall(decode,data)
        if not ok then return nil,saved end
        return saved
    end
    local function remove_file(p)
        local ok,err,code=os.remove(p)
        if ok or code==2 then return true end
        return nil,err or 'Cannot delete preset'
    end
    local function write(slot,saved)
        local data=encode(saved); local p=path(slot); local tmp=p..'.tmp'; local bak=p..'.bak'
        local f,err=io.open(tmp,'wb'); if not f then return nil,err end
        local ok,we=f:write(data); local closed,ce=f:close()
        if not ok or not closed then remove_file(tmp); return nil,we or ce or 'Write failed' end
         
        local old,re=open_read(p)
        if re then remove_file(tmp); return nil,re end
        if old then
            old:close()
            local cleared,be=remove_file(bak); if not cleared then remove_file(tmp); return nil,be end
            local moved,me=os.rename(p,bak); if not moved then remove_file(tmp); return nil,me end
        end
        local committed,me=os.rename(tmp,p)
        if not committed then if old then os.rename(bak,p) end; remove_file(tmp); return nil,me end
        remove_file(bak)
        return true
    end
    local function remove(slot)
        local p=path(slot)
        local ok,err=remove_file(p..'.bak'); if not ok then return nil,err end
        ok,err=remove_file(p); if not ok then return nil,err end
        remove_file(p..'.tmp'); return true
    end
    return {read=read,write=write,remove=remove}
end
return M
