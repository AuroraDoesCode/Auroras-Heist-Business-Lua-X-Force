# AuroraUI

AuroraUI is a Lua menu for GTA V Enhanced, built for X-Force. The idea behind it is pretty simple: bring a bunch of useful tools together in one place without having to jump between different scripts and menus.

It's an ongoing project, with a big focus on making the interface feel consistent and easy to use. Most of the menu is built using GTA's own HUD rendering, and you can use it with a mouse, keyboard or controller.

## Installation

1. Extract the ZIP into your X-Force Lua folder (usually `C:/X-Folder/lua`).
2. Make sure `AuroraUI.lua` and the `auroraui_enhanced` folder are next to each other.
3. Load `AuroraUI.lua` through X-Force.
4. Press **F7** or **LB + RB** to open the menu.

You don't need any previous AuroraUI releases to install the full build. If you're updating, unload the old script first and back up any presets or settings you want to keep.

This edition is for GTA V Enhanced, not Legacy. If you're using a custom Lua directory and the script can't find its files, check `PROJECT_ROOT` in `AuroraUI.lua`.

## What can you do with it?

- **Overview** — see your businesses, stock, supplies and properties in one place.
- **Player** — customise your character, change outfits, animations and walking styles.
- **Vehicles** — browse vehicle models, customise vehicles and save designs for later.
- **World** — spawn objects, build your own constructions and save them as blueprints.
- **Businesses and Heists** — access planning tools, mission-related options and business information.
- **Casino** — calculators and record-keeping tools.
- **Online** — session information and diagnostics.
- **Extras** — local records, ledger and workspace tools.
- **Settings and Find** — change the look of the menu, manage favourites and search for options.

### Object Studio

Object Studio lets you build things using GTA's own object models. You can preview a placement before committing to it, adjust its position and rotation, and save arrangements as reusable blueprints.

Previews are translucent and have no collision, so you can move things around without getting in your own way. Once confirmed, objects become solid by default. Each spawned object has its own reference, which means you can still edit or delete it even after removing the original blueprint.

Objects are currently local to your game. References last until the script is unloaded, and not every model has usable collision geometry.

## Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Open / close | F7 | LB + RB |
| Navigate | Arrow keys | D-pad |
| Select | Enter | A |
| Back | Esc | B |
| Scroll | Page Up / Page Down | LB / RB |
| Next focus | Tab | X |
| Find | F10 | — |

You can also use your mouse and scroll wheel. In dropdowns, X opens search and Y clears it.

Some settings take effect straight away, while others have a separate Apply or Confirm button.

## Bugs and feedback

AuroraUI is still being worked on, so there will inevitably be things that need fixing or improving. If you run into a problem, include which build you're using, your game and X-Force versions, and what you were doing when it happened. Screenshots are especially helpful for menu issues.

If the script crashes, there may be useful information in `auroraui_enhanced/config/ui_crash_trace.log` or `ui_crash_trace.previous.log` in the same folder. Check for private information before sharing logs.

Game and loader updates can break compatibility. Use the script in permitted environments; it isn't affiliated with Rockstar Games and doesn't guarantee protection from account restrictions.

## Credits

AuroraUI brings together its own interface and integration work with ideas and reference material from other projects. Credit where it's due:

- **Samurai's Scripts (SSV2 Enhanced)** — object and ped catalogues and scene names. Copyright (C) 2026 SAMURAI (xesdoog) & Contributors.
- **Ultimate Menu Enhanced** — development reference.
- **Silent Night (Cherax)** — development reference.
- **NativeDB**, GTA script references and supplied clothing, tattoo, tunable and label catalogues — additional reference material.

### Third-party licences

The bundled `auroraui_enhanced/expansion/objects.lua`, `peds.lua` and `scene_names.lua` catalogues are attributed to Samurai's Scripts and identified in their source notices as GPL-3.0-or-later. The full licence is included in [SSV2_LICENSE.txt](auroraui_enhanced/expansion/SSV2_LICENSE.txt). See also [GNU licences](https://www.gnu.org/licenses/).

Please retain the required copyright notices and licence text when redistributing this material, and comply with applicable GPL source and modification-notice requirements. Other development references are acknowledged above; their licence terms and the licence status of the overall distribution have not been independently verified. These credits do not grant a blanket licence to the project or its dependencies.

## Development

For older builds, detailed changes and technical notes, see [DEVELOPMENT_HISTORY.md](DEVELOPMENT_HISTORY.md).
