# Getting started

A short guide for players of **World of Warcraft Forever**: what each addon does, which ones you need, how to install, update and remove them, where the settings are, how to check that everything loaded and what to do when something breaks. Czech version: [GETTING-STARTED.cs.md](GETTING-STARTED.cs.md).

## What each addon does

| Addon | What it does |
|-------|--------------|
| **BetterBackpack** | Replaces the combined bags with category lanes (Junk, Consumables, Gear, ...), a Junk lane that sells, and an optional auto-destroy Trash lane. The bag opens, closes and uses items in combat like the game's bags. Auctions are not posted for you. |
| **Plateband** | One row of aura icons above each nameplate's name: your debuffs, other players' debuffs, dispellable enemy buffs, short buffs on friends. The border shape also tells the kind (thin = debuff, thick = helpful, thick with a corner mark = enemy buff you can dispel). Option **My debuffs first** shows only your own debuffs on enemies. |
| **Wayfarer** | One minimap button and one settings window: party / raid marks on nameplates, proc icons and timers for every class (mage Arcane Blast meter), one-key fishing, an optional highlight of quest items and gathering nodes. |
| **Seekwell** | Item and mob finder: drops of your target, a search browser with a zone map, a wishlist with alerts, a **Quest items** page (what your quests still need and where it drops), a reminder of wishlist items when you enter a dungeon, learning from your own loot. |
| **Seekwell_Locations** | Optional data for Seekwell: original Classic mob spawn points, so map pins work for mobs you never looted. No window of its own. |
| **ForeverErrorLog** | Collects Lua errors from all addons into one window you can copy into a bug report, with a note on errors that come from Blizzard's combat restrictions and a privacy reminder. |
| **Auctionwell** | Auction house window: search, buy, sell and cancel on your clicks, price history and trend, break-even floor price, a sniper that only alerts, profit and loss, and tooltip advice on gear: vendor, auction or disenchant. |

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
| trade at the auction house and see whether it pays | Auctionwell |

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
| Auctionwell | Open the auction house: the window opens beside the game's one. `/aw` opens the settings. |

## Where to find the settings

Every addon can be reached in three ways. Pick whichever is handy.

1. **Esc > Options > AddOns**, then the addon's name: one **Open settings** button (Czech client: Otevřít nastavení) opens the addon's own window. The page exists only when the game offers it; if it is missing, use the other ways.
2. **The AddOns menu at the minimap** (the button next to the minimap that lists addons): click the addon's entry. Seekwell: left-click opens the browser, right-click the settings.
3. **The addon's own button or command**:

| Addon | Own button | Command |
|-------|------------|---------|
| BetterBackpack | no minimap button; the gear button on the bag | `/bb settings` |
| Plateband | minimap button | `/pb` |
| Wayfarer | minimap button (left-click settings, right-click party marks on / off) | `/wf` |
| Seekwell | minimap spyglass (left-click browser, right-click settings) | `/sw settings` |
| ForeverErrorLog | minimap button | `/felog` (it has no settings window: **Open settings** opens the error window, options are commands) |
| Seekwell_Locations | none | `/sw locations on` / `off` / `status` |
| Auctionwell | coin button at the minimap | `/aw` |

Lost a minimap button? `/wf minimap reset`, `/sw minimap reset`, `/pb minimap` (toggle), `/felog minimap` (toggle).

## Check that everything loaded

1. At login each addon prints one line in chat with its version. With the current releases you should see:
   - `[BetterBackpack] v<version> · /bb`
   - `[Plateband] v<version> · /pb`
   - `[Wayfarer] v<version> · /wf`
   - `[Seekwell] v<version> · /sw · Tinny data: yes` (`Tinny data not available` instead means Tnny's Mob Loot is missing)
   - `[ForeverErrorLog] v<version> · /felog` (it adds `capture OFF (/felog on)` when capture is switched off)
2. Seekwell_Locations prints nothing; `/sw locations status` tells you whether Seekwell sees it.
3. Type `/felog`. The header at the top of the window lists the versions of every loaded addon from this collection (`Addons: ...`). An addon missing from that line did not load.
4. A line is missing? Check that the addon is enabled at character select, that its folder is named exactly like the addon with the `.toc` inside, and that you restarted the game fully after a new install.
5. Versions differ from the list above? You have an older or newer release; update from the [Releases page](https://github.com/sirTurbisCZ/wow-forever-addons/releases).

## If something is wrong

Each addon has a read-only check that tests the pieces inside your running game and prints one PASS, FAIL or SKIP line each and a summary in chat. SKIP only means the check needs something first (for example a target or being out of combat). The output is always English.

| Command | What it checks | Notes |
|---------|----------------|-------|
| `/bb selftest` | the bag wiring, slot buttons after combat, the Esc handler, blocked actions, the game functions the bag needs | does not sell or move anything |
| `/bb combat` (or `/bb combat copy`) | a timeline of the last 40 combat events with the state of the bag | use it after a fight in which the bag misbehaved; `copy` opens a window to copy from |
| `/wf selftest` | the proc spell ids of your class, the combat icon container, the fishing key, a conflicting fishing addon, blocked actions | a FAIL on a proc id means that id is wrong on Forever |
| `/pb selftest` | the wiring and four live checks (nameplate aura container, secret auras, aura tooltip function, blocked actions) | target an enemy with a nameplate first |
| `/sw selftest` | every part of Seekwell, including language, chat link, quest log functions and the AddOns menu entry | WARN is only a hint (for example an optional data source is missing) |
| `/felog selftest` | that a deliberate test error is captured and passed on, and the issue text limits | the test error is removed again |

What to paste into an issue (all of it, in one post):

1. What you did, what you expected and what you saw, and the version line of the addon.
2. The addon's **Report a problem** text (BetterBackpack, Plateband, Wayfarer and Seekwell have the button in their settings window; ForeverErrorLog uses **Copy for GitHub issue** instead).
3. The output of the addon's selftest, copied from chat or as a screenshot of the chat. For a bag problem in combat add the text from `/bb combat copy`.
4. Any Lua error: `/felog`, click the error, **Copy for GitHub issue**.

Before posting publicly check the text for character, guild and realm names. The **Report a problem** texts are built from versions, locale and settings and hold none, but a copied chat line or error text can.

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
| Auctionwell | [GUIDE.md](addons/Auctionwell/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Auctionwell/Docs/GUIDE.cs.md) |

## Optional companions

- **Tnny's Mob Loot**: the drop data Seekwell reads. Without it Seekwell shows only what you looted yourself.
- **ForeverDungeonJournal**: dungeons, bosses and their loot; Seekwell shows them in its Dungeons tab.
- **forever-db** data ([repository](https://github.com/foreverfraddons/forever-db)): a large database of Forever npcs, items and positions that Seekwell can use. See the Seekwell README for how to install it.
- **CzechForever**: Czech user interface and fonts with Czech letters. The addons switch to Czech when it is loaded (or on a Czech client).

## Memory and performance

The forever-db data is large: the loaded tables take roughly 60 to 100 MB of memory, so turn it off with `/sw fdb off` on a small machine. `/sw perf` shows memory and CPU per addon.

## Report a problem

- In game: the settings window of BetterBackpack, Plateband, Wayfarer and Seekwell has a **Report a problem** button that opens a text to copy (Ctrl+C) into an issue. It holds versions, locale and settings, no character, guild or realm names.
- Errors: open `/felog` (ForeverErrorLog), click **Copy for GitHub issue** and paste the text. Its box reminds you to check for character, guild and realm names before posting publicly.
- Then open a new issue on the [Issues page](https://github.com/sirTurbisCZ/wow-forever-addons/issues) and describe what you did and what you saw; see "If something is wrong" above for what else to paste.

## Limits and what is not verified yet

These notes are written from the code, the changelogs and the addons' own tests; not every step has been confirmed in the live game.

- **Wayfarer procs:** the spell ids of the proc icons for every class except the tested mage ones (Clearcasting, Missile Barrage, Presence of Mind) come from a public source and are not verified on Forever. An icon may be missing; `/wf proc auras` while the buff is up shows the real id, please report it. Whether the combat icon container shows your own auras in combat is not verified either.
- **Disenchant advice (Auctionwell):** the chances and materials come from a Classic table and are not verified on Forever.
- **Auction house:** BetterBackpack does not post auctions. A right-click there puts the item into the sell slot, as in the game's bags; you post it yourself.
- **Bag in combat:** while the bag is open, cells keep their place until the fight ends; sorting, destroying and bulk moves wait for the end of combat. Mail and the quest mark are not yet confirmed in the game.
- **Combat restrictions:** in combat the game hides some information from addons (auras, unit identities, "secret values"). Some changes wait for the end of the fight and some things cannot be shown there; ForeverErrorLog marks such errors as a Blizzard restriction.
- **Seekwell:** the dungeon reminder needs ForeverDungeonJournal and its chat link is not confirmed in the game; quest items are found by name, so some show "item not recognised" until you turn on the ForeverDB data (`/sw fdb on`); map positions are incomplete.

## FAQ

**The bag key does nothing, or opens Blizzard's bags.** Another bag addon (for example BagShelves or CombinedBags) is probably active; disable it. `/bb bagkey` shows whether the key is BetterBackpack's. If the bag itself misbehaves, `/bb safe` gives the bags back to Blizzard.

**I installed an addon and nothing happens.** A new addon needs a full game restart, not `/reload`. Also check that the folder is named exactly like the addon and the `.toc` file is inside it, and that the addon is enabled at character select.

**Czech text shows squares or missing letters.** The default game fonts may lack Czech letters. Install CzechForever, which ships fonts with the Czech diacritics. Without it on a non-Czech client the addons stay in English. You can force a language with `/bb lang`, `/pb lang`, `/wf lang`, `/sw lang` or `/felog lang` (`auto`, `en` or `cs`).

**Nameplate marks (P / R) are missing.** Friendly player nameplates must be enabled in the game options (Options > Nameplates), and you must be in a party or raid. A nameplate seen for the first time in combat gets its mark after combat.

**Plateband shows no icons.** `/pb diagnose` with the plate targeted shows `enabled=`. If it says false, an earlier `/pb off` was saved: type `/pb on`. Debuffs cast by NPCs and mobs are never shown.

**Seekwell shows no drops.** Without Tnny's Mob Loot Seekwell knows only what you have looted yourself, so install it (the Seekwell line at login says `Tinny data: yes` or `Tinny data not available`). Some places hide the unit's identity from addons (the game's "secret values"); nothing can be looked up there. Players and pets get a short message instead of a list.

**Seekwell hotkey does nothing.** Click **Set key** on the Target page of `/sw settings`, or set it under Game Menu > Options > Key Bindings > AddOns > Seekwell.

**Quest items says "item not recognised".** The quest log gives only the item's name, and Seekwell looks it up in the game, in Tnny's data and in the ForeverDB data. Type `/sw fdb on` (needs the ForeverDB data addon, see above); "no known source" means Seekwell knows the item but not where it drops.

**A Wayfarer proc icon never appears.** Its spell id may be wrong on Forever. While the buff is up, run `/wf proc auras`, then report the id and name, or tick the buff in Settings > Procs > Buffs I can see now.

**Seekwell uses a lot of memory.** That is the forever-db data. Turn it off with `/sw fdb off`.

**An item disappeared from its lane or sits in the wrong lane.** You probably taught BetterBackpack a rule by dragging it to another lane header. `/bb assign <itemID> clear` removes it, or remove it in Settings > Lane rules. In a bulk sell only the Junk lane is sold in full; other lanes skip quest items and green or better gear.

**There is no minimap button.** Use the addon's reset command: `/wf minimap reset`, `/sw minimap reset`, or `/pb minimap` to toggle Plateband's button.
