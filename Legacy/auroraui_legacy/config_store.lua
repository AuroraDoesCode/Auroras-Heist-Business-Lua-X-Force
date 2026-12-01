-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
function state.ui.config_signature()
 return table.concat({state.accent,state.scale,('%.5f'):format(state.dx),('%.5f'):format(state.dy),state.animations and 1 or 0,state.notifications and 1 or 0,state.sprites and 1 or 0,state.hide_game_hud and 1 or 0,state.ui_quality,state.debug_logging and 1 or 0},' ')
end
function state.ui.load_config()
 local u=state.ui;local migrated=false;local ok,e=pcall(function()
  local f=io.open(u.root..'/auroraui_legacy_ui_settings.txt','r');if not f then f=io.open(project_root..'/auroraui_legacy_ui_settings.txt','r');migrated=f~=nil end;if not f then return end
  local raw=f:read(513);f:close();if not raw or #raw>512 then return end
  local body=raw:match('^AURORA_LEGACY_UI_2\n([^\n]+)');if not body then return end
  local v={};for t in body:gmatch('%S+') do local n=tonumber(t);if not n or n~=n or math.abs(n)>10000 then return end;v[#v+1]=n end
  if #v~=10 or v[1]%1~=0 or v[1]<1 or v[1]>#accents or v[2]<75 or v[2]>115 or v[9]%1~=0 or v[9]<0 or v[9]>3 then return end
  for _,i in ipairs({5,6,7,8,10}) do if v[i]~=0 and v[i]~=1 then return end end
  local k=v[2]/100;local bx=.5-.346*k;local by=.5-.376*k
  state.accent,state.scale,state.dx,state.dy=v[1],v[2],clamp(v[3],-bx,bx),clamp(v[4],-by,by)
  state.animations,state.notifications,state.sprites,state.hide_game_hud,state.ui_quality,state.debug_logging=v[5]==1,v[6]==1,v[7]==1,v[8]==1,v[9],v[10]==1
  if migrated then u.migrate_config=true end
 end);if not ok then u.trace.event('CONFIG LOAD ERROR',e) end
 u.config_last=not u.migrate_config and u.config_signature() or nil
 u.migrate_config=nil
end
function state.ui.save_config(force)
 local u=state.ui;local sig=u.config_signature();local t=now()
 if sig==u.config_last or (not force and t<(u.config_next or 0)) then return end
 u.config_next=t+1000
 local ok,e=pcall(function()
  local f=assert(io.open(u.root..'/auroraui_legacy_ui_settings.txt','w'));local wrote,err=f:write('AURORA_LEGACY_UI_2\n',sig,'\n');f:close();assert(wrote,err)
 end)
 if ok then u.config_last=sig elseif not u.config_failed then u.config_failed=true;u.trace.event('CONFIG SAVE ERROR',e) end
end
state.ui.load_config();state.page=1
end
