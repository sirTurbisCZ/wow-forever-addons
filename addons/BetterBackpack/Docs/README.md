# BetterBackpack

New here? Read the guide: [GUIDE.md](GUIDE.md) / [GUIDE.cs.md](GUIDE.cs.md)

Category-lane bags for **World of Warcraft Forever** (Interface 16001) that open, close and use items in combat like the game's own bags.

## Install

1. Download `BetterBackpack-*.zip` from [Releases](https://github.com/sirTurbisCZ/wow-forever-addons/releases).
2. Extract so the folder is exactly `World of Warcraft/_forever_/Interface/AddOns/BetterBackpack/` (the `.toc` must be inside it).
3. Enable **BetterBackpack** at character select if needed.
4. A newly installed addon needs a **full game restart** (a `/reload` is enough for later updates). Expect `[BetterBackpack] v… · /bb` at login.

Problems or ideas: [Issues](https://github.com/sirTurbisCZ/wow-forever-addons/issues).

**B** (and the backpack key) opens BetterBackpack instead of Blizzard's combined bags. Clicking a single bag in the bag bar still opens Blizzard's own bag window (keyring and reagent bag included).

## Lanes

Items are grouped into lanes: Junk, Consumables, Recipes, Materials, Gems, Gear, Quest, Keys, Containers, Other, Trash (off by default) and your own custom lanes. Click a lane header to collapse it. The window size is based on the full bag with every lane expanded; search, filter and collapse do not resize it.

**Drag to teach:** pick up an item and drop it on another lane **header** (this also works in combat). The item stays in its slot and the choice is remembered. Drop it on its natural lane's header again to forget, or remove it in Settings → Lane rules. Dropping an item onto another item swaps the two, as in the game's bags. **Everything you teach is saved per character.**

### Junk lane and selling

- Junk holds grey items plus anything you drag into it. The lane is always visible, even when empty, so you can drop items on it.
- **Right-click** is the game's own: a vendor sells, the bank deposits, the mailbox attaches, the auction house puts the item into the sell slot (nothing is posted for you). Nothing is equipped while such a window is open; without one, right-click equips or uses.
- **Merged icon** (several stacks shown as one, the largest in front): right-click moves one stack, and out of combat at a vendor, mailbox or bank the other stacks follow. At a vendor, extra stacks of quest or green and better items outside the Junk lane stay; mail and bank have no such filter.
- **Shift+left-click** splits a stack as in the game's bags (the largest stack of a merged icon); the split stack keeps its own icon.
- **Sell button:** while a vendor window is open (and not in combat) the Junk lane header has a small **Sell** button. It does the same as Ctrl+Shift+right-click on the header; its tooltip shows what it sells and the value.
- **Ctrl+Shift+right-click** on a lane header at a vendor, mailbox or bank moves the whole lane. The **Junk** lane sells everything in it, whatever its quality. Other lanes keep a safety filter (quest items, green or better, unknown quality are skipped). The **Trash** lane is never sold.
- Optional **auto-sell** at the vendor (Settings → Features): grey items per character, optionally the whole Junk lane and items you marked.
- After a bulk sell or auto-sell, chat shows one line: `Sold N items for Xg Ys Zc` (vendor price x stack count of what was really sold; `(N unknown)` when some item info was not loaded yet). The **Junk** lane header tooltip shows `Sell value: Xg Ys` for everything in the lane.

### Trash lane (destroy)

Off by default (Settings → Lanes). Drop an item on the Trash header: it is destroyed, and future loot of the same item is destroyed on your next left-click in the bag.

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

- The bag opens and closes in combat (**B**, the bag bar button, **X**, **Esc**). A closed bag is hidden and takes no clicks.
- Lanes can be collapsed, searched and filtered, and lane rules can be taught by dropping on a header.
- Loot and stack counts show in the open bag during the fight. Nothing is reshuffled: a used-up cell stays as an empty well and a new item goes to the end of its lane (or into a well). The bag is compact again after combat.
- Right-click uses and left-click picks up / drops / swaps items, by the game's own rules.
- **Esc** closes the bag like other game windows; with nothing open it opens the game menu.
- Bags opened by a vendor, mailbox, auction house or bank close with that window if they were closed before.
- Out of combat only: sorting and tidy, destroying in the Trash lane, the bulk header actions, the **Sell** button, the extra stacks of a merged icon, dragging the bag window.
- Item level and BoE labels of new items appear after combat.
- Not yet confirmed in game: mail, the quest mark, loot appearing during combat and `/reload` in combat.

## The new bag and the previous one

The bag is built from the game's own item buttons. The previous bag is still included for now: type `/bb native off`, then `/reload`. `/bb native on` and `/reload` switch back, `/bb native` shows the state. The choice is saved; **Reset to defaults** (`/bb reset`) turns the new bag on again. If the bag does not work at all, `/bb safe` gives the bags back to Blizzard.

The previous bag behaves differently:

- Right-click at a vendor or mailbox is done by the addon, **Shift+right-click** moves all merged stacks, and at the auction house a right-click only picks the item up.
- Dropping an item onto an item of another lane teaches that lane; in combat that waits for the end of the fight.
- In combat the bag is only shown and hidden by transparency: lanes cannot be collapsed and new loot appears after the fight. A bag closed during combat still takes clicks where it was drawn (a right-click can use the item) until combat ends.
- A log in or `/reload` in combat before the bag was built makes **B** open Blizzard's bag.
- The bank bulk deposit moves gear, bags and items with an on-use effect with the cursor instead of "use item", and stops at the first slot that did not change (the same in the new bag).

## Slash commands

| Command | Action |
|---------|--------|
| `/bb` | Toggle bags |
| `/bb on` / `/bb off` | Enable, or restore Blizzard's bags |
| `/bb native on` / `/bb native off` | The new bag, which works in combat (default), or the previous one; applies after `/reload` (`/bb native` shows the state) |
| `/bb slots` | Slot button counters for diagnosing combat use (placed / shown / mouse), the state of the Esc wrapper of the previous bag (`esc=`, `none` with the new bag) and the blocked-action count |
| `/bb combat` | Timeline of the last 40 combat events: bag visible or parked, slot buttons shown / mouse-enabled, pending work, blocked actions, state-driver state; `/bb combat copy` opens it in a window to copy, `/bb combat clear` empties it. The same text is part of **Report a problem**. |
| `/bb sort` / `/bb tidy` | Out-of-combat tidy (`SortBags` plus stack merge) |
| `/bb settings` | Settings panel |
| `/bb stack` | Merge partial stacks in the bags (out of combat) |
| `/bb resetpos` | Put the bag window back at its default position (previous bag: after combat when used in combat) |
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
| `/bb selftest` | Wiring self-check (does not sell or move items); ends with one PASS / FAIL / SKIP line each for the slot buttons after combat, the item buttons of the new bag, the Esc handler, the blocked-action count, whether the Blizzard bag functions are untainted (**Blizzard bag globals**, **bank-open path untainted**), `DeleteCursorItem`, `C_Container.PickupContainerItem` and the readable fields of `GetContainerItemInfo`, and a summary (English) |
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
| The bag itself misbehaves | `/bb native off`, then `/reload`: the previous bag (see above) |
| **B** opens Blizzard's bags | `/bb bagkey` (`override keys=0`: rebind or `/reload` out of combat); another bag addon is probably active |
| Item not sold with Ctrl+Shift lane click | Items outside the Junk lane are protected (quest / green+); drag the item into Junk first |
| An item disappears | `/bb assign <itemID> clear`; check Settings → Lane rules |
| Errors or odd layout | `/bb safe`, then `/felog list` if Forever Error Log is installed |
