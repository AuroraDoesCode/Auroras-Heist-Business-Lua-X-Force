-- Renderer-only adaptive quality; never drops functional draw commands.
-- Conservative targets reserve capacity for GTA and independent HUD layers.
local M={names={'Smooth','Balanced','Compact'},limits={sprites=180,rects=220,text=60,combined=400}}
-- Degrade after consecutive pressure frames; recover slowly with hysteresis.
-- Quality levels must change decoration, not the underlying control silhouette.
M.pressure_frames=3
M.recovery_frames=120
M.retry_cooldown=600
function M.new(tier) return {tier=tier or 0,over=0,under=0,cooldown=0} end
function M.observe(p,d,actual,floor)
 local l=M.limits
 actual=actual or p.tier; floor=floor or 0
 p.cooldown=math.max(0,(p.cooldown or 0)-1)
 local over=d.sprites>l.sprites or d.rects>l.rects or d.sprites+d.rects>l.combined
 -- Only geometry can be simplified. Text pressure is diagnostic only.
 if over then
  p.over=(p.over or 0)+1; p.under=0
  if p.over>=M.pressure_frames and actual<2 then
   p.tier=actual+1; p.over=0; p.cooldown=M.retry_cooldown
  end
 else
  p.over=0
  local spare=d.sprites<=l.sprites*.90 and d.rects<=l.rects*.90 and d.sprites+d.rects<=l.combined*.90
  if spare and p.cooldown==0 and p.tier>floor then
   p.under=(p.under or 0)+1
   if p.under>=M.recovery_frames then p.tier=math.max(floor,p.tier-1); p.under=0 end
  else p.under=0 end
 end
 return p.tier
end
function M.peaks(p,d)
 p=p or {sprites=0,rects=0,text=0,combined=0}
 for _,k in ipairs({'sprites','rects','text'}) do p[k]=math.max(p[k],d[k]) end
 p.combined=math.max(p.combined,d.rects+d.sprites)
 return p
end
function M.copy(a) local b={};for i,v in ipairs(a) do b[i]=v end;return b end
function M.trim(s,cap)
 s=tostring(s or '');cap=math.max(0,math.floor(cap))
 if #s<=cap then return s end
 local suffix=cap>=4 and '...' or ''
 local n=cap-#suffix
 -- Do not leave a partial UTF-8 sequence at the boundary.
 while n>0 do local b=s:byte(n+1);if not b or b<128 or b>=192 then break end;n=n-1 end
 return s:sub(1,n)..suffix
end
return M
