 
local M={};local IO=require('auroraui_enhanced.profile_io')
local function copy(items)local out={};for i,a in ipairs(items)do local b={};for k,v in pairs(a)do b[k]=v end;out[i]=b end;return out end
function M.new(root,objects)
 local s={items={},undo_stack={},redo_stack={}};local index={};for i,n in ipairs(objects)do index[n]=i end
 local function validate(name,x,y,z,heading,parent,limit)
  assert(index[name],'Unknown object model');for i=1,4 do local v=select(i,x,y,z,heading);assert(math.tointeger(v) and math.abs(v)<=10000,'Invalid transform')end
  assert(math.tointeger(parent) and parent>=0 and parent<=limit,'Invalid parent');return{name=name,x=x,y=y,z=z,heading=heading,parent=parent}
 end
 local function push(stack,items)stack[#stack+1]=copy(items);if #stack>24 then table.remove(stack,1)end end
 local function commit(items)push(s.undo_stack,s.items);s.redo_stack={};s.items=items end
 function s.add(name,x,y,z,heading,parent)assert(#s.items<32,'Blueprint full');local t=copy(s.items);t[#t+1]=validate(name,x,y,z,heading,parent,#t);commit(t)end
 function s.update(i,x,y,z,heading,parent)local a=assert(s.items[i],'Unknown placement');local t=copy(s.items);t[i]=validate(a.name,x,y,z,heading,parent,i-1);commit(t)end
 function s.duplicate(i)local a=assert(s.items[i],'Unknown placement');s.add(a.name,a.x,a.y,a.z,a.heading,a.parent)end
 function s.remove(i)i=i or #s.items;if #s.items==0 then return end;assert(s.items[i],'Unknown placement');local t=copy(s.items);table.remove(t,i);for _,a in ipairs(t)do if a.parent==i then a.parent=0 elseif a.parent>i then a.parent=a.parent-1 end end;commit(t)end
 function s.undo()if #s.undo_stack==0 then return false end;push(s.redo_stack,s.items);s.items=table.remove(s.undo_stack);return true end
 function s.redo()if #s.redo_stack==0 then return false end;push(s.undo_stack,s.items);s.items=table.remove(s.redo_stack);return true end
 local function encode()local t={count=#s.items};for i,a in ipairs(s.items)do for _,k in ipairs({'x','y','z','heading','parent'})do t['i'..i..k]=a[k]end;t['i'..i..'model']=index[a.name]end;return IO.encode('AURORA_BLUEPRINT_1',t)end
 local function decode(raw)local t=IO.decode(raw,'AURORA_BLUEPRINT_1');assert(math.tointeger(t.count) and t.count>=0 and t.count<=32,'Invalid count');local out={};for i=1,t.count do local k='i'..i;out[i]=validate(objects[t[k..'model']],t[k..'x'],t[k..'y'],t[k..'z'],t[k..'heading'],t[k..'parent'],i-1)end;return out end
 local function slotpath(slot)assert(math.tointeger(slot) and slot>=1 and slot<=5,'Invalid slot');return root..'/blueprint_'..slot..'.txt'end
 function s.save(slot)IO.write(slotpath(slot),encode())end
 function s.load(slot)commit(decode(IO.read(slotpath(slot))))end
 function s.export()IO.write(root..'/blueprint_exchange.txt',encode())end
 function s.import()commit(decode(IO.read(root..'/blueprint_exchange.txt')))end
 return s
end
return M
