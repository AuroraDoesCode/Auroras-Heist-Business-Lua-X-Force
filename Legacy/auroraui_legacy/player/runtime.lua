-- AuroraUI Legacy | independent module; receives a private runtime context.
return function(_ENV)
basic={}
function set_basic(k,on)
    local p=PLAYER.PLAYER_ID(); local me=ped(); local b=basic[k]
    if on then
        if b then return end
        if k=='god' then local old=PLAYER.GET_PLAYER_INVINCIBLE(p); assert(type(old)=='boolean' or old==0 or old==1,'No invincibility baseline'); basic[k]={id=p,old=yes(old)}; native(0x239528EACDC3E7DE,'call_void',p,true)
        elseif k=='wanted' then local old=native(0x462E0DB9B137DC5F,'call_int'); assert(type(old)=='number' and old>=0 and old<=5,'No wanted baseline'); basic[k]={old=old}; native(0xAA5F02DB48D704B9,'call_void',0)
        else basic[k]={ped=me}; native(0x183DADC6AA953186,'call_void',me,true) end
    elseif b then
        if k=='god' then assert(p==b.id,'Player changed'); native(0x239528EACDC3E7DE,'call_void',p,b.old)
        elseif k=='wanted' then native(0xAA5F02DB48D704B9,'call_void',b.old)
        elseif yes(ENTITY.DOES_ENTITY_EXIST(b.ped)) then native(0x183DADC6AA953186,'call_void',b.ped,false) end
        basic[k]=nil
    end
end
function stop_basic() for _,k in ipairs({'god','wanted','ammo'}) do local ok,e=pcall(set_basic,k,false); if not ok then log('Toggle restoration: '..tostring(e)) end end end
function basic_rows()
    local out=player_module.rows(); out[#out+1]=toggle_row('God Mode',basic.god~=nil,function(v) set_basic('god',v) end); out[#out+1]=toggle_row('Never Wanted',basic.wanted~=nil,function(v) set_basic('wanted',v) end); out[#out+1]=safe_action('Disable Player Toggles',stop_basic); return out
end
function weapons(give)
    local me=ped(); local n=0
    local function has_weapon(h)
        -- Legacy wrapper accepts (ped, hash); the third native argument is supplied internally.
        local value=WEAPON.HAS_PED_GOT_WEAPON(me,h)
        assert(value==true or value==false or value==0 or value==1,'Weapon ownership read unavailable')
        return yes(value)
    end
    for _,name in ipairs(weapon_names) do local h=g_util.joaat(name); if yes(WEAPON.IS_WEAPON_VALID(h)) then
        if give and not has_weapon(h) then native(0xBF0FD6E56C964FCB,'call_void',me,h,250,false,false) end
        if has_weapon(h) then if not give then native(0x78F0424C34306220,'call_void',me,h,9999) end; n=n+1 end
    end end; notice('Weapons processed: '..n)
end
function weapon_rows() return {toggle_row('Unlimited Ammo / No Reload',basic.ammo~=nil,function(v) set_basic('ammo',v) end),safe_action('Give All Weapons',function() weapons(true) end),safe_action('Refill Owned Weapon Ammo',function() weapons(false) end)} end
names={'Face','Mask','Hair','Torso / arms','Legs','Bags / parachute','Shoes','Accessories','Undershirt','Body armour','Decals','Tops'}
function clothing_read(p,i,prop)
    local d,t,n,nt,pal
    if prop then d=PED.GET_PED_PROP_INDEX(p,i); t=PED.GET_PED_PROP_TEXTURE_INDEX(p,i); n=PED.GET_NUMBER_OF_PED_PROP_DRAWABLE_VARIATIONS(p,i); nt=d>=0 and PED.GET_NUMBER_OF_PED_PROP_TEXTURE_VARIATIONS(p,i,d) or 0; pal=0
    else d=PED.GET_PED_DRAWABLE_VARIATION(p,i); t=PED.GET_PED_TEXTURE_VARIATION(p,i); n=PED.GET_NUMBER_OF_PED_DRAWABLE_VARIATIONS(p,i); nt=PED.GET_NUMBER_OF_PED_TEXTURE_VARIATIONS(p,i,d); pal=native(0xE3DD5F2A84B42281,'call_int',p,i) end
    assert(math.tointeger(d) and math.tointeger(t) and math.tointeger(n) and math.tointeger(nt) and math.tointeger(pal) and n>=0 and n<10000 and nt>=0 and nt<10000 and pal>=0 and pal<=3,'Invalid clothing readback')
    return {d=d,t=math.max(0,t),n=n,nt=nt,pal=pal}
end
function clothing_apply(p,i,prop,d,t,pal,validate_only)
    assert(p==ped(),'Character changed')
    local n=prop and PED.GET_NUMBER_OF_PED_PROP_DRAWABLE_VARIATIONS(p,i) or PED.GET_NUMBER_OF_PED_DRAWABLE_VARIATIONS(p,i)
    assert(math.tointeger(n) and math.tointeger(d) and d>=(prop and -1 or 0) and d<n,'Drawable unavailable')
    if prop and d==-1 then if not validate_only then native(0x0943E5B8E078E76E,'call_void',p,i) end; return end
    local nt=prop and PED.GET_NUMBER_OF_PED_PROP_TEXTURE_VARIATIONS(p,i,d) or PED.GET_NUMBER_OF_PED_TEXTURE_VARIATIONS(p,i,d)
    assert(math.tointeger(nt) and math.tointeger(t) and t>=0 and t<nt and math.tointeger(pal) and pal>=0 and pal<=3,'Texture or palette unavailable')
    if validate_only then return end
    if prop then PED.SET_PED_PROP_INDEX(p,i,d,t,true) else PED.SET_PED_COMPONENT_VARIATION(p,i,d,t,pal) end
end
function part(i,prop)
    return function() local p=ped(); local c=clothing_read(p,i,prop); local model=ENTITY.GET_ENTITY_MODEL(p); local out={}
        local function apply(field,v) assert(p==ped() and ENTITY.GET_ENTITY_MODEL(p)==model,'Character changed'); local a=clothing_read(p,i,prop); if field=='d' then assert(v<a.n); a.d=v; a.t=0 elseif field=='t' then assert(v<a.nt and a.d==c.d); a.t=v else a.pal=v end; clothing_apply(p,i,prop,a.d,a.t,a.pal) end
        if c.n>0 then out[#out+1]=control('Drawable / style ID',c.d,prop and -1 or 0,c.n-1,function(v) apply('d',v) end,function(v) return v==-1 and 'None' or tostring(v) end) end
        if c.nt>0 then out[#out+1]=control('Texture / colour ID',c.t,0,c.nt-1,function(v) apply('t',v) end) end
        if not prop then out[#out+1]=control('Palette',c.pal,0,3,function(v) apply('pal',v) end) end
        return out
    end
end
props={{0,'Hats'},{1,'Glasses'},{2,'Ears'},{6,'Watches'},{7,'Bracelets'}}
function appearance() local out={}; for i,n in ipairs(names) do out[#out+1]=child(n,part(i-1,false)) end; out[#out+1]=child('Accessories / props',function() local a={}; for _,v in ipairs(props) do a[#a+1]=child(v[2],part(v[1],true)) end; return a end); return out end
function outfits() return {control('Slot',feature.slot,1,10,function(v) feature.slot=v end),info('Storage','Current script session'),safe_action('Save outfit',function() local p=ped(); local a={model=ENTITY.GET_ENTITY_MODEL(p),c={},p={}}; for i=0,11 do a.c[i]=clothing_read(p,i,false) end; for _,v in ipairs(props) do a.p[v[1]]=clothing_read(p,v[1],true) end; feature.outfits[feature.slot]=a; notice('Outfit saved') end),safe_action('Load outfit',function() local p=ped(); local a=assert(feature.outfits[feature.slot],'Empty slot'); assert(a.model==ENTITY.GET_ENTITY_MODEL(p),'Model mismatch'); for i,c in pairs(a.c) do clothing_apply(p,i,false,c.d,c.t,c.pal,true) end; for i,c in pairs(a.p) do clothing_apply(p,i,true,c.d,c.t,c.pal,true) end; for i,c in pairs(a.c) do clothing_apply(p,i,false,c.d,c.t,c.pal) end; for i,c in pairs(a.p) do clothing_apply(p,i,true,c.d,c.t,c.pal) end; notice('Outfit applied') end)} end
pending, active, walk = nil, nil, nil
function cancel_pending() local a=pending; pending=nil; if not a then return end; if a.kind=='spawn' and feature.spawn_status:sub(1,8)=='Loading ' then feature.spawn_status='Spawn cancelled' end; if a.kind=='spawn' or a.kind=='model' then STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(a.hash) elseif a.kind=='A' then STREAMING.REMOVE_ANIM_DICT(a.item[2]) elseif a.kind=='W' then STREAMING.REMOVE_ANIM_SET(a.item[2]) end end
function stop_animation() if pending and (pending.kind=='A' or pending.kind=='S' or pending.kind=='W') then cancel_pending() end; if active then if yes(ENTITY.DOES_ENTITY_EXIST(active.ped)) then if active.kind=='A' then TASK.STOP_ANIM_TASK(active.ped,active.item[2],active.item[3],-4.0) else PED.CLEAR_PED_TASKS_IMMEDIATELY(active.ped) end end; if active.kind=='A' then STREAMING.REMOVE_ANIM_DICT(active.item[2]) end; active=nil end end
function reset_walk() if walk and yes(ENTITY.DOES_ENTITY_EXIST(walk)) then PED.RESET_PED_MOVEMENT_CLIPSET(walk,0.25) end; walk=nil end
function queue(kind,item,hash) cancel_pending(); local p=ped(); if kind=='A' or kind=='S' or kind=='W' then assert(PED.GET_VEHICLE_PED_IS_IN(p,false)==0,'Exit vehicle first') end; pending={kind=kind,item=item,hash=hash,ped=p,deadline=now()+8000,next=0,session=read(NETWORK.IS_SESSION_STARTED),distance=feature.distance,enter=feature.enter}; notice('Loading '..item[1]) end
function animation_items(kind,list,category) local out={}; for _,a in ipairs(list) do if not category or a[4]==category then out[#out+1]=safe_action(a[1],function() if kind~='W' then stop_animation() end; queue(kind,a) end) end end; return out end
function animations() return {child('Animations',function() local out,seen={},{}; for _,a in ipairs(player_anims) do if not seen[a[4]] then local c=a[4]; seen[c]=true; out[#out+1]=child(c,function() return animation_items('A',player_anims,c) end) end end; return out end),child('Scenarios',function() return animation_items('S',player_scenarios) end),child('Walking styles',function() local out=animation_items('W',player_walks); table.insert(out,1,safe_action('Reset walking style',reset_walk)); return out end),safe_action('Stop animation',stop_animation)} end
function model_rows() local out={}; for _,a in ipairs({{'Male freemode','mp_m_freemode_01'},{'Female freemode','mp_f_freemode_01'},{'Michael','player_zero'},{'Franklin','player_one'},{'Trevor','player_two'}}) do out[#out+1]=safe_action(a[1],function() local h=g_util.joaat(a[2]); assert(yes(STREAMING.IS_MODEL_VALID(h)) and yes(STREAMING.IS_MODEL_A_PED(h)),'Model unavailable'); stop_basic(); stop_animation(); reset_walk(); queue('model',a,h) end) end; return out end
function player_root() return {child('Player Basics',basic_rows),child('Weapons & Ammo',weapon_rows),child('Character Customisation',function() return feature.parity.character_rows() end),child('Appearance',appearance),child('Saved outfits',function() return feature.parity.outfits() end),child('Player Animations',animations),safe_action('Stop animation',stop_animation)} end
end
