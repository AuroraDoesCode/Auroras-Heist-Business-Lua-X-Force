 
local M={}
local clothing=require('auroraui_enhanced.player.clothing_data')
local tattoos=require('auroraui_enhanced.player.tattoo_data')
local components={[2]='hair',[3]='torsos',[4]='legs',[6]='shoes',[7]='accessories',[8]='undershirts',[11]='tops'}
local props={[0]='hats',[1]='glasses',[2]='ears',[6]='watches',[7]='bracelets'}
function M.sex(model)
 if type(model)~='number' then return nil end
 model=model&0xffffffff
 if model==0x705E61F2 then return 'male' end
 if model==0x9C9EFFD8 then return 'female' end
end
function M.names(model,id,prop)
 local sex=M.sex(model); if not sex then return {} end
 local kind=(prop and props or components)[id]
 if not prop and id==1 then return clothing['masks_'..sex] or {} end
 if not kind then return {} end
 return clothing[(prop and 'props_' or '')..sex..'_'..kind] or {}
end
function M.matches(text,query)
 return not query or query=='' or text:lower():find(query:lower(),1,true)~=nil
end
function M.drawables(model,id,prop,count,query)
 local names=M.names(model,id,prop); local values,labels={},{}
 for d=prop and -1 or 0,count-1 do
  local variants=names[d]; local name=variants and variants[0]; local label=d==-1 and 'None' or tostring(d)..(name and (' - '..name) or '')
  local match=M.matches(label,query)
  if not match and variants then for _,n in pairs(variants) do if M.matches(n,query) then match=true; break end end end
  if match then values[#values+1]=d; labels[#labels+1]=label end
 end
 return values,labels
end
function M.textures(model,id,prop,draw,count)
 local names=M.names(model,id,prop)[draw] or {}; local labels={}
 for t=0,count-1 do labels[#labels+1]=tostring(t)..(names[t] and (' - '..names[t]) or '') end
 return labels
end
local function tattoo_key(t,sex) return (t[2]..'__'..t[sex=='male' and 3 or 4]):lower() end
function M.tattoos(model,zone,query)
 local sex=M.sex(model); local out,labels,seen={},{},{}; if not sex then return out,labels end
 for i,t in ipairs(tattoos) do local overlay=t[sex=='male' and 3 or 4]; local key=tattoo_key(t,sex); if overlay~='' and not seen[key] and (zone==nil or zone==t[5]) and M.matches(t[1]..' '..t[2],query) then seen[key]=true; out[#out+1]=i; labels[#labels+1]=t[1]..' ['..t[2]:gsub('_overlays$','')..']' end end
 return out,labels
end
function M.tattoo(i,model)
 local t=assert(tattoos[i],'Unknown tattoo'); local sex=assert(M.sex(model),'Freemode character required'); local overlay=t[sex=='male' and 3 or 4]; assert(overlay~='','Tattoo unavailable for this model'); return t[1],t[2],overlay,t[5]
end
function M.tattoo_key(i,model)
 local t=assert(tattoos[i],'Unknown tattoo'); return tattoo_key(t,assert(M.sex(model),'Freemode character required'))
end
function M.tattoo_id(key,model)
 local sex=assert(M.sex(model),'Freemode character required'); for i,t in ipairs(tattoos) do if t[sex=='male' and 3 or 4]~='' and tattoo_key(t,sex)==key then return i end end
 error('Tattoo is not in this catalogue')
end
return M
