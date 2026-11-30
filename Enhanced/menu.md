# AuroraUI — native HUD rendering reference

**Edition:** Enhanced · **Version:** v2.0 · **Build:** `visual-rollback-20261130-r5`

This document describes the Lua functions that actually draw the menu, based on the r4 Arc & Typography source with the r5 visual rollback applied. It is a developer reference, not a proposed API. Function locations refer to the r5 release; the full source is in `AuroraUI.lua` unless another file is named. Gameplay callbacks and memory operations are outside this document's scope.

## 1. Architecture and source map

| File | Responsibility |
|---|---|
| `AuroraUI.lua` | Drawing wrappers, themes, main window, sidebar, widgets, popups, frame loop and input |
| `auroraui_enhanced/pages/overview.lua` | Business report card layout, gauges, supply bars and pagination |
| `auroraui_enhanced/pages/*.lua` | Page-specific layout using injected drawing functions |
| `auroraui_enhanced/expansion/pages.lua` | World and Extras layouts |
| `auroraui_enhanced/workspace/find_page.lua` | Search page layout |
| `auroraui_enhanced/ui_render_budget.lua` | Adaptive decoration quality, counters and text trimming |
| `auroraui_enhanced/ui_navigation.lua` | Focus and spatial navigation helpers |
| `auroraui_enhanced/notifications.lua` | Independent notification HUD |
| `auroraui_enhanced/ui_trace.lua` | Frame and error diagnostics |
| `auroraui_enhanced/config_store.lua` | Persisted UI preferences |

```text
Frame loop
  poll()                       -- input and callbacks
  draw_order(7)
  render()
    layout()                   -- logical -> normalized coordinates
    sprite_begin()             -- reset counters / advance texture cache
    window_gradient(), chrome_surface(), icon(), label()
    render_other() / render_heists()
      panel(), button(), toggle(), dropdown(), stepper()
        rounded(), fill(), sprite(), label(), hit()
          native_rect(), native_text(), UI.DRAW_SPRITE
    draw_popup(), focus outline, editor
    budget.observe()           -- update future rendering quality
  draw_order(4)
  notices.draw()               -- separate HUD pass if enabled
  g_util.yield()
```

AuroraUI is an immediate-mode interface: the visual elements and hit regions are recreated on each visible frame. It does not use a retained HTML, ImGui or SVG layout. X-Force's `g_gui` is used for the host launcher options; the actual AuroraUI window is drawn with game HUD natives.

## 2. Native calls and argument signatures

The native calls below are the actual names invoked by the renderer. Signatures show the forms the code attempts, not a claim that every host build supports every form.

| Native | Arguments submitted | Purpose |
|---|---|---|
| `UI.DRAW_RECT` | `x, y, w, h, r, g, b, a [, false]` | Solid rectangle; centre-based normalized coordinates |
| `UI.DRAW_SPRITE` | `dict, name, x, y, w, h, angle, r, g, b, a [, false [, 0]]` | Textured quad; centre, size, rotation in degrees, RGBA tint |
| `UI.HAS_STREAMED_TEXTURE_DICT_LOADED` | `dict` | Texture dictionary availability |
| `UI.REQUEST_STREAMED_TEXTURE_DICT` | `dict [, false]` | Request dictionary asynchronously |
| `UI.SET_STREAMED_TEXTURE_DICT_AS_NO_LONGER_NEEDED` | `dict` | Release requested dictionary |
| `UI.SET_TEXT_FONT` | `font` | Select native HUD font |
| `UI.SET_TEXT_SCALE` | `0.0, scale` | Text scale |
| `UI.SET_TEXT_COLOUR` | `r, g, b, a` | Text RGBA |
| `UI.SET_TEXT_CENTRE` | `center` | Horizontal centre alignment |
| `UI.BEGIN_TEXT_COMMAND_DISPLAY_TEXT` | `'STRING'` | Start native text command |
| `UI.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME` | `string` | Supply text content |
| `UI.END_TEXT_COMMAND_DISPLAY_TEXT` | `x, y [, 0]` | Submit text |
| `GRAPHICS.GET_ASPECT_RATIO` | `false` | Read display aspect ratio |
| `GAMEPLAY.GET_FRAME_TIME` | none | Animation frame delta |
| `GRAPHICS.SET_SCRIPT_GFX_DRAW_ORDER` | `order` | Change HUD draw layer; `UI` namespace fallback |

`native_rect()` probes 8/9 arguments; `native_text()` probes 2/3 end-command arguments; `sprite()` probes 11/12/13 sprite arguments. Successful signatures are cached. A Lua call succeeding is not proof a texture is visible, or that the native backend has rasterized it correctly.

## 3. Coordinate system and clipping

The logical window is **1120 × 730 units**, independent of physical screen resolution. `V` holds `aspect`, `scale`, `ox`, `oy`, `clip`, and `occlusion`; `S` holds current menu state. Logical rectangles use a top-left origin; native rectangles and sprites use a centre origin.

`layout()` (line 117) calculates the aspect ratio and scale using the configured window size (70%, 80%, or 90% of screen height, capped at 94% of screen width). It centres the window and clamps drag offsets to screen boundaries.

```lua
local scale = math.min(({.70,.80,.90})[S.size]/730, .94*V.aspect/1120)
-- Logical top-left rectangle -> native centred rectangle:
local nx = V.ox + (x+w/2)*V.scale/V.aspect
local ny = V.oy + (y+h/2)*V.scale
local nw = w*V.scale/V.aspect
local nh = h*V.scale
```

| Function | Line | Behaviour |
|---|---:|---|
| `layout()` | 117 | Recalculate window dimensions, offsets and aspect |
| `bounds(x,y,w,h)` | 125 | Intersect a logical rectangle with `V.clip` |
| `obscured(x,y,w,h)` | 84 | Test overlap with the active modal's rectangle |
| `fill(x,y,w,h,c,a)` | 130 | Clip, skip empty/fully occluded areas, convert and call `native_rect` |
| `inside(x,y,w,h)` | 266 | Check logical pointer against a widget |

`fill` supports partial clipping. `sprite` rejects partially clipped quads rather than cropping their UVs. Text is skipped if its estimated bounds intersect the modal or fall outside the content clip. This prevents native text/sprite batching from drawing hidden background content over popups.

## 4. Primitive drawing functions

All `c` arguments are RGB tables `{r,g,b}` with channels 0–255. Optional `a` is opacity 0–255; when omitted the default is opaque.

| Function | Line | Implementation / result |
|---|---:|---|
| `native_rect(x,y,w,h,c,a)` | 57 | Low-level normalized rectangle; increments rectangle count during menu pass |
| `native_text(x,y,s,scale,c,center,alpha,font)` | 67 | Low-level normalized text; sets font, colour and alignment every time; trims native component to 99 bytes |
| `fill(x,y,w,h,c,a)` | 130 | Preferred logical rectangular primitive |
| `sprite(dict,name,x,y,w,h,c,angle,a)` | 159 | Draw a streamed texture in logical coordinates; returns boolean handled/submitted |
| `circle_sprite(cx,cy,diameter,c)` | 313 | `mpinventory/in_world_circle`, compensated for approximately 78% opaque diameter |
| `rounded(x,y,w,h,r,c,a)` | 191 | Rounded rectangle approximation using four circle caps + two fills, or horizontal analytic bands |
| `framed(x,y,w,h,r,c,edge)` | 225 | Outer border surface and inset inner surface; square fallback for radius below 4 |
| `gradient(x,y,w,h,r,a,b,n)` | 234 | Banded vertical RGB interpolation; here `a,b` are colours, not opacity |
| `line(x1,y1,x2,y2,c)` | 482 | Horizontal/vertical lines as one rectangle; diagonal lines as small rectangle samples |
| `mix(a,b,t)` | 53 | Interpolate RGB channels with integer rounding |

`rounded()` caps radius at half the smaller dimension. Sprite rounding requires opaque colour, radius >=4, sufficient quota and a wholly visible surface. It reserves up to 88 corner sprites and checks a running sprite threshold of 150 before using the four-cap path. Otherwise it uses two horizontal bands per rounded end plus one central rectangle. Small radii/short shapes use a simple fill. These are approximations, not a native rounded-rectangle primitive.

### Texture lifecycle

- `sprite_begin()` (140): advances the frame index and resets sprite allocation counters.
- `sprite_ready(dict)` (143): checks texture readiness once per dictionary per frame; retries streaming requests at intervals of 60 frames.
- `sprite()` (159): checks logical clipping, modal occlusion and readiness; calls the cached native signature and counts successful submissions. An intentionally occluded sprite returns true without drawing.
- `sprite_release()` (178): releases dictionaries requested by the script and clears its cache.
- `set_sprites(v)` (184): toggles texture rendering, resets signature/failure state, and releases textures when disabled.

### Native textures used

| Dictionary / texture | Usage |
|---|---|
| `mpinventory/in_world_circle` | Filled circles, rounded caps, toggle knobs, stock rings |
| `commonmenu/gradient_bgd` | Vertical window gradient mask |
| `commonmenu/gradient_nav` | Horizontal accent gradients on buttons and active navigation |
| `commonmenu/arrowright` | Dropdown arrow, rotated 90° or 270° |
| `mpinventory/mp_specitem_ped` | Player icon |
| `mpinventory/mp_specitem_car` | Vehicles icon |
| `mpinventory/mp_specitem_cash` | Businesses icon |
| `mpinventory/mp_specitem_package` | Defined for legacy page ID 5; not part of current main navigation |
| `commonmenutu/custom_mission` | Heists icon |
| `mpleaderboard/leaderboard_globe_icon` | Online icon |
| `shared/emptydot_32` | Find magnifier lens |

Dictionary availability alone does not validate a named texture, its alpha mask, or its behaviour under rotation.

## 5. Typography

`label(x,cy,s,size,c,center,maxw,font)` (246) is the normal text wrapper. `cy` is the intended visual centre, not the native text baseline. `size` is in logical UI units, not points or physical pixels. It removes GTA formatting markers/control characters, trims long text, accounts for modal clipping and calls `native_text()`.

```lua
font = font or 0
if size <= 17 then size = size * .94 end
local scale = size * .021 * (V.scale / .00105)
-- Width estimate: font 4 = .44; font 2 = .60; other = .51
-- Native y origin is adjusted upward by size * .58 logical units.
```

| Native font ID | Role in current menu |
|---|---|
| 0 | Chalet London-style default: body, buttons, supply labels and wordmark |
| 2 | Monospace-style: stock percentages (size 13) |
| 4 | Chalet Comprimé-style condensed headings and business names |

The font numbers are the native selector IDs, not the numeric prefixes on extracted TTF filenames. Other native fonts are not assigned to general menu roles in this build. Exact glyph metrics are estimated, not measured by a native font width call. In particular, font 2 may have a limited character repertoire; validate `%` and `--` in game. No external font files are loaded.

| Element | Logical size | Font |
|---|---:|---:|
| AuroraUI wordmark | 33 | 0 |
| Page heading | 22 | 4 |
| Panel heading | 23 | 4 |
| Business card name | 21 | 4 |
| Stock description | 15 | 0 |
| Supplies description | 14 | 0 |
| Stock percentage | 13 | 2 |
| Standard button | 12–17 | 0 |
| Footer | 15–16 | 0 |

Example inside a page's injected UI table:

```lua
ui.label(x+14, y+20, 'Business overview', 21, ui.C.white, false, w-28, 4)
ui.label(x+w/2, y+49, '75%', 13, ui.C.white, true, 35, 2)
```

## 6. Window, theme and icon drawing

| Function | Line | Responsibility |
|---|---:|---|
| `chrome_surface(x,y,w,h,r,top,bottom,bands)` | 780 | Dedicated window frame/navigation backing with sprite caps and solid/banded fill |
| `window_gradient(x,y,w,h,r)` | 806 | Builds tinted base, rounded caps and vertical gradient texture; falls back to bands |
| `native_accent_surface(x,y,w,h,base,tint,alpha)` | 320 | Four end caps, backing fills and `gradient_nav` texture |
| `sprite_button(x,y,w,h,top,bottom)` | 341 | Smooth-tier gradient button fallback with circle caps and interpolated fills |
| `soft_surface(x,y,w,h,c)` | 363 | Shared rounded control surface |
| `icon(i,x,y,c)` | 500 | Sidebar icon by page ID, native texture or rectangle silhouette |
| `set_theme(v)` | 575 | Updates palette tables in place; derives panel2, sidebar and header shades |
| `render()` | 824 | Paints complete main menu and content |

The six theme palettes define top/bottom background, panel, button, field, hover, accent, accent endpoints, border, muted and dim colours. Fixed pink/blue/green/warn colours are also used. Theme colours are held in `C`; pass them to drawing functions rather than embedding repeated RGB literals.

### Corner mark (r5 rollback)

The upper-left three-stroke mark returns to the pre-r4 rectangle implementation. It uses six `fill` calls per stroke, 18 rectangles total. This deliberately removes the stretched/rotated gradient sprite version. The old mark has stepped edges; it is not an antialiased diagonal line. Colour order is pink, `C.white`, blue. The central AuroraUI wordmark remains five separately drawn coloured text fragments.

Sidebar icons use `icon()` and are unchanged by this rollback. When sprites are unavailable, the Overview can use short text labels instead of expensive drawn icons; other pages retain rectangle silhouettes.

## 7. Widget functions

These draw the control *and* register its interactive region. IDs should be stable and unique within a page. `fn` is invoked by input handling, not just by drawing the widget. `get` and `set` read and update the widget's value.

| Function | Line | Behaviour |
|---|---:|---|
| `button(id,x,y,w,h,title,fn,primary)` | 367 | Hover/focus background, adaptive primary gradient or ordinary rounded fill, centred label |
| `toggle(id,x,y,w,title,get,set)` | 399 | 32-unit row, animated 42×20 pill and moving knob; click toggles value |
| `capsule(x,y,w,h,c)` | 389 | Two circular caps plus a centre rectangle, with rounded fallback |
| `field_surface(x,y,w,h,c,focused,quiet)` | 419 | Rounded input surface and optional one-unit highlight |
| `dropdown(id,x,y,w,items,get,set)` | 423 | 36-unit field, selected label, arrow, search/pagination popup |
| `stepper(id,x,y,w,get,set,step,lo,hi)` | 457 | Numeric percentage field and minus/plus buttons; clamps values |
| `card_surface(x,y,w,h)` | 467 | Framed panel with radius 12 |
| `panel(x,y,w,h,title,fn)` | 471 | Panel backing, accent stripe, title and separator; calls `fn(x+14,y+56,w-28)` |
| `hit(id,x,y,w,h,fn,adjust,kind,selected)` | 267 | Registers full navigation region and visible clipped hit rectangle; returns mouse hover |
| `active(id,hover)` | 276 | Combines hover and keyboard/controller focus, unless occluded |
| `motion(id,target)` | 278 | Per-widget exponential interpolation for transitions |
| `hover_amount(id,hot)` | 291 | Returns animated hover value 0–1 |

```lua
ui.panel(x, y, w, 120, 'Example', function(px,py,pw)
    ui.button('example:button', px, py, pw, 32, 'Example action', function()
        ui.note('Example clicked')
    end, true)
end)
```

The page factory receives an `S` state table and a selected subset of these functions in `ui`; check its injection in `AuroraUI.lua` before adding a call. These are local functions, not globally accessible X-Force APIs.

### Popups and navigation

`popup_filter(p)` (89) creates matched item indices; `popup_rect(p)` (98) places a bounded popup above or below its anchor; `popup_page(p,delta)` (109) and `popup_query(p,q)` (114) update pagination/search state. `draw_popup()` (742) paints the modal last, clears background hit regions, registers dismissal and popup-surface regions, and draws up to ten selectable rows. The name editor follows the popup pass. `poll()` (1075) processes input, while `ui_navigation.lua` handles focus ordering and scrolling visibility.

## 8. Overview cards and stock ring

Source: `auroraui_enhanced/pages/overview.lua`.

The factory returns a `render(x,y,w)` closure (line 63). It draws the filter, refresh and stop buttons, then up to six business cards arranged two columns by three rows. Pagination buttons and page status are submitted **before** optional card/gauge geometry to protect them from rendering pressure. Each card is 98 units high, spaced 105 units apart vertically. `overview_card()` (injected at `AuroraUI.lua:613`) draws a borderless rounded panel and an inset accent stripe if selected; this r4 improvement is retained.

`metric(d)` (line 26) returns a text label, a normalized ratio or nil, and colour. `ratio(v,max)` (24) rejects invalid/missing numbers and clamps known positive ratios to one. `supply_color(v)` (10) is red/pink at <=15%, warning at <=30%, otherwise green. Supply bars use a six-unit rounded background and a proportional fill, distinct from stock gauges.

### `ring(cx,cy,v,color,n)` (line 34)

The r5 rollback restores the older circular-cap implementation, while keeping the smaller font-2 percentage text. The earlier r4 tangent-ellipse helper `arc_segment()` has been removed.

```lua
-- Conceptual outline of the current implementation:
-- v is 0..1, or nil for an unknown metric.
ui.circle_sprite(cx, cy, 52, v and v >= 1 and color or C.border)
if v and v > 0 and v < 1 then
    local steps = math.max(1, math.ceil(v*n))
    for i = 0, steps do
        local a = (i/steps)*v*2*math.pi-math.pi/2
        ui.circle_sprite(cx+20*math.cos(a), cy+20*math.sin(a), 12, color)
    end
end
ui.circle_sprite(cx, cy, 31, C.panel)
-- The centre label is rendered at size 13 with native font 2.
```

At 0% it draws a muted track; at 100% it draws a full coloured ring. Each endpoint requires two circle sprites. Partial stock uses a coloured fraction starting at 12 o'clock and proceeding clockwise; it has a maximum of 13 coloured caps plus the two base discs. `ring_segments()` returns 12 in normal texture-enabled modes and 0 for Compact or unavailable textures. The zero-segment path draws a thin horizontal bar with a percentage label instead. Missing metrics display `--`, not a fabricated zero.

**Known limitation:** the native circles are composed of overlapping discs. Partial arcs may still look scalloped and their caps can slightly extend past the mathematical endpoints. The engine does not expose a verified arc primitive through the renderer's current API. This is a rollback of the r4 visual method, not a claim to have solved smooth arcs.

## 9. Frame budget and layering

Source: `auroraui_enhanced/ui_render_budget.lua`.

| Target | General pages | Overview |
|---|---:|---:|
| Sprites | 180 | 140 |
| Rectangles | 220 | 180 |
| Text (diagnostic only) | 60 | 60 |
| Combined geometry | 400 | 285 |

`M.new(tier)` creates a profile. `M.observe(p,d,actual,floor,limits)` increases the tier after three consecutive pressure frames; recovery needs 120 spare frames below 90% of geometry targets after a 600-frame cooldown. `M.peaks(p,d)` records maxima. `M.trim(s,cap)` truncates by bytes without splitting a UTF-8 sequence.

Tiers: 0 Smooth, 1 Balanced, 2 Compact. Overview starts at Balanced. Modal layers and reduced-quality preferences impose a Balanced floor. Profiles are keyed by page, quality, sprites, size, banner state and modal state. They reduce optional decoration rather than skipping essential widgets. Thresholds are **soft targets**, not verified engine limits or a strict primitive cap.

`render()` resets counts, paints chrome then content with a logical clip, removes clipping for footer/scrollbar and modal layers, and records the finished frame. The main loop wraps the render with `draw_order(7)` and `draw_order(4)`. Notifications and speedometer run in their own pass and are not included in the menu's counted geometry.

## 10. Notifications

Source: `auroraui_enhanced/notifications.lua`. `M.new(api)` receives low-level `native_rect`/`native_text`, clock, palette and optional draw callback. `self.push(message,tone,preview)` queues at most three notices, with duplicate suppression and special preview handling. `self.draw(now,aspect,area,animate,modal)` draws normalized rectangle cards, text, accent stripe and expiration bar. It attempts to stay outside the visible menu, with a preview fallback overlay. Entries expire after 4200 ms; slight backwards frame-clock differences are tolerated. `self.count()` and `self.clear()` manage queue size and cleanup. `note(s,tone,quiet)` in the entry script is the ordinary status/notification wrapper.

## 11. Testing and troubleshooting

- Check `ui_crash_trace.log` for the build marker `visual-rollback-20261130-r5`, the `FRAME BEGIN` / `FRAME END` entries, and `sprites`, `rects`, `text`, `combined`, `tier` counters.
- To investigate disappearing geometry, compare different pages, disable native textures as a diagnostic and compare geometry counts. Confirm correct build before attributing a screenshot to a renderer change.
- Test 0%, intermediate and 100% stock, unknown values, scrolling, dropdowns, both banner settings, keyboard/controller focus and each theme.
- Mock tests for r5 parsed all 118 Lua files and exercised 11 main pages across six themes. The focused stock/banner sweep observed a maximum of 247 combined geometry submissions; the tested texture-disabled Overview drew 153 rectangles and no sprites. A separate page/theme test observed 265 combined submissions on an X-Force-themed Overview. These are mocked submissions, not live game measurements.
- Live visual verification remains necessary for font glyph availability, native texture opacity and actual geometry layering. Mocked successful draw calls do not establish pixel-level appearance.

## 12. Visual revision history

| Build | Rendering change |
|---|---|
| `overview-render-20261130-r2` | Reduced Overview geometry; prioritized pagination; two-sprite full/empty rings; circular-cap partial stock |
| `logo-strokes-20261130-r3` | Replaced stepped corner mark with native slash glyphs; live screenshot still appeared stepped |
| `arc-type-20261130-r4` | Rotated gradient logo sprites, tangent-ellipse stock arcs, new font roles, smaller gauge text and simplified cards |
| `visual-rollback-20261130-r5` | Reverted corner mark and ring shape methods to r2; retained r4 typography, card surfaces, controls and all other code |

For future rendering work, prefer a verified solid texture or an explicitly supported drawing primitive over assuming a gradient swatch acts like a uniform line. The r5 rollback intentionally restores the previous look rather than promising antialiased geometry.
