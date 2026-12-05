local M={}
local function chars(s)
 local out={}; for c in tostring(s):gmatch("[%z\1-\127\194-\244][\128-\191]*") do out[#out+1]=c end; return out
end
local function unit(c,font)
 if c==' ' then return .30 end
 if c:match("^[ilI1%.,:;!'|]$") then return .32 end
 if c:match('^[MW@%%&]$') then return .90 end
 if c:match('^[A-Z0-9]$') then return font==4 and .54 or .67 end
 return font==4 and .45 or font==2 and .66 or .59
end
local cache,count={},0
function M.width(s,size,font)
 s=tostring(s or ''); local key=tostring(font or 0)..':'..s; local n=cache[key]
 if not n then
  n=0; for _,c in ipairs(chars(s)) do n=n+unit(c,font) end
  if count>=2048 then cache={};count=0 end
  cache[key]=n;count=count+1
 end
 return n*size
end
function M.fit(s,size,w,font)
 s=tostring(s or ''); local width=M.width(s,size,font)
 if width>w then size=math.max(9,math.min(size,size*w/math.max(1,width))) end
 if #s<=99 and M.width(s,size,font)<=w then return s,size end
 local out=''; for _,c in ipairs(chars(s)) do
  if #out+#c+3>99 or M.width(out..c..'...',size,font)>w then break end; out=out..c
 end
 return M.width('...',size,font)<=w and out..'...' or '',size
end
function M.wrap(s,size,w,font)
 local lines={}; s=tostring(s or ''):gsub('\r\n','\n'):gsub('\r','\n')
 for paragraph in (s..'\n'):gmatch('(.-)\n') do
  local line=''
  for word in paragraph:gmatch('%S+') do
   local candidate=line=='' and word or line..' '..word
   if #candidate>99 or M.width(candidate,size,font)>w then
    if line~='' then lines[#lines+1]=line; line='' end
    for _,c in ipairs(chars(word)) do
     if line~='' and (#line+#c>99 or M.width(line..c,size,font)>w) then lines[#lines+1]=line; line='' end
     line=line..c
    end
   else line=candidate end
  end
  lines[#lines+1]=line
 end
 return lines
end
return M
