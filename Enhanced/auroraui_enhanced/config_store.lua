local M={}
local schema={
 appearance={quality={2,1,2,true},theme={1,1,6,true},sprites={true},animations={true},show_banner={true},notifications={true},hide_game_hud={true}},
 preferences={page={1,1,12,true},open_key={0x76,0x75,0x78,true}},
 window={dx={0,-1,1},dy={0,-1,1},size={2,1,3,true}}
}
local function validate(v,rule)
 if type(rule[1])=='boolean' then return type(v)=='boolean' end
 return type(v)=='number' and v==v and v>=rule[2] and v<=rule[3] and (not rule[4] or v%1==0)
end
local function encode(group,state)
 local lines={'AURORA_UI_CONFIG_V1'}
 local keys={}; for k in pairs(schema[group]) do keys[#keys+1]=k end; table.sort(keys)
 for _,k in ipairs(keys) do
  local v=state[k]; assert(validate(v,schema[group][k]),'Invalid setting: '..k)
  lines[#lines+1]=k..'='..(type(v)=='number' and string.format('%.6f',v) or tostring(v))
 end
 return table.concat(lines,'\n')..'\n'
end
local function decode(group,data)
 assert(#data<=4096,'Config too large')
 local out={}; local count=0
 for line in data:gmatch('[^\r\n]+') do
  count=count+1
  if count==1 then assert(line=='AURORA_UI_CONFIG_V1','Invalid config header')
  else
   local k,v=line:match('^([a-z_]+)=([^=]+)$'); local rule=schema[group][k]
   assert(rule and out[k]==nil,'Unknown or duplicate setting')
   if type(rule[1])=='boolean' then assert(v=='true' or v=='false','Invalid boolean'); v=v=='true' else v=tonumber(v) end
   assert(validate(v,rule),'Invalid setting: '..k); out[k]=v
  end
 end
 assert(count>0,'Empty config')
 for k in pairs(schema[group]) do
  if (k=='notifications' or k=='hide_game_hud') and out[k]==nil then out[k]=true end
  if k=='open_key' and out[k]==nil then out[k]=0x76 end
  assert(out[k]~=nil,'Missing setting: '..k)
 end
 return out
end
local function remove(p)
 local ok,e,c=os.remove(p); if ok or c==2 then return true end; return nil,e
end
local function read(p,group)
 local f,e,c=io.open(p,'rb'); if not f then return nil,e,c end
 local data=f:read(4097); f:close(); if not data then return nil,'Empty config' end
 local ok,v=pcall(decode,group,data); if ok then return v end; return nil,v
end
local function write(p,data)
 local tmp,bak=p..'.tmp',p..'.bak'
 local f,e=io.open(tmp,'wb'); if not f then return nil,e end
 local ok,we=f:write(data); local closed,ce=f:close()
 if not ok or not closed then remove(tmp); return nil,we or ce end
 local old,re,code=io.open(p,'rb')
 if old then
  old:close(); local clear,err=remove(bak); if not clear then remove(tmp); return nil,err end
  local moved,err=os.rename(p,bak); if not moved then remove(tmp); return nil,err end
 elseif code~=2 then remove(tmp); return nil,re end
 local committed,err=os.rename(tmp,p)
 if not committed then if old then os.rename(bak,p) end; remove(tmp); return nil,err end
 remove(bak); return true
end
function M.new(root)
 local cache={}; local attempted={}; local obj={}
 function obj.load(state)
  local issues={}
  for group,rules in pairs(schema) do
   local p=root..'/'..group..'.txt'; local values,e,c=read(p,group)
   if not values then
    local backup=read(p..'.bak',group); if backup then values=backup elseif c~=2 then issues[#issues+1]=group..': '..tostring(e) end
   end
   for k,rule in pairs(rules) do if values then state[k]=values[k] else state[k]=rule[1] end end
   if values then cache[group]=encode(group,state) end
  end
  return issues
 end
 function obj.backup(state)
  local data={};for group in pairs(schema)do data[#data+1]=group..'\n'..encode(group,state)end
  local IO=require('auroraui_enhanced.profile_io');IO.write(root..'/ui_backup.txt',table.concat(data,'---\n'))
 end
 function obj.restore(state)
  local IO=require('auroraui_enhanced.profile_io');local raw=assert(IO.read(root..'/ui_backup.txt'),'No UI backup');local next_state={};local seen={}
  for section in (raw..'---\n'):gmatch('(.-)---\n')do local group,body=section:match('^([^\n]+)\n(.*)$');assert(schema[group] and not seen[group],'Invalid backup section');seen[group]=true;for k,v in pairs(decode(group,body))do next_state[k]=v end end
  for group in pairs(schema)do assert(seen[group],'Missing backup section')end
  for k,v in pairs(next_state)do state[k]=v end
  return obj.save(state,true)
 end
 function obj.save(state,force)
  local issues={}
  for group in pairs(schema) do
   local data=encode(group,state)
   if data~=cache[group] and (force or attempted[group]~=data) then
    attempted[group]=data
    local ok,e=write(root..'/'..group..'.txt',data)
    if ok then cache[group]=data else issues[#issues+1]=group..': '..tostring(e) end
   end
  end
  return issues
 end
 return obj
end
return M
