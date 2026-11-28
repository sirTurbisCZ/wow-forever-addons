# Seekwell guide

A step-by-step guide for players. The full reference (settings keys, data sources, licences) is in [README.md](README.md). Czech version: [GUIDE.cs.md](GUIDE.cs.md).

## What it is

Seekwell answers "what drops from this mob, and where do I find this item?". Target a mob and press a key to see its drop table, search items and mobs in a browser with a zone map, keep a wishlist and get alerts when something you want shows up. It also learns from your own loot.

It does not bundle drop data (it reads **Tnny's Mob Loot** and optional data addons), has no recipe or gathering sources, and its map spots are approximate and often incomplete.

## First five minutes

1. Check the install: the folder is `World of Warcraft/_forever_/Interface/AddOns/Seekwell/`, enabled at character select. A NEW install needs a full game restart (`/reload` is not enough).
2. At login chat shows `[Seekwell] vX.Y.Z · /sw · Tinny data: yes`. On the very first login there is one extra line about settings. "Tinny data not available" means Tnny's Mob Loot is missing or disabled.
3. Click the spyglass at the minimap (left click opens the browser, right click the settings), or type `/sw`.
4. Worth doing now: set a key (recipe below), install **Tnny's Mob Loot**, and look at **Settings > Data sources** to see what is installed.
5. Check it works: target any mob and use `/sw target`. A panel lists its drops.

## Recipes

### I want to open Seekwell
1. Left-click the minimap button (or `/sw`): the browser opens (Search, Wishlist, Zone).
2. Right-click the button (or `/sw settings`): the settings. **Settings >** and **< Browser** at the bottom switch between the two.
3. Shift+left-click the button: the target panel. Drag the button to move it.

If it does not work: no button? `/sw minimap reset`.

### I want a key for my target's drops
1. Open the settings, page **Target**, click **Set key** (**Nastavit klávesu**). The game's Key Bindings open.
2. Under **AddOns > Seekwell** pick a key for "Show my target's drops". (Cannot open in combat.)
3. Target a mob (or point at it) and press the key. The panel shows the mob and, per item, chance, source, a tick if you own it and a star if wished. The key toggles it; **Escape** closes it.
4. Click a row to star it, right-click for where it drops, Shift+click to link it in chat. The panel works in combat.

### I want to find where an item drops
1. `/sw`, type part of the name in Search (Enter searches at once). Tabs **All / Items / Mobs** show counts.
2. Click the item. The right pane lists mobs that drop it (chance, origin, zones), vendors and quest rewards.
3. **Show on map** pins the hunt on the world map and minimap. **Open world map** opens it (not in combat). **Waypoint to nearest** or **Waypoint** on a row sets a waypoint.
4. Pick another zone above the preview map; **Clear map** removes the pins.

If it does not work: "location not known yet" means no spot is known, see section 7.

### I want to find what a mob drops
1. Search the mob name on the **Mobs** tab and click it: its full drop table shows. Or `/sw find <name>`.
2. Click an item to open it, the star to wish it.

### I want to read the map pins
- Silver dot: a mob spot. Cyan rim: you learned the spot yourself. Violet portal: dungeon entrance. Number: several close spots merged (**Map spot grouping** changes how close).
- Hover for the tooltip, left-click for a waypoint, right-click (world map) hides that mob (`/sw map unhide` brings it back).
- The Map page of the settings shows this legend.

### I want a wishlist
1. Open **Wishlist** in the browser. Type a name, item link or id in the box, e.g. `linen cloth x20`, press **Add**. A link or id always works; a name may need a second try.
2. Star items from the target panel or the item pane too. The box in each row is the wanted amount; a tick means you own enough.
3. **Remove** takes it off. Click a name to open the item. `/sw wish list`.
4. Tooltips of wishlist items get a gold `Seekwell: wishlist 3/20` line.

### I want alerts
1. **Settings > Alerts on** is the main switch (on by default).
2. Wanted mob: a toast when a mob that drops a wished item is your target or under the mouse (once per mob per 60 s). **Add target** adds a mob by hand.
3. Wanted drop: "Got <item>" when you receive a wished item. Wanted roll: "<item> is up for roll". Seekwell never rolls for you.
4. **Also nameplates** (default off) also checks nameplates, but listens to more events. **Test alert** shows a toast.

### I want to see my zone
Open **Zone** (or `/sw zone`): mobs you know here, your kills, wished items obtainable here and vendors learned here.

### I want dungeons
1. In Search click the **Dungeons** tab (or `/sw dungeon [name]`).
2. With **ForeverDungeonJournal**: bosses with loot, quests with rewards, entrance on the map, **Open in DungeonJournal**.
3. Without it: dungeons from the forever-db data appear as "entrance only" pages with a pin and waypoint. Violet pins mark entrances.

### I want more data
1. **Settings > Data sources** shows a check or grey cross per source and how to fix it.
2. **forever-db** data (Forever mobs, items, spawns): put the files into `Interface/AddOns/ForeverDBData/` as the README describes. It loads on the first search or hunt and takes about 60-100 MB of memory. Too much? `/sw fdb off`.
3. **Seekwell_Locations**: Classic spawn spots, install it like Seekwell; `/sw locations on/off`.

### I want to know what it learned, and reset it
Each loot window teaches Seekwell which mob dropped which item (counted once per corpse; item ids, kill counts and zone only). **Learned** page shows the totals. **Clear learned data** or `/sw reset learned` forgets it (asks first on the button).

### I want to share, or change the language
1. Sharing is **off** by default. **Sharing** page or `/sw share on` sends only npc ids, kill counts and item counts to party/raid and guild.
2. `/sw lang auto`, `en` or `cs` (or the **Language** button on Settings). Auto is Czech with a Czech client or CzechForever.

## Settings explained

Open with right-click on the minimap button. No option needs `/reload`. Hover for a tip.

| Option | What it does | Default |
|--------|--------------|---------|
| Show the minimap button | The spyglass | on |
| "Drops from" lines on item tooltips / Tooltip sources | Lines on item tooltips, 1-5 | on / 3 |
| Show "Seekwell: wishlist 3/20" | Gold wishlist line | on |
| Wishlist: leave items I already own out of alerts and hunts | Owned items ticked, ignored | on |
| Alerts on | All toasts | on |
| Language | Auto / English / Czech | Auto |
| Advanced: Skip ours when the tooltip already has a "Drops from" list | No double lines | on |
| Include Classic estimates | Grey estimates from Classic data | on |
| Hide quest items in drop lists | | off |
| Learn drops from my loot windows | Learning | on |
| Share learned data with group / guild | Sharing | off |
| Also nameplates (more events) | Nameplate alerts | off |
| Use the ForeverDB data addon | Loads forever-db (60-100 MB) | on, if installed |
| Map spot grouping (yards) | Merge radius, 10-100 | 40 |
| Debug output in chat | Diagnostics | off |

Other pages: **Alerts** (also wanted drop, Remove from wishlist when looted: off, Play a sound: off, Once per mob every (s): 60), **Map** (pins on the world map and minimap, Minimum drop %: 0, **Hunt wishlist**, **Clear hunt**), **Zone** (Learn vendors, Learn quests: on), **Forever** (ForeverDungeonJournal, forever-db, Learn dungeon entrances). **Reset to defaults** needs two clicks within 3 s and keeps the wishlist and learned data.

## Commands

| Command | What it does |
|---------|--------------|
| `/sw` | Open or close the browser |
| `/sw settings` | Settings |
| `/sw target` | Drops of your target |
| `/sw find <name>`, `/sw browse [text]` | Open a result, or search |
| `/sw wish add/qty/del/list` | Wishlist |
| `/sw hunt <item/mob>`, `/sw hunt off` | Pins on the maps |
| `/sw zone`, `/sw dungeon [name]` | Zone page, dungeons |
| `/sw alert on/off/test/status` | Alerts |
| `/sw fdb on/off/status`, `/sw locations on/off` | Data addons |
| `/sw share on/off/status/clear` | Sharing |
| `/sw lang auto/en/cs` | Language |
| `/sw reset`, `/sw reset learned` | Reset settings / learned data |
| `/sw minimap on/off/reset` | Button |
| `/sw status`, `/sw probe`, `/sw selftest`, `/sw perf`, `/sw dev on/off` | Diagnostics |

## When something does not work

1. Is Seekwell enabled at character select? Was the game restarted after a NEW install? `/reload` after an update.
2. `/sw status` shows the version, data sources, learned data.
3. No drop data: enable **Tnny's Mob Loot** at character select. Check Settings > Data sources.
4. Key does nothing: **Set key** again. Slow looting: `/sw fdb off`, `/sw perf`.
5. Mob shows "game hides this unit's identity": the game blocks it there.
6. Report: **Settings > Report a problem**, copy the text (Ctrl+C), paste it into an issue at https://github.com/sirTurbisCZ/wow-forever-addons/issues. It holds no personal data.

## Limits and good to know

- Written from the code; not every step was tried in the game.
- Positions come only from your own loot and optional Classic spawn data (about 3770 NPCs). Not covered: new Forever mobs without forever-db, Alterac Valley, mobs in dungeons and raids, skinning, world drops. Such items say "location not known yet" until you loot the mob.
- Classic estimates can be wrong for Forever. Unknown chances show "—"; Seekwell never invents one.
- Shared data is shown only once it covers 5 kills.
- Some names stay English. Combat blocks opening the world map, Key Bindings and data loading; the target panel works.

<!-- screenshot: browser with item detail and zone map -->
