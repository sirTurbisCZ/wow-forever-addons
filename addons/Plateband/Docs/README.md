# Plateband

New here? Read the guide: [GUIDE.md](GUIDE.md) / [GUIDE.cs.md](GUIDE.cs.md)

Aura row for **World of Warcraft Forever** nameplates: one clean row of the effects that matter, directly above the unit name.

## Install

1. Download `Plateband-*.zip` from [Releases](https://github.com/sirTurbisCZ/wow-forever-addons/releases).
2. Extract so the folder is exactly `World of Warcraft/_forever_/Interface/AddOns/Plateband/` (the `.toc` must be inside it).
3. Enable **Plateband** at character select if needed.
4. A newly installed addon needs a **full game restart** (a `/reload` is not enough). Expect `[Plateband] v… · /pb` at login.

Optional: install **Forever Error Log** so Lua errors land in `/felog`.

Problems or ideas: [Issues](https://github.com/sirTurbisCZ/wow-forever-addons/issues).

## What you see

One row of small icons **directly above the name**, left-aligned with the health bar (or right after Blizzard's own debuff icons when they are visible). Each icon has a coloured border, and the kind is also in the shape, so you can tell them apart without the colour (colour-blind safe):

| Colour | Shape | Meaning |
|--------|-------|---------|
| Red | Thin border (1 px) | Debuff |
| Green | Thick border (2 px) | Helpful effect on a friendly unit (HoT, shield, short buff) |
| Gold | Thick border and a small square in the top-right corner | Enemy buff you can dispel or steal |

Icons disappear when the effect expires. Hover an icon for the tooltip of the effect. Clicks pass through, so clicking the plate still targets the unit.

### Rules — what is shown

**Enemy and neutral units** (neutral mobs count as enemies):
- debuffs you cast,
- debuffs cast by other **players or player pets** (party, raid, or strangers fighting next to you),
- buffs of the enemy that you can dispel or steal.

With **My debuffs first** on, enemy plates show only the debuffs you cast; the debuffs of other players are hidden (see Limits below the settings table).

Debuffs cast by NPCs/mobs are not shown.

**Friendly units** (players, party):
- every debuff, whoever cast it, with a total duration of **5 minutes or less** (for example Weakened Soul, poisons, diseases, curses; Resurrection Sickness and hour-long "debuffs" such as Boosted Rest are not shown),
- helpful effects with a **total duration of 60 seconds or less** (HoTs, shields, short buffs).

Food and drink, and long or permanent buffs (hour-long buffs, auras), are never added.

### What Plateband hides

Blizzard's own nameplate **buff** list, the **crowd-control** list beside the bar and (on friendly units) loose native helpful icons are made invisible, because the row already shows what matters. `/pb off` or `/pb merge off` brings them back. Plateband never moves or re-anchors the name or Blizzard's frames.

## Commands

| Command | What it does |
|---------|----------------|
| `/pb`, `/pb settings` | Open the settings window (same as the minimap button) |
| `/pb help` | Help and status |
| `/pb minimap` | Show or hide the minimap button |
| `/pb on` / `/pb off` | Enable or disable Plateband. **The setting is saved** — turn it back on after testing. |
| `/pb merge on` / `/pb merge off` | Aura row on/off (off = Blizzard's nameplate auras only) |
| `/pb size <n>` | Icon size hint (12–32); normally the size follows Blizzard's icons |
| `/pb safe` | Turn the module off and restore Blizzard's lists |
| `/pb reset` | Restore default settings (prints "settings reset") |
| `/pb diagnose` (alias `/pb diag`) | One-line status card of the target plate |
| `/pb tree` | Which frames of the target plate draw aura icons (for bug reports) |
| `/pb dump` | Status, recent errors, last diagnose card |
| `/pb watch on` / `off` | Print the card every ~2 s (off by default) |
| `/pb selftest` | Quick check that the addon is wired correctly, plus checks that need the live client (nameplate AuraContainer, `C_Secrets.ShouldAurasBeSecret`, the aura tooltip API, blocked-action count); each line says PASS, FAIL or SKIP |
| `/pb dev on` / `off` | Developer telemetry (off by default) |
| `/pb lang auto` / `en` / `cs` | Interface language (see Language below) |
| `/pb ac on` / `off` / `status` | The row is drawn by Blizzard's AuraContainer (default **on**): works in combat on friendly units. `off` = the older Lua-drawn row; `status` says whether this client supports the container |

Alias: `/plateband`.

## Settings window

Type `/pb` or left-click the minimap button (drag it to move it; `/pb minimap` hides or shows it).

| Option | Meaning |
|--------|---------|
| Enable Plateband | Same as `/pb on` / `/pb off` |
| Friendly plates | Show the row on friendly and party plates |
| Enemy buffs row | Show dispellable / stealable buffs of enemies (gold border) |
| My debuffs first | Enemy plates show only the debuffs you cast; others are hidden. Default off |
| Hover tooltips | Tooltip when you point at an icon |
| Most icons per row | 1-16 |

Under the options a small **preview** shows the three border kinds with a line each (the same colours and shapes as the real icons: thin red, thick green, thick gold with a corner mark), and every option has a tooltip. The footer shows the version and has two buttons: **Reset to defaults** (click twice within 3 seconds; same as `/pb reset`) and **Report a problem**, which opens a text box you can copy (Ctrl+C) into a GitHub issue: versions, client, locale and your settings as `key=value` lines, no personal data. After a new install Plateband prints `First time with Plateband? Settings: the minimap button or /pb.` once.

Enemy buffs row, My debuffs first and Most icons per row are fixed when a plate's row is built, so the window shows "/reload needed" after you change them; these apply to plates created after a `/reload`, so a `/reload` is needed (nameplate frames are recycled, a row that is already built is not rebuilt). "Enemy buffs row" off also hides the dispellable enemy buffs of the older Lua-drawn row at once.

**My debuffs first, limits:** it asks the AuraContainer for own debuffs only (`HARMFUL|PLAYER`), so the client filter decides, also in combat, and the row then holds only your debuffs (the "sort first" order of a mixed row is not possible with the container). Outside the container row (`/pb ac off`) it filters the icons Plateband paints itself; Blizzard's own debuff icons next to them are not touched. Debuffs whose caster is hidden by the client in combat are not added.

**Settings entry in the game menus:** Plateband is also listed in the **AddOns menu** next to the minimap (click the entry to open the settings window; hover for a tooltip) and under **Options > AddOns > Plateband**, where one **Open settings** button does the same. Both only call Plateband's own window; Plateband never opens the Blizzard options category by code (that causes taint).

## Language

The window, tooltips and chat messages are available in English and Czech. `auto` (default) shows Czech with a Czech game client (`csCZ`) or when the **CzechForever** addon is loaded (it ships fonts with Czech diacritics), otherwise English. Force a language with `/pb lang auto`, `/pb lang en` or `/pb lang cs`, or with the **Language** button in the settings window (Auto / English / Čeština); open windows change at once. Command words, `key=value` diagnostics and the output of `/pb tree`, `/pb dump` and the problem report stay in English.

## Settings (saved variables)

Stored in `PlatebandDB.profile`:

| Key | Default | Meaning |
|-----|---------|---------|
| `enabled` | true | Module on/off (`/pb on`, `/pb off`) |
| `mergeMissing` | true | Show the aura row |
| `mergeFriendPlates` | true | Also on friendly and party plates |
| `auraWatchPlates` | true | Repaint any plate when its auras change (not only the target). Turn off to save CPU; needs `/reload` |
| `gapTooltip` | true | Tooltip on icon hover. Off = icons ignore the mouse (needs `/reload`) |
| `enemyBuffs` | true | Dispellable / stealable enemy buffs (needs `/reload`) |
| `myDebuffsFirst` | false | Enemy plates show only your own debuffs (needs `/reload`) |
| `minimap` | show, angle 230 | Minimap button state |
| `language` | auto | Interface language: `auto`, `en` or `cs` (`/pb lang`) |
| `welcomed` (in `PlatebandDB`, not the profile) | false until the first login | The one-time first-run line has been shown |
| `iconSize` / `maxIcons` | 18 / 12 | Fallback icon size / most icons per row |
| `useAuraContainer` | true | AuraContainer row (`/pb ac on/off`). Falls back to the older row when the client lacks the API |
| `silentTrace`, `autoDiag` | false | Developer telemetry |

## Sending a bug report

Quickest: open the settings window (`/pb`), click **Report a problem**, copy the text (Ctrl+C) into a new [issue](https://github.com/sirTurbisCZ/wow-forever-addons/issues) and describe what you saw. For plate problems add the lines below:

1. Reproduce it with the problem plate **targeted**.
2. Run `/pb diagnose` and `/pb tree` and copy the lines from chat.
3. `/reload` once so SavedVariables are written, then send `World of Warcraft/_forever_/WTF/Account/<Account>/SavedVariables/Plateband.lua` (and `ForeverErrorLog.lua` if installed).

## What it does not do

- No bag UI, party HUD, or full nameplate skin; does not recolor health bars.
- Does not use the combat log.
- Does not move or `ClearAllPoints` the name text or Blizzard's aura frames.

## Troubleshooting

| Symptom | What to try |
|---------|-------------|
| Nothing is shown | `/pb diagnose` → `enabled=true`? If `false`, `/pb on` (an earlier `/pb off` is saved) |
| Addon does not load | Folder name must be exactly `Plateband`; `/reload` |
| A debuff is missing | Check who cast it: debuffs from NPCs are not shown. `/pb diagnose` → `pol=` counts rows kept / no data / unknown type / buff rule / source / error |
| An icon you do not want | `/pb tree` shows which frame draws it; `/pb off` tells you whether it is Plateband's |
| Errors / odd plates | `/pb safe`, then `/felog list` if Forever Error Log is installed |
| Another aura addon on plates | Disable or unlink the other one; Plateband owns the plates' aura row |
