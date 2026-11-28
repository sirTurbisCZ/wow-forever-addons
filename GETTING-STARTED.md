# Getting started

A short guide for players of **World of Warcraft Forever**: what each addon does, which ones you need, how to install, update and remove them, and what to do first. Czech version: [GETTING-STARTED.cs.md](GETTING-STARTED.cs.md).

## The addons

| Addon | What it does |
|-------|--------------|
| **BetterBackpack** | Replaces the combined bags with category lanes (Junk, Consumables, Gear, ...), a Junk lane that sells, and an optional auto-destroy Trash lane. |
| **Plateband** | One row of aura icons above each nameplate's name: your debuffs, other players' debuffs, dispellable enemy buffs, short buffs on friends. |
| **Wayfarer** | One minimap button and one settings window: party / raid marks on nameplates, proc icons and timers, one-key fishing. |
| **Seekwell** | Item and mob finder: drops of your target, a search browser with a zone map, a wishlist with alerts, learning from your own loot. |
| **Seekwell_Locations** | Optional data for Seekwell: original Classic mob spawn points, so map pins work for mobs you never looted. |
| **ForeverErrorLog** | Collects Lua errors from all addons into one window you can copy into a bug report. |

### Which do I need?

| I want to... | Install |
|--------------|---------|
| tidy my bags and sell junk quickly | BetterBackpack |
| see debuffs on nameplates | Plateband |
| tell party and raid members apart on nameplates | Wayfarer |
| fish with one key, or see my class procs | Wayfarer |
| know what drops from a mob, or where an item drops | Seekwell (plus Tnny's Mob Loot for data) |
| see mob positions on the map without looting them first | Seekwell + Seekwell_Locations |
| send a useful bug report | ForeverErrorLog |

The addons are independent: install only what you want. ForeverErrorLog is optional for all of them but makes bug reports much easier.

## Install

1. Download the zip of the addon from the [Releases page](https://github.com/sirTurbisCZ/wow-forever-addons/releases).
2. Extract it so that the folder `World of Warcraft/_forever_/Interface/AddOns/<AddonName>/` exists and the `.toc` file is directly inside it (for example `.../AddOns/Plateband/Plateband.toc`).
3. At character select, open **AddOns** and make sure the addon is enabled.
4. A **newly installed addon needs a full game restart**. `/reload` is not enough the first time.

At login you should see a line such as `[Plateband] v... · /pb` in chat. No line means the addon did not load: check the folder name.

## Update

Download the new zip and extract it over the old folder, then type `/reload` in game. A full restart is only needed for a new addon. Your settings are kept.

## Uninstall

Close the game and delete the addon's folder from `Interface/AddOns/`. Its saved settings stay in `World of Warcraft/_forever_/WTF/Account/<Account>/SavedVariables/` (file named after the addon) until you delete that file too.

## First steps

| Addon | Do this first |
|-------|---------------|
| BetterBackpack | Press **B**. Right-click grey items at a vendor to sell them; `/bb settings` opens the settings. |
| Plateband | Target an enemy that has your debuff. `/pb` or the minimap button opens the settings. |
| Wayfarer | Click the minimap button for settings. Enable friendly player nameplates in the game options to see party marks. For fishing, set a key under Settings > Fishing or `/wf fish key F`. |
| Seekwell | Target a mob and use `/sw target` (or set a key with **Set key** in `/sw settings`). `/sw` opens the browser. |
| Seekwell_Locations | Nothing: Seekwell loads it when needed. |
| ForeverErrorLog | `/felog` opens the error window. |

## Full guides

Each addon has a guide with step-by-step recipes, in English and Czech:

| Addon | English | Czech |
|-------|---------|-------|
| BetterBackpack | [GUIDE.md](addons/BetterBackpack/Docs/GUIDE.md) | [GUIDE.cs.md](addons/BetterBackpack/Docs/GUIDE.cs.md) |
| Plateband | [GUIDE.md](addons/Plateband/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Plateband/Docs/GUIDE.cs.md) |
| Wayfarer | [GUIDE.md](addons/Wayfarer/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Wayfarer/Docs/GUIDE.cs.md) |
| Seekwell | [GUIDE.md](addons/Seekwell/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Seekwell/Docs/GUIDE.cs.md) |
| Seekwell_Locations | [README](addons/Seekwell_Locations/Docs/README.md) | (same) |
| ForeverErrorLog | [GUIDE.md](addons/ForeverErrorLog/Docs/GUIDE.md) | [GUIDE.cs.md](addons/ForeverErrorLog/Docs/GUIDE.cs.md) |

## Optional companions

- **Tnny's Mob Loot**: the drop data Seekwell reads. Without it Seekwell shows only what you looted yourself.
- **ForeverDungeonJournal**: dungeons, bosses and their loot; Seekwell shows them in its Dungeons tab.
- **forever-db** data ([repository](https://github.com/foreverfraddons/forever-db)): a large database of Forever npcs, items and positions that Seekwell can use. See the Seekwell README for how to install it.
- **CzechForever**: Czech user interface and fonts with Czech letters. The addons switch to Czech when it is loaded (or on a Czech client).

## Memory and performance

The forever-db data is large: the loaded tables take roughly 60 to 100 MB of memory, so turn it off with `/sw fdb off` on a small machine. `/sw perf` shows memory and CPU per addon.

## Report a problem

- In game: every addon's settings window has a **Report a problem** button that opens a text to copy (Ctrl+C) into an issue. It holds versions, locale and settings, no personal data.
- Errors: open `/felog` (ForeverErrorLog), click **Copy for GitHub issue** and paste the text.
- Then open a new issue on the [Issues page](https://github.com/sirTurbisCZ/wow-forever-addons/issues) and describe what you did and what you saw.

## FAQ

**The bag key does nothing, or opens Blizzard's bags.** Another bag addon (for example BagShelves or CombinedBags) is probably active; disable it. `/bb bagkey` shows whether the key is BetterBackpack's. If you logged in during combat before the bag was built, **B** opens Blizzard's bag until you `/reload` out of combat.

**I installed an addon and nothing happens.** A new addon needs a full game restart, not `/reload`. Also check that the folder is named exactly like the addon and the `.toc` file is inside it, and that the addon is enabled at character select.

**Czech text shows squares or missing letters.** The default game fonts may lack Czech letters. Install CzechForever, which ships fonts with the Czech diacritics. Without it on a non-Czech client the addons stay in English. You can force a language with `/bb lang`, `/pb lang`, `/wf lang`, `/sw lang` or `/felog lang` (`auto`, `en` or `cs`).

**Nameplate marks (P / R) are missing.** Friendly player nameplates must be enabled in the game options (Options > Nameplates), and you must be in a party or raid. A nameplate seen for the first time in combat gets its mark after combat.

**Plateband shows no icons.** `/pb diagnose` with the plate targeted shows `enabled=`. If it says false, an earlier `/pb off` was saved: type `/pb on`. Debuffs cast by NPCs and mobs are never shown.

**Seekwell shows no drops.** Without Tnny's Mob Loot Seekwell knows only what you have looted yourself, so install it (the Seekwell line at login says `Tinny data: yes` or no). Some places hide the unit's identity from addons (the game's "secret values"); nothing can be looked up there. Players and pets get a short message instead of a list.

**Seekwell hotkey does nothing.** Click **Set key** on the Target page of `/sw settings`, or set it under Game Menu > Options > Key Bindings > AddOns > Seekwell.

**Seekwell uses a lot of memory.** That is the forever-db data. Turn it off with `/sw fdb off`.

**An item disappeared from its lane or sits in the wrong lane.** You probably taught BetterBackpack a rule by dragging it to another lane header. `/bb assign <itemID> clear` removes it, or remove it in Settings > Lane rules. In a bulk sell only the Junk lane is sold in full; other lanes skip quest items and green or better gear.

**There is no minimap button.** Use the addon's reset command: `/wf minimap reset`, `/sw minimap reset`, or `/pb minimap` to toggle Plateband's button.
