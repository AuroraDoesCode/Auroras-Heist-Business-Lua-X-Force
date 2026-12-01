# AuroraUI — Legacy v2.0 Native HUD (Modular)

UI port of Enhanced v2.0 Native HUD onto the original **Legacy v7.18 Casino Tables** source. This is a complete, uncompiled Lua 5.4 modular release with a dedicated Legacy module namespace. It retains the existing Legacy row-oriented UI and feature implementation rather than loading Enhanced game-facing modules. The existing Legacy gameplay handlers and edition-specific fields remain the baseline; no Enhanced game offsets are imported.

## Installation

1. Unload the previous AuroraUI Legacy script and back up its source and saved profiles.
2. Extract the entire archive into the X-Force Legacy Lua directory (default `C:/X-Folder/lua`). Load **`AuroraUI_Legacy.lua` only**. The sibling `auroraui_legacy/` directory must stay intact. Do not load both editions simultaneously. If installed elsewhere, the entry point detects its own directory when the host exposes it; otherwise adjust `PROJECT_ROOT` at the top of the loader.
3. Open with F7 or LB + RB. The X-Force submenu is `AuroraUI`; a fresh script load always starts on Overview.
4. If sprites fail in the live Legacy host, disable **Native textures** from X-Force's AuroraUI submenu before opening the overlay. The rectangle renderer remains available. The sprite wrapper's 11-argument form is verified in the mock only, not in a live Legacy game session.

## Navigation

| Input | Function |
| --- | --- |
| F7 / LB + RB | Open or close |
| Arrows / D-pad | Navigate; up/down repeats when held |
| Right | Enter submenus or move across paired tiles; adjust steppers |
| Left | Return to parent when not adjusting a slider or moving between tiles |
| Enter / A | Select; open named selectors |
| Backspace / B | Back (Backspace deletes search text inside a dropdown) |
| Escape | Close the dropdown or overlay |
| Page Up / Page Down, LB / RB | Jump through content or pages |
| F10 | Find page while the menu is open |
| Mouse | Click, wheel scroll and drag the title bar |
| Dropdown typing | Filter choices; Enter confirms |
| Dropdown X / Y | Controller character editor / clear filter |
| Character editor | D-pad up/down chooses character, right appends, left deletes; A finishes editing, B cancels the popup |

## UI features

- Twelve pages: Overview, Player, Vehicles, Businesses, Cargo, Heists, Casino, Online, Settings, World, Extras and Find. Cargo stays separate to preserve the Legacy page architecture. World and Extras are additional navigation to existing Legacy modules, not new gameplay implementations.
- Native gradient surfaces, rounded panels and switches, accented focus indicators, sidebar sprites and fallback icons, five palettes (Aurora, Ocean, Rose, Violet, Midnight), title bar and scale controls.
- Six business cards per Overview window, stock rings, supply bars, previous/next paging and automatic focus visibility. Compact mode uses linear gauges for lower cost.
- Searchable selectors based on the existing named-slider metadata. Selection resolves the current row again and applies only after confirmation; the side arrows still work as steppers. Rows without a safe formatter retain the existing steppers.
- Find has 43 indexed destinations; favorites and recent destinations last for the current script session. F10 opens Find. Its route callbacks navigate only to existing pages/submenus.
- The three GTA input groups are disabled per frame while the overlay is active when the bulk API is available. The fallback disables a selected set of actions in all three groups, rather than guaranteeing full coverage. The host menu takes precedence. The HUD hiding setting is independent.
- Appearance settings persist in `auroraui_legacy/config/auroraui_legacy_ui_settings.txt`. The loader imports a valid previous settings file from beside the entry point if the new file does not exist. Existing standalone outfit, model and visual-profile filenames and their working-directory behavior are unchanged. Existing v7.18 appearance profiles remain compatible; their first three color indices are preserved. The startup page is not persisted.

## Implementation references

The entry point discovers the project root, validates the module set, registers with X-Force and starts the runtime. `auroraui_legacy/init.lua` creates a fresh instance, and `core/context.lua` isolates shared module bindings from host globals. The business and heist modules each have their own private context. The module hierarchy follows the Enhanced namespace convention, with Legacy-specific implementations.

```text
AuroraUI_Legacy.lua
auroraui_legacy/
├── init.lua
├── config_store.lua
├── notifications.lua
├── ui_input.lua
├── ui_navigation.lua
├── ui_renderer.lua
├── ui_render_budget.lua
├── ui_selectors.lua
├── ui_trace.lua
├── core/
├── config/
├── businesses/
├── casino/
├── heists/
├── online/
├── pages/
├── player/
├── vehicles/
└── world/
```

| Area | Module and source symbols |
| --- | --- |
| Bootstrap | [init.lua](auroraui_legacy/init.lua), `new`, `preflight` |
| Runtime lifecycle | [core/loop.lua](auroraui_legacy/core/loop.lua), `run`, `setup` |
| Shared state | [core/state.lua](auroraui_legacy/core/state.lua), `core/session.lua` |
| Themes and preferences | [config_store.lua](auroraui_legacy/config_store.lua), `state.ui.load_config`, `state.ui.save_config` |
| Native drawing | [ui_renderer.lua](auroraui_legacy/ui_renderer.lua), `round`, `state.ui.sprite`, `render` |
| Overview | [pages/overview.lua](auroraui_legacy/pages/overview.lua), `overview_rows`, `render_overview` |
| Render budget | [ui_render_budget.lua](auroraui_legacy/ui_render_budget.lua), `observe`, `peaks` |
| Selectors | [ui_selectors.lua](auroraui_legacy/ui_selectors.lua), `state.ui.open_popup`, `state.ui.commit_popup`, `state.ui.render_popup` |
| Navigation | [ui_navigation.lua](auroraui_legacy/ui_navigation.lua), `content_step`, `sync_selection`, `back` |
| Input / HUD | [ui_input.lua](auroraui_legacy/ui_input.lua), `input`, `poll_controller`, `capture_gameplay` |
| Find | [pages/find.lua](auroraui_legacy/pages/find.lua), `state.ui.goto_route`, `state.ui.find_rows` |
| Settings | [pages/settings.lua](auroraui_legacy/pages/settings.lua), `settings_rows` |
| Logging | [ui_trace.lua](auroraui_legacy/ui_trace.lua), `new`, `guard`, `action`, `sample` |
| Business features | [businesses/runtime.lua](auroraui_legacy/businesses/runtime.lua), with independent snapshot, resupply, transport, factory, nightclub, cargo, safes, sales, automation, controls and reports modules |
| Heists | [heists/planning.lua](auroraui_legacy/heists/planning.lua), [heists/finale.lua](auroraui_legacy/heists/finale.lua) |
| Casino | [casino/runtime.lua](auroraui_legacy/casino/runtime.lua), `P.casino`, `P.casino_tables` |
| Player | [player/runtime.lua](auroraui_legacy/player/runtime.lua), [player/character.lua](auroraui_legacy/player/character.lua) |
| Vehicles | [vehicles/runtime.lua](auroraui_legacy/vehicles/runtime.lua), `vehicles_root`, `tuning` |
| Online / locations | [online/runtime.lua](auroraui_legacy/online/runtime.lua), [world/locations.lua](auroraui_legacy/world/locations.lua) |

Each factory is initialized only once per runtime instance. No native wrappers or offsets are imported from the Enhanced release. Data catalogs are separate Lua modules. The port does not introduce new game actions.

## Diagnostics

Settings > Render diagnostics displays submitted rectangle, sprite and text calls, peak geometry, texture status and quality. The adaptive targets are 180 sprites, 220 rectangles, 60 texts and 400 combined geometry submissions; these are conservative soft targets, not measured engine limits. Text counts are diagnostic; functional labels are not removed to meet a target. Native sprite submission does not establish that the game rendered the sprite. Under load, quality switches after three pressure frames and recovers with hysteresis.

Local logs `auroraui_legacy/config/legacy_ui_crash_trace.log` and `auroraui_legacy/config/legacy_ui_crash_trace.previous.log` are rotated at startup and capped at 256 KiB each. They contain sampled frame stages, page and selector changes, action start/end, callback exceptions and first sprite calls. Settings > Verbose debug logging increases trace frequency. Native crashes may leave only the last breadcrumb. File I/O errors disable persistent tracing without requiring the game to exit.

## Validation and limitations

- All 49 Lua files (48 modules and one entry point) passed Lua 5.4 parsing.
- The modular mock suite matched the previous standalone build’s output exactly, including draw counts.
- Root loader tested from a different working directory: module resolution, registration, submenu and first frames.
- Independent runtime instances and private context bindings tested.
- Mocked root rendering of all 12 pages at Smooth, Balanced and Compact passed.
- Six synthetic Overview cards: Smooth 133 rectangles / 152 sprites / 60 text (285 geometry); Balanced 119 / 128 / 60 (247 geometry); Compact 131 / 55 / 60 (186 geometry).
- All five palettes and rectangle-only fallback passed. Compact fallback: 167 rectangles / 0 sprites / 66 text; the text target can be exceeded in fallback.
- Keyboard and controller selector input, route navigation, config persistence, adaptation/recovery and bulk capture calls tested in mocks.
- Live X-Force Legacy rendering, native sprite argument compatibility, gameplay input capture and HUD suppression remain unverified. The port retains the Legacy row-oriented layout, so it is not a pixel-identical copy of Enhanced's independently implemented panels. Enhanced-only gameplay features are not part of this UI port.

## Source attribution

The retained Legacy source contains references to Samurai’s Scripts v2.0.4 (xesdoog and contributors), CasinoPacino (gir489/spankerincrease) and Ultimate Menu Legacy. Existing attribution comments are retained in the applicable modules; the included GPL-3.0 text pertains to GPL-derived reference material.
