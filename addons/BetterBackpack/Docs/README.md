# BetterBackpack

New here? Read the guide: [GUIDE.md](GUIDE.md) / [GUIDE.cs.md](GUIDE.cs.md)

Category-lane bags for **World of Warcraft Forever** (Interface 16001) with combat-safe item use.

## Install

1. Download `BetterBackpack-*.zip` from [Releases](https://github.com/sirTurbisCZ/wow-forever-addons/releases).
2. Extract so the folder is exactly `World of Warcraft/_forever_/Interface/AddOns/BetterBackpack/` (the `.toc` must be inside it).
3. Enable **BetterBackpack** at character select if needed.
4. A newly installed addon needs a **full game restart** (a `/reload` is enough for later updates). Expect `[BetterBackpack] v… · /bb` at login.

Problems or ideas: [Issues](https://github.com/sirTurbisCZ/wow-forever-addons/issues).

**B** (and the backpack key) opens BetterBackpack instead of Blizzard's combined bags. Clicking a single bag in the bag bar still opens Blizzard's own bag window (keyring and reagent bag included).

## Lanes

Items are grouped into lanes: Junk, Consumables, Recipes, Materials, Gems, Gear, Quest, Keys, Containers, Other, Trash (off by default) and your own custom lanes. Click a lane header to collapse it. The window size is based on the full bag with every lane expanded; search, filter and collapse do not resize it.

**Drag to teach:** pick up an item and drop it on another lane header (or on an item in that lane). The item stays in its slot and the choice is remembered. Drop it on its natural lane again to forget, or remove it in Settings → Lane rules. **Everything you teach is saved per character.**

### Junk lane and selling

- Junk holds grey items plus anything you drag into it. The lane is always visible, even when empty, so you can drop items on it.
- **Plain right-click** on an item at a vendor sells it; at a mailbox it attaches the item. **Selling at the auction house is not supported yet:** Forever has only the new auction house window, so BetterBackpack does nothing there (a right-click uses the item as usual, nothing is picked up, there is no bulk move).
- **Shift+right-click** on a stacked icon at a vendor or mailbox moves **all** physical stacks of that item.
- **Sell button:** while a vendor window is open (and not in combat) the Junk lane header has a small **Sell** button. It does the same as Ctrl+Shift+right-click on the header; its tooltip shows what it sells and the value.
- **Ctrl+Shift+right-click** on a lane header at a vendor, mailbox or bank moves the whole lane. The **Junk** lane sells everything in it, whatever its quality. Other lanes keep a safety filter (quest items, green or better, unknown quality are skipped). The **Trash** lane is never sold.
- Optional **auto-sell** at the vendor (Settings → Features): grey items per character, optionally the whole Junk lane and items you marked.
- After a bulk sell or auto-sell, chat shows one line: `Sold N items for Xg Ys Zc` (vendor price x stack count of what was really sold; `(N unknown)` when some item info was not loaded yet). The **Junk** lane header tooltip shows `Sell value: Xg Ys` for everything in the lane.

### Trash lane (destroy)

Off by default (Settings → Lanes). Drop an item on the Trash header: it is destroyed, and future loot of the same item is destroyed on your next click in the bag.

- **Per character.** The list of auto-destroyed items belongs to the character.
- A confirmation is asked before destroying (turn it off with "Don't ask again" in Settings → Trash).
- **Settings → Trash** lists everything this character destroys; **Keep** removes an item from the list. Never destroys quest items, green or better quality, or the Hearthstone.
- Works out of combat only.

## Item level and BoE

Weapons and armor show their item level as a small number in the top-left corner of the slot. Green or better gear that is not yet bound and binds when equipped shows a gold **BoE** in the top-right corner. Both labels can be switched off separately in Settings → Features. During combat only values already seen are shown; new items get their label after combat.

## Settings (`/bb settings`)

BetterBackpack has no minimap button. Open the settings with `/bb settings`, with the gear button on the bag, from the addon list of the minimap's addon button, or with the **Open settings** button under Options > AddOns > BetterBackpack.

| Section | What |
|---------|------|
| Lanes | Turn built-in lanes on or off (incl. Recipes and Trash) |
| Custom lanes | Create, rename, delete your own lanes |
| Trash | Destroy confirmation and the list of auto-destroyed items |
| Lane rules | Every item you taught: icon, name, the lane it is in and its default lane, with **Remove** |
| Features | Item level and BoE labels, stack merge display, auto-sell and other toggles |

Long lists scroll with the mouse wheel; the scroll bar appears only when needed. Hover a checkbox for a one-line explanation.

At the bottom of the settings window: the addon version, **Reset to defaults** (click twice: the first click asks `Really reset?`; resets settings and this character like `/bb reset`) and **Report a problem** (opens a text to copy into a bug report: versions, locale and your settings, no item names). The first login prints a one-time hint on how to open the settings.

## Combat

- **B** works in combat: the bag is kept ready (invisible while closed) and shown with alpha only; no protected frames are created or moved. While closed it shows no tooltips.
- **Esc** closes open bags first; the next Esc opens the game menu.
- Bags opened by a vendor, mailbox, auction house or bank close with that window if they were closed before.
- Sorting, tidy and Trash work out of combat only.
- Right-click uses and left-click picks up / drops / swaps items in combat and after it, also when the bag was opened with **B** in combat.
- Known limitation: a bag you close during combat stays invisible but still takes clicks where it was drawn until combat ends (its slot buttons are protected and cannot be hidden in combat). Out of combat a closed bag takes no clicks.
- If you log in or `/reload` in combat before the bag has been built, **B** opens Blizzard's own bag instead.
- The bank bulk deposit (Ctrl+Shift+RMB on a lane header at the bank) moves gear, bags and anything with an on-use effect with the cursor instead of "use item", and stops at the first slot that did not change.

## Slash commands

| Command | Action |
|---------|--------|
| `/bb` | Toggle bags |
| `/bb on` / `/bb off` | Enable, or restore Blizzard's bags |
| `/bb slots` | Slot button counters for diagnosing combat use (placed / shown / mouse / usable), the state of our Esc handler (`esc=ok`) and the blocked-action count |
| `/bb combat` | Timeline of the last 40 combat events: bag visible or parked, slot buttons shown / mouse-enabled, pending work, blocked actions, state-driver state; `/bb combat copy` opens it in a window to copy, `/bb combat clear` empties it. The same text is part of **Report a problem**. |
| `/bb sort` / `/bb tidy` | Out-of-combat tidy (`SortBags` plus stack merge) |
| `/bb settings` | Settings panel |
| `/bb stack` | Merge partial stacks in the bags (out of combat) |
| `/bb resetpos` | Put the bag window back at its default position (after combat when used in combat) |
| `/bb bagkey` | Diagnostic: the hooks, the keys bound to our bag and `issecurevariable` of the Blizzard bag functions (`OpenAllBags: secure (PASS)`; a function another addon replaced is `TAINTED by <addon>`) |
| `/bb bags` | Diagnostic: reagent bag and free-slot counts |
| `/bb frame` / `/bb frame open` | Diagnostic: state of the bag frame (and open it) |
| `/bb debug [on\|off]` | Debug trace to SavedVariables (not chat) |
| `/bb search <text>` | Filter by name or item id (empty clears) |
| `/bb filter <lane\|all>` | Show only one lane |
| `/bb pin <itemID>` | Toggle a ghost pin for an item you do not own |
| `/bb custom add <name>` / `del <id>` | Create / remove a custom lane |
| `/bb assign <itemID> <lane\|clear>` | Set or clear a lane rule for an item |
| `/bb layout [lanes\|dense]` | Layout mode |
| `/bb merge [on\|off]` | Visual stack merge |
| `/bb trashtest` | Check that destroying still works on this client |
| `/bb lang auto/en/cs` | Interface language (see Language) |
| `/bb reset` | Reset settings and **this character** (other characters are kept) |
| `/bb reset all` | Reset everything, every character |
| `/bb safe` | Release to Blizzard's bags |
| `/bb dump` | Status, errors and the action trace tail |
| `/bb selftest` | Wiring self-check (does not sell or move items); ends with one PASS / FAIL / SKIP line each for the slot buttons after combat, our Esc handler (`esc=ok`), the blocked-action count, whether the Blizzard bag functions are untainted (**Blizzard bag globals**, **bank-open path untainted**), `DeleteCursorItem`, `C_Container.PickupContainerItem` and the readable fields of `GetContainerItemInfo`, and a summary (English) |
| `/bb help` | Full list |

Also `/betterbackpack`.

## Language

The interface is available in English and Czech (Čeština). The setting `language` is `auto` by default: Czech is used on a Czech (`csCZ`) client or when the **CzechForever** addon is loaded (it ships fonts with the Czech diacritics; the default fonts of other clients may not show them), English otherwise.

- `/bb lang auto/en/cs` shows or sets the language; **Settings → Features → Language** cycles Auto / English / Čeština. Open windows and the bag are re-labelled at once.
- The choice survives **Reset to defaults** and `/bb reset`.
- Not translated: the commands themselves, the diagnostic commands (`/bb dump`, `selftest`, `slots`, `combat`, `bags`, `frame`, `debug`, `trashtest`) and the "Report a problem" text, which stays English so it can be pasted into GitHub issues. Saved lane keys and item names stay as they are.
- Czech texts are in `Locale/csCZ.lua` (English text -> Czech).

## Notes

- Optional: **ForeverErrorLog** collects Lua errors.
- Do not run next to another addon that replaces the bags (for example **BagShelves** or **CombinedBags**); disable the other one. `/bb bagkey` shows whether the **B** key is bound to our bag (`override keys=`) and whether any Blizzard bag function is tainted. BetterBackpack itself replaces none of them (1.7.2), so the bank, vendor and mail windows stay usable (buying bank slots works).
- The frame position is fixed by the client.
- Bulk and vendor diagnostics (the `ACTION` trace) go to SavedVariables, not chat: `WTF/Account/<Account>/SavedVariables/BetterBackpack.lua`.

## Troubleshooting

| Symptom | What to try |
|---------|-------------|
| **B** opens Blizzard's bags | `/bb bagkey` (`override keys=0`: rebind or `/reload` out of combat); another bag addon is probably active |
| Item not sold with Ctrl+Shift lane click | Items outside the Junk lane are protected (quest / green+); drag the item into Junk first |
| An item disappears | `/bb assign <itemID> clear`; check Settings → Lane rules |
| Errors or odd layout | `/bb safe`, then `/felog list` if Forever Error Log is installed |
