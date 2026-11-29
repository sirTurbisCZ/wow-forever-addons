# BetterBackpack guide

Czech version: [GUIDE.cs.md](GUIDE.cs.md) · Reference: [README.md](README.md)

## What it is

BetterBackpack replaces the combined bag window with one window where your items are sorted into labelled groups called lanes (Junk, Consumables, Gear and so on). It also gives you one-click selling of junk, a Trash lane that destroys items, search, and item level / BoE labels.

It has no minimap button, does not support selling at the auction house yet and does not replace single-bag windows opened from the bag bar.

## First five minutes

1. Install check: at character select, open AddOns and make sure **BetterBackpack** is enabled. A NEWLY installed addon needs a full game restart; for later updates `/reload` is enough. At login you should see `[BetterBackpack] v1.7.1 · /bb`.
2. Press **B** (or type `/bb`). Your bags open as one window with lanes. Click a lane header to collapse or expand it.
3. Open the settings with `/bb settings` or the gear button on the bag (also in the addon list of the minimap's addon button, and as the **Open settings** button under Options > AddOns > BetterBackpack). Left side: Lanes, Custom lanes, Trash, Lane rules, Features. No setting needs a `/reload`.
4. Worth changing now: in **Features** switch on **Auto-sell grey items at vendor** if you want grey items sold automatically (off by default), and in **Lanes** untick lanes you do not want (their items go to Other).
5. Check: press **B** again to close, then visit any vendor and look for the **Sell** button on the Junk lane header.
<!-- screenshot: bag window with lanes, gear button and Junk header with Sell button -->

## Recipes

### I want to open my bags and understand the layout
1. Press **B** or `/bb`.
2. Items are grouped in lanes: Junk, Consumables, Recipes, Materials, Gems, Gear, Quest, Keys, Containers, Other. Trash is off by default.
3. Click a lane header to collapse it. `Esc` closes the bags first.

If it does not work: B opens Blizzard's bags? Another bag addon is active, or the key was not bound yet (logged in during combat); run `/bb bagkey` (`override keys=` should be 1 or more).

### I want to move an item to another lane
1. Pick up the item and drop it on the header of the target lane (or on an item in that lane).
2. The item stays in its slot; the choice is remembered for this character.
3. Drop it on its natural lane again to forget the rule.
4. To remove a rule later: `/bb settings` > **Lane rules** > **Remove** next to the item (or **Remove all**). The item returns to its default lane.

In combat the lane is learned only after combat.

### I want to create my own lane
1. `/bb settings` > **Custom lanes** > **New lane**, type a name (or `/bb custom add <name>`).
2. Drag items onto the new lane header.
3. Rename or delete it in the same section; its items go back to their default lanes.

### I want to pin an item I do not have yet
1. Type `/bb pin <itemID>` (or hold the item on the cursor / hover it and type `/bb pin`).
2. A red ghost for it appears in the bag; click the ghost to unpin. It reserves no slot.

### I want to sell junk at a vendor
1. Open a vendor window. Out of combat, the Junk lane header shows a small **Sell** button.
2. Click **Sell** (same as Ctrl+Shift+right-click on the header). Its tooltip shows what is sold and the sell value.
3. Chat prints `Sold N items for Xg Ys Zc`; `(N unknown)` means some item data was not loaded yet.
4. Plain right-click sells one item; Shift+right-click on a merged icon sells all its stacks.

The Junk lane sells everything in it, whatever its quality, so check it first. Other lanes skip quest items and green or better when bulk-moved; the Trash lane is never sold.

### I want to destroy items for good (Trash lane)
1. `/bb settings` > **Lanes**, tick Trash (off by default).
2. Drop an item on the Trash header and confirm. It is destroyed, and future loot of the same item is destroyed on your next click in the bag. Cannot be undone.
3. See or undo the list in **Settings > Trash**; **Keep** removes an item from it.

Never destroys quest items, green or better items or the Hearthstone. Works out of combat only. To sell instead, use Junk.

### I want to search or show one lane
1. Type in the search box of the bag, or `/bb search <text>` (name or item id; `/bb search` alone clears).
2. `/bb filter <lane>` shows one lane (lane keys such as `junk`, `consumable`, `gear`); `/bb filter all` shows all.
3. An empty result shows `Nothing matches`.

### I want to split a stack and trade only a part
1. Shift+click the stack and enter the amount; the new stack is on your cursor.
2. Click the gold **+ drop in free slot** button at the bottom of the bag, or click anywhere in the bag window. It lands in the first free slot.
3. The split-off stack stays its own icon, so you can drag just that part into the trade window. It merges again after its count changes or after `/reload`.

### I want to use and move items in combat
1. **B** opens the bag in combat (a bag never opened this session cannot be built in combat).
2. Right-click uses an item; left-click picks up, drops and swaps.
3. **B** again closes it. **Esc** also works in combat: it closes the open bag first, and Blizzard's other windows still close. Without the bag open, Esc opens the game menu as usual.
4. Not in combat: sorting (`/bb sort`), Trash, Reset to defaults, the Sell button, lane teaching, moving the bag window (`/bb resetpos` in combat waits until combat ends).

If it does not work: after a login or `/reload` made in combat **B** opens Blizzard's bag instead, because ours was not built yet; `/reload` out of combat once. See "Limits and good to know" for the closed-bag limitation.

### I want to see what the bag did in combat
Use this when the bag acted oddly during a fight (it did not open, a click did nothing, the game said "Interface action failed").
1. After the fight type `/bb combat`. Chat prints a timeline of the last 40 combat events: combat start and end, bag opened or closed, Esc, the re-check after combat and any action the game blocked. Each line shows the state of the bag and the slot buttons at that moment.
2. To copy it, type `/bb combat copy`: a window with the same text opens; press Ctrl+C and paste it into an issue. `/bb combat clear` empties the timeline.
3. **Report a problem** in the settings contains the same text. It has no item, lane or character names.
4. Expected result: normal fights show few lines and `blocked=0`. `/bb slots` also prints `esc=ok` (our Esc handler works) and `blocked=` (actions the game refused).


### I want to check that the bag works in my game
1. Out of combat (some checks are skipped in combat) type `/bb selftest`.
2. It prints the wiring checks and then one PASS, FAIL or SKIP line each for: slot buttons take clicks after combat, our Esc handler (`esc=ok`), blocked actions (0), whether Blizzard's bag functions are untainted (**Blizzard bag globals**, **bank-open path untainted**: a FAIL names the addon that replaced one), and the game functions the bag needs (`DeleteCursorItem`, `C_Container.PickupContainerItem`, readable item fields). The last line is a summary.
3. It only reads: it does not sell, move or destroy anything.
4. `esc=replaced` or an Esc FAIL means another addon wraps Esc after ours: press Esc once and run `/bb selftest` again. If a line still says FAIL, paste the whole output into an issue.

### I want to move many items to bank, mail or auction
1. Open the bank or a mailbox.
2. Ctrl+Shift+right-click a lane header to move the whole lane. At the bank it stops at the first slot that did not change.
3. Plain right-click attaches one item to mail; Shift+right-click on a merged icon moves all its stacks.

Selling at the auction house is not supported yet: Forever has only the new auction house window, so BetterBackpack does nothing there. A right-click uses the item as usual and nothing is picked up. Put auction items up with the game's own auction window.

### I want stacks merged (or not)
`/bb merge` toggles, `/bb merge on` / `off` sets it. Same as **Visual stack merge** in Features. Only the display changes.

### I want item level and BoE texts on or off
Settings > **Features**: **Show item level on weapons and armor** (top-left of the slot) and **Show BoE on unbound bind-on-equip gear** (gold BoE, green or better). In combat only values already seen appear.

### I want to change the language
`/bb lang auto`, `/bb lang en` or `/bb lang cs`, or the **Language** button in Features. Auto means Czech with a Czech client or with CzechForever.

### I want to reset everything
Settings > **Reset to defaults**, click twice (the first click asks `Really reset?`). Same as `/bb reset`; it resets this character only and keeps your language. `/bb reset all` wipes every character.

### I want to report a problem
Settings > **Report a problem**, copy the text and paste it into an issue (see below).

## Settings explained

All apply at once, no `/reload`. Hover a checkbox for a one-line tip.

| Section | Option | Default | What it does |
|---|---|---|---|
| Lanes | one checkbox per lane | all on, Trash off | Off lanes spill into Other. Other is always on. |
| Custom lanes | New lane, Rename, Delete | none | Your own lanes. |
| Trash | Don't ask again (skip all destroy confirms) | off | Skips the confirmation. Lists what this character destroys; Keep restores. |
| Lane rules | Remove, Remove all | none | Items you taught by dragging. |
| Features | Show item level on weapons and armor | on | Number in the slot corner. |
| Features | Show BoE on unbound bind-on-equip gear | on | Gold BoE. |
| Features | Visual stack merge | on | One icon with the total count. |
| Features | Auto-sell grey items at vendor | off | Per character, when a vendor opens. |
| Features | Auto-sell: include Junk lane (non-grey) | off | Also sells the rest of the Junk lane. |
| Features | Dense layout (more columns) | off | Tighter layout. |
| Features | Language | Auto | Auto / English / Čeština. |

Features also has a drop area for items that are always sold at a vendor (this character).

## Commands

| Command | What it does |
|---|---|
| `/bb` | Open or close the bags |
| `/bb settings` | Settings window |
| `/bb search <text>` | Filter by name or id |
| `/bb filter <lane or all>` | Show one lane |
| `/bb pin <itemID>` | Toggle a ghost pin |
| `/bb custom add <name>` / `del <id>` | Create or remove a custom lane |
| `/bb assign <itemID> <lane or clear>` | Set or clear a lane rule |
| `/bb merge [on or off]` | Stack merge |
| `/bb sort` or `/bb tidy` | Tidy (out of combat) |
| `/bb layout [lanes or dense]` | Layout mode |
| `/bb resetpos` | Put the bag window back at its default position |
| `/bb combat` / `/bb combat copy` / `/bb combat clear` | Combat timeline (diagnostics): print, show in a copy window, empty |
| `/bb selftest` | Check that the bag works in this game (diagnostics, read-only) |
| `/bb lang auto/en/cs` | Language |
| `/bb reset` / `/bb reset all` | Reset this character / everything |
| `/bb safe` / `/bb on` | Give the bags back to Blizzard / resume |
| `/bb help` | Full list |

Diagnostics only: `/bb combat` and `/bb selftest` (see the recipes above), `/bb dump`, `/bb bagkey`, `/bb slots`, `/bb bags`, `/bb frame`, `/bb debug`, `/bb trashtest` (destroys one grey stack). Also `/bb stack` (merge partial stacks, out of combat) and `/betterbackpack` as an alias of `/bb`.

## When something does not work

1. Is BetterBackpack enabled at character select?
2. Newly installed? Restart the game fully. Updated? `/reload`.
3. In combat? See below.
4. Another bag addon (for example BagShelves or CombinedBags) running? Disable it; `/bb bagkey` shows whether B is bound to our bag and whether any Blizzard bag function is tainted.
5. Odd layout or errors: `/bb safe` gives the bags back to Blizzard; `/bb on` resumes. An item "missing"? `/bb assign <itemID> clear` and check Lane rules.
6. Version: the settings footer, the login line, or `/bb help` (last line).
7. Report: Settings > **Report a problem**, paste the text (versions, locale, settings; no item names) into an issue at https://github.com/sirTurbisCZ/wow-forever-addons/issues and say what you did and what you expected.

## Limits and good to know

- A bag you close in combat stays invisible but still takes clicks until combat ends.
- Logging in or reloading in combat before the bag was built: B opens Blizzard's bag.
- Item level and BoE labels for new items appear after combat.
- Selling at the auction house is not supported yet (Forever has only the new auction house window); BetterBackpack does nothing there.
- The bag acts oddly in combat? Type `/bb combat` after the fight (or `/bb combat copy` to get the text in a window) and paste it into an issue; **Report a problem** contains it too. It lists the last combat events with the state of the bag and slots, and any action the game blocked.
- Combat behaviour is described from the code and tests, not every case was confirmed in the live game; report anything odd.
- Where the search box and gear button sit exactly is not described here (no screenshots).

## Troubleshooting

- **B opens Blizzard's bag:** another bag addon is active (BagShelves, CombinedBags), or you logged in during combat. Disable the other addon, `/bb bagkey` (`override keys=`), then `/reload` out of combat.
- **No window at all after `/bb safe`:** `/bb on` resumes.
- **Bag misbehaves in combat:** after the fight `/bb combat copy`, paste the text into an issue; run `/bb selftest` too.
- **Esc does not close the bag:** `/bb slots` shows `esc=`; `replaced` means another addon took over Esc. Press Esc once and run `/bb selftest`.
- **Item missing or in the wrong lane:** `/bb assign <itemID> clear`, or Settings > **Lane rules** > **Remove**.
- **Item not sold with Ctrl+Shift lane click:** outside the Junk lane quest and green or better items are protected; drag it into Junk first.
- **Nothing happens when selling at the auction house:** not supported yet, by design.
- **Errors:** `/felog` if ForeverErrorLog is installed; click Copy for GitHub issue. Otherwise Settings > **Report a problem**.
