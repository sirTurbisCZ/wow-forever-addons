# Plateband guide

A step-by-step guide for players. The full reference (every setting key, rules, troubleshooting table) is in [README.md](README.md). Czech version: [GUIDE.cs.md](GUIDE.cs.md).

## What it is

Plateband puts one clean row of the effects that matter (your debuffs, other players' debuffs, party HoTs and shields, enemy buffs you can dispel or steal) directly above the name on nameplates. Blizzard's own nameplate buff and crowd-control lists are hidden so the row is not duplicated.

It does not skin nameplates, does not recolour health bars, does not move the name, has no bag or party UI, and does not use the combat log. Debuffs cast by NPCs/mobs are not shown.

## First five minutes

1. Check the install: the folder must be exactly `World of Warcraft/_forever_/Interface/AddOns/Plateband/`, and Plateband must be enabled at character select. A NEW install needs a full game restart (`/reload` is not enough).
2. At login you should see `[Plateband] v0.10.1 · /pb` in chat. A brand-new install also says "First time with Plateband? Settings: the minimap button or /pb."
3. Open the settings window with `/pb` or a left-click on the minimap button.
4. Worth a look now: **Friendly plates** (do you want the row on party members?), **Enemy buffs row** and **Most icons per row**. The defaults suit most players.
5. Check it works: enable nameplates, target an enemy, apply a debuff. A small icon with a red border appears above the name.

## Recipes

### I want to see what the row above the name shows
1. Look at a nameplate with an effect on it: one row of small icons sits directly above the name, aligned with the health bar.
2. Red thin border: debuff. Green thick border: helpful effect on a friendly unit (HoT, shield, short buff). Gold thick border with a small square in the corner: enemy buff you can dispel or steal. The shape tells the kind apart without the colour.
3. Enemies: your debuffs, debuffs of other players and their pets, and dispellable enemy buffs. Friendly units: any debuff of 5 minutes or less, and helpful effects of 60 seconds or less. Food, drink and long buffs are never added.

### I want to open the settings
1. Type `/pb` (or `/pb settings`), or left-click the minimap button. Drag the button to move it.
2. Missing button? `/pb minimap` shows or hides it.

### I want to turn the aura row off or on, or go back to Blizzard's auras
1. Row only: `/pb merge off` (Blizzard's nameplate auras only), `/pb merge on` to return.
2. Whole addon: untick **Enable Plateband** or use `/pb off` / `/pb on`. This is saved, so turn it back on after testing.
3. Panic button: `/pb safe` switches the module off and restores Blizzard's lists. `/pb on` resumes.

### I want friendly plates on or off
1. Open `/pb` and tick or untick **Friendly plates**. It applies at once.
2. Off = the row appears on enemy plates only.

### I want the enemy buffs row on or off
1. Tick or untick **Enemy buffs row (dispellable / stealable)**.
2. The window shows "/reload needed". Type `/reload` for it to apply.

### I want to see only my own debuffs on enemies
1. Tick **My debuffs first** (default off). Enemy plates then show only the debuffs you cast; other players' debuffs are hidden.
2. The window shows "/reload needed". Type `/reload` for it to apply.
3. Limit: the AuraContainer filters own debuffs itself, also in combat, so the row holds only yours (no mixed "mine first" order). With `/pb ac off` it only filters the icons Plateband paints; Blizzard's own debuff icons stay. A debuff whose caster the client hides in combat is not added.

### I want hover tooltips on or off
1. Tick or untick **Hover tooltips**. Off = icons ignore the mouse.
2. Clicks always pass through to the plate, so you can still target the unit.
3. If you change it in combat, it applies when combat ends.

### I want more or fewer icons per row
1. Move the **Most icons per row** slider (1 to 16, default 12).
2. Type `/reload`: rows that are already built are not rebuilt. Plates created after the reload use the new value.

### I want to read the border colours and shapes
1. Open `/pb`. Under the options the preview strip shows the three real borders with one line each: red thin = debuff on the unit, green thick = helpful effect on a friendly unit, gold thick with a corner mark = enemy buff you can dispel or steal.

### I want to find the settings in the game menus
1. Click the **AddOns** button next to the minimap and choose **Plateband**: the settings window opens.
2. Or open **Options > AddOns > Plateband** and click **Open settings**.

### I want to check that the addon works in my client
1. Target an enemy with a visible nameplate, then type `/pb selftest`.
2. Besides the wiring checks it has four checks on the live client, each PASS, FAIL or SKIP: the target plate holds an AuraContainer, the client answers whether auras are secret (`C_Secrets.ShouldAurasBeSecret`), the aura tooltip function exists, and the count of actions the game blocked in this session is 0. A FAIL names the broken fact (for example "target plate has no AuraContainer" or "ADDON_ACTION_BLOCKED count").
3. SKIP means the check needs something first (for example a target with a nameplate).
4. The last chat line is a summary, `selftest pass=N fail=N skip=N`; the lines are also in the session log. Paste a FAIL into an issue (with the output of `/pb diagnose` and `/pb tree`).

### I want to see party debuffs and Weakened Soul in combat
1. Leave **Friendly plates** on. The row is drawn by Blizzard's AuraContainer, which works in combat on friendly units (default).
2. Check with `/pb ac status`. If the client lacks the container, an older row is used, and that one may not read friendly auras in combat.
3. Do not use `/pb ac off` unless asked: it switches to the older row.
4. Not shown: debuffs longer than 5 minutes (for example Resurrection Sickness).

### When plates look wrong
1. `/pb safe` restores Blizzard's lists. Is the problem gone? Then it is Plateband's row.
2. `/pb reset` brings back the default settings.
3. Another nameplate addon (Plater, Platynator, SKTools or similar) may fight for the same auras. Disable its aura display or the addon. Plateband owns the plate's aura row.
4. `/pb tree` lists which frame draws each icon of the target plate.

### I want to change the language
1. `/pb lang cs`, `/pb lang en` or `/pb lang auto`, or click the **Language** button (Auto, English, Čeština).
2. Auto means Czech with a Czech client or when CzechForever is loaded, else English.

### I want to reset everything
1. In the window click **Reset to defaults**; the label becomes "Really reset?" for 3 seconds; click again. Or type `/pb reset`.

### I want to report a problem
1. Target the problem plate. Run `/pb tree` and `/pb diagnose`, and copy the chat lines.
2. Open `/pb`, click **Report a problem**, press Ctrl+C in the box and paste it into a new issue: https://github.com/sirTurbisCZ/wow-forever-addons/issues

## Settings explained

| Option | What it does | Default | /reload |
|--------|--------------|---------|---------|
| Enable Plateband | Aura row on or off (same as `/pb on`/`/pb off`) | on | no |
| Friendly plates | Row on friendly and party plates too | on | no |
| Enemy buffs row (dispellable / stealable) | Gold-border enemy buffs | on | yes |
| My debuffs first | Enemy plates show only the debuffs you cast | off | yes |
| Hover tooltips | Spell tooltip on hover; off = icons ignore the mouse | on | no (in combat: after it) |
| Most icons per row | 1 to 16 | 12 | yes |
| Language | Auto / English / Čeština | Auto | no |

The footer shows the version, **Reset to defaults** and **Report a problem**.

## Commands

| Command | What it does |
|---------|--------------|
| `/pb`, `/pb settings` | Open the settings window |
| `/pb help` | Help and status |
| `/pb minimap` | Show or hide the minimap button |
| `/pb on` / `/pb off` | Enable or disable (saved) |
| `/pb merge on` / `/pb merge off` | Aura row on or off |
| `/pb safe` | Switch off and restore Blizzard's lists |
| `/pb reset` | Default settings |
| `/pb lang auto` / `en` / `cs` | Interface language |
| `/pb size <12-32>` | Icon size hint (normally follows Blizzard's icons) |
| `/pb ac on` / `off` / `status` | AuraContainer row (default on) |
| `/pb diagnose`, `/pb tree`, `/pb dump`, `/pb selftest` | Diagnostics for bug reports |
| `/pb watch on` / `off`, `/pb dev on` / `off` | Diagnostics, off by default |

`/plateband` works as an alias.

## When something does not work

- Is Plateband enabled at character select, and is the folder named exactly `Plateband`?
- Was the game restarted after a NEW install? Use `/reload` after updates.
- Nothing shown: `/pb diagnose` should say `enabled=true`; if not, `/pb on` (an earlier `/pb off` is saved).
- A debuff is missing: NPC-cast debuffs are never shown.
- Odd plates: `/pb safe`, then check other nameplate addons (see above). With Forever Error Log installed, `/felog list` shows Lua errors.
- Version: the login line, the window footer, or `/pb help`.
- Report: the **Report a problem** button, paste its text into https://github.com/sirTurbisCZ/wow-forever-addons/issues and say what you saw.

## Limits and good to know

- Combat: the AuraContainer row is verified in game on enemy and friendly plates in combat. The older row (`/pb ac off`) has combat limits on friendly units.
- Conflicts with Plater, Platynator or SKTools are not tested; the advice to disable their aura display is general.
- Enemy buffs, My debuffs first and icon count need `/reload` because nameplate frames are recycled.
- When the client makes auras secret (in combat), Plateband does not poll them: icons already shown stay and disappear when their stored time is up.
- Command words, `/pb tree`, `/pb dump` and the problem report stay in English even in Czech.

## Troubleshooting

- **No icons:** `/pb diagnose` should say `enabled=true`; if not, `/pb on`. Is Friendly plates on, are nameplates enabled in the game?
- **A debuff is missing:** debuffs cast by NPCs are never shown; friendly units show debuffs of 5 minutes or less only; with **My debuffs first** on, other players' debuffs are hidden on enemies.
- **My debuffs first, Enemy buffs row or the icon count did nothing:** they need `/reload`.
- **No minimap button:** `/pb minimap`, or use the AddOns menu at the minimap or Options > AddOns > Plateband > **Open settings**.
- **Doubled or foreign icons:** another nameplate addon is drawing auras; `/pb tree` shows who draws what, `/pb safe` switches Plateband off for a test.
- **Something is off:** `/pb selftest`, then **Report a problem** and paste both into an issue. Errors: `/felog` if ForeverErrorLog is installed.
