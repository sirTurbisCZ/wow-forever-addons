# BetterBackpack changelog

## Release 1.9.0 — the previous bag removed (#107)

- **Removed (#107):** the previous bag and the `/bb native on|off` command. The bag built from the game's own item buttons, the default since 1.8.0, is now the only one. A saved "off" is ignored. To go back, install 1.8.2 from the releases.
- **Removed (#107):** with it the secure slot buttons, the combat state driver, the transparent "parked" bag and the replacement of `CloseSpecialWindows`; Esc closes the bag through the game's own list.
- **Internal (#107):** `/bb slots`, `/bb combat` and `/bb selftest` no longer report the parts that do not exist.
- Confirmed in game before the removal: loot shows in the open bag during combat, the bag opens after `/reload` in a fight, a closed bag takes no clicks.

## Release 1.8.2 — vendor diagnostic (#112)

- **Fix (#112):** the vendor diagnostic prints the slot of the first item instead of `nil`.
- **Internal (#112):** unused code removed.

## Release 1.8.1 — quest mark in full size (#104)

- **Fix (#104):** the exclamation mark on quest-starting items is drawn like in the game's bags, over the whole slot. Before, the whole overlay was squeezed into a small square, which showed as a tiny box with a tiny mark.

## Release 1.8.0 — the bag works in combat like the game's bags (#99 #100 #101 #102 #103 #104 #105 #106 #107)

**What you will notice (the new bag is the default, #107)**

- The bag opens, closes (**B**, bag bar, X, **Esc**), collapses lanes, searches and filters in combat. A closed bag is really closed: it takes no clicks.
- Loot and stack counts show in the open bag during the fight (#105).
- Right-click is the game's own: a vendor sells, the bank deposits, the mailbox attaches, the auction house puts the item into the sell slot. Nothing is equipped while such a window is open (without one, right-click equips and uses as usual). Auctions are not posted for you.
- A merged icon (several stacks shown as one, the largest in front): right-click moves one stack, and out of combat at a vendor, mailbox or bank the other stacks follow. At a vendor, extra stacks of quest or green and better items outside the Junk lane stay; mail and bank have no such filter.
- **Shift+left-click** splits as in the game's bags (a merged icon: its largest stack), and the split stack keeps its own icon (#103).
- Items that start a quest show the yellow exclamation mark again (#104).

**What is different**

- Dropping an item onto another item swaps them, as in the game's bags. To teach a lane, drop the item on the lane **header** (this also works in combat).
- **Shift+right-click** no longer moves all merged stacks; a plain right-click does.
- Nothing is reshuffled during a fight: a used-up cell stays as an empty well and a new item goes to the end of its lane (or into a well). The bag is compact again after combat.
- Sorting, Trash destroying, the bulk header actions and the **Sell** button work only out of combat.
- `/bb native off` and `/reload` return the previous bag; `/bb native on` and `/reload` bring the new one back. The choice is saved; **Reset to defaults** (`/bb reset`) turns the new bag on again.

**Fixes for the previous bag (`/bb native off`)**

- **#101:** a right-click with a vendor or bank window open no longer equips a wearable item first; at the auction house it only picks the item up.
- **#99:** no more Lua errors when right-clicking an empty or just emptied slot.
- **#102:** a right-click on a merged icon at the bank deposits all its stacks, as many as the bank takes.
- **#103:** Shift+left-click on a merged icon splits the largest stack behind it; a split stack dropped into a free slot keeps its own icon.
- **#104:** the quest mark is back.
- **#106:** with the bag closed in combat, dragging or left-clicking where it was no longer picks up or drops items. A right-click there can still use the item until combat ends.
- **#100:** opening the bag in combat no longer tries to resize it; the size is corrected after combat.

**Known / unverified**

- Not yet confirmed in game with the new bag: mail, the quest mark, loot appearing during combat and `/reload` in combat.
- Previous bag: if the auction house is opened during combat, the right-click keeps its normal use until combat ends.

## Release 1.7.2 — bank slots can be bought again (#95)

- **Fix (#95):** with BetterBackpack enabled you could not buy further bank slots: the game blocked `PurchaseBankTab()`. Cause (game taint log): BetterBackpack replaced the Blizzard functions `OpenAllBags`, `CloseBackpack`, `ToggleBackpack`, `ToggleAllBags`, `ToggleBag`, `OpenBag`, `OpenBackpack` and `ToggleKeyRing`; the bank window's `OnShow` reads `OpenAllBags`, so everything it did afterwards, including the purchase popup, counted as tainted. **No Blizzard global is replaced any more.** The bank, vendor and mail windows are no longer tainted by BetterBackpack.
- **Fix (#95):** the money line of our bag no longer makes Blizzard read the global `BetterBackpackMoneyFrame` (it gets the frame itself).
- **How it works now:** the **B** key (and any key bound to *Open all bags* or *Toggle backpack*) is an override binding that clicks a button of ours, so Blizzard's function does not run at all. The bag bar's backpack button, the vendor / bank / mail auto open and `ToggleAllBags` from other sources are seen through `hooksecurefunc` post-hooks (`OpenAllBags`, `ToggleBackpack`, `ToggleAllBags`; installed once, they do nothing when replace is off). One open or close per frame: a nested call from the same press is ignored. Blizzard's combined bag is moved once, out of combat, under a hidden frame; the single-bag frames and the bag bar stay Blizzard's. Re-binding a key (`UPDATE_BINDINGS`) re-reads the keys; in combat that waits for the end of combat.
- **Removed behaviour:** our bag no longer closes when Blizzard or another addon calls `CloseAllBags` / `CloseBackpack` (the vendor / bank / mail windows still close it when they opened it, Esc and B still close it). With `replaceBlizzard` off, `/bb` no longer parks Blizzard's bag behind ours (the two can overlap). Saved `bagKeyHook` state is dropped.
- **Diagnostics:** `/bb bagkey` prints `issecurevariable` of `OpenAllBags`, `CloseBackpack`, `ToggleBackpack`, `ToggleAllBags`, `ToggleBag`, `OpenBag`, `OpenBackpack`, `ToggleKeyRing` and `CloseSpecialWindows` (secure = PASS, otherwise TAINTED naming the addon) plus the hooks, the override keys and where the native bag is. `/bb selftest` has the rows **Blizzard bag globals** and **bank-open path untainted** (FAIL names the tainting addon). `CloseSpecialWindows` is our own Esc wrapper (#69) and shows as SKIP; it is not part of this fix.
- **Known / unverified (needs the game):** (1) moving `ContainerFrameCombinedBags` under a hidden frame; if the client refuses it the frame stays at alpha 0. (2) Bag-bar clicks in combined mode (backpack button, single bags). (3) `/reload` in combat: B works through the combat alpha path and the native bag is hidden at the end of combat. (4) That Blizzard's money code no longer reads `BetterBackpackMoneyFrame`. Check with `/console taintLog 2`, `/reload`, open the bank, buy a slot: `Logs/taint.log` must have no `tainted by BetterBackpack` lines for `OpenAllBags`, `CloseBackpack`, `BankFrameTemplates`, `PurchaseBankTab`, `BetterBackpackMoneyFrame`.
- **Tests:** new `bb_taint` (every bag global is still Blizzard's after login and after installing the hooks twice, opening the bank / vendor / mail taints nothing, B / bag bar / nested calls / combat / replace off); the stub models Blizzard's secure functions, `hooksecurefunc` post-hooks, `issecurevariable` and override bindings.

## Release 1.7.1 — two small fixes and shared code (#88 #91 #92)

- **Fix (#92):** the Trash 'don't ask again' checkbox now really turns the confirmation off (it always stayed on).
- **Fix (#92):** a scheduled sale no longer runs after the vendor window was closed.
- **Internal (#88):** language, first-run flag, two-step reset and tooltip code unified with the other addons; the problem report lists settings from the defaults template only; much larger test coverage of Trash, VendorJunk, Context and OpenClose (#91).

## Release 1.7.0 — combat diagnostics and safety fixes (#68 #69 #70 #71 #72 #77 #84)

- **New (#70):** `/bb combat` prints a timeline of the last 40 combat events (combat start / end, the 0.3 s checks after them, bag opened / closed / ESC in combat, the after-combat re-sync, blocked actions). Each line carries the state at that moment: in combat, bag visible, bag parked, slot buttons mouse-enabled / placed and shown, pending deferred work, blocked-action count and the state of the secure driver. `/bb combat copy` shows the text in a window you can copy from, `/bb combat clear` empties it. The text is also part of **Report a problem** (no item, lane or character names). New module `Modules/CombatLog.lua`: a ring of 40 reused entries, nothing runs per frame, nothing is allocated per event; `ADDON_ACTION_FORBIDDEN` is now listened to as well as `ADDON_ACTION_BLOCKED`. `/bb slots` additionally prints `esc=` (state of our Esc handler: `ok`, `replaced` by another addon or `none`) and `blocked=`.
- **Fix (#70):** a live `/bb combat` timeline showed 28 refused actions in two fights: in combat the bag frame's `EnableMouse` and `Raise`, and `EnableMouse` on the inner content frame, were still called on frames that carry protected buttons. They are skipped in combat now; nothing changes visibly, the game refused them anyway.
- **Fix (#69):** `/bb selftest` no longer fails when another addon wraps `CloseSpecialWindows` after ours; it passes if our part is still called (and names the other addon), otherwise it asks you to press Esc once and run it again.
- **Fix (#70):** opening the bag in combat re-anchored the bag frame every time. The frame carries protected slot buttons, so the game refuses the move in combat (`ADDON_ACTION_BLOCKED`, possibly the "Interface action failed" popup). In combat the anchor, level and scale are now written only when they really differ; `/bb resetpos` in combat is postponed until combat ends; a title drag refused in combat no longer saves a position.
- **Fix (#70):** Esc with the bag open in combat: Blizzard's `CloseSpecialWindows` tried to `Hide()` the bag frame, which is refused in combat. In combat the bag is now taken out of its list and closed through alpha, Esc still works and Blizzard's other windows still close.
- **Fix (#70):** cooldown swipes with secret values in combat are drawn through `SetCooldown` (previously skipped, so cooldowns froze or vanished); when the call is refused the swipe is left as it was.
- **Fix (#69):** the `CloseSpecialWindows` wrapper never raises into Esc: an error in our part is recorded (`/bb slots`, `esc=`) and the original runs anyway; an error of the original is passed on unchanged; its flags are always cleared.
- **Fix (#68):** `Trash.DeleteStack` no longer destroys an item whose identity it cannot verify. When the cursor item id is unreadable (secret) the item is put back (`ClearCursor`, then into its own slot when still free), nothing is deleted and chat says `Couldn't destroy ... (unreadable)`.
- **Fix (#71):** the auction branch did harm on Forever: only `C_AuctionHouse` exists there and `ClickAuctionSellItemButton` is nil, but the right-click was still turned into a pickup (the item was lifted and the cursor cleared, the normal use was lost). The auction context now exists only when the classic call exists; otherwise nothing is picked up and the right-click uses the item as usual. Docs say plainly: selling at the auction house is not supported yet.
- **Fix (#72, BetterBackpack part):** a saved table written by a newer version (downgrade) keeps its higher `schemaVersion` and takes the fast path, so it is neither lowered nor re-checked on every call.
- **Tests:** new `bb_combat_flow` (ProtectedGuard: Show / Hide / SetPoint / SetSize / SetParent / SetAttribute / EnableMouse of protected frames in combat are refused and recorded; open / close / Esc / events / commands in and after combat, timeline, report, secret cooldowns, the Esc wrapper) and `bb_safety` (#68, #71); `bb_config` got the downgrade test.
- **Addon compartment and Options entry (#77):** BetterBackpack shows in the addon list of the minimap's addon button (click: settings, tooltip on hover) and in Options > AddOns with one **Open settings** button (Czech: Otevřít nastavení) that toggles the same settings panel. The category is registered at login only when the client has the Settings API (inside `pcall`); `Settings.OpenToCategory` is never called (it taints the Options panel). New file `Modules/Compartment.lua`, three `AddonCompartmentFunc*` lines in the `.toc`. There is still no minimap button.
- **`/bb selftest` (#84):** after the existing wiring checks it prints one PASS / FAIL / SKIP line each and a summary for: slot buttons take clicks after combat (placed buttons with the mouse on, matching the bag state), `CloseSpecialWindows` is still our wrapper (`esc=ok`; `replaced` is a FAIL), blocked-action count 0, `DeleteCursorItem` and `C_Container.PickupContainerItem` are functions, and `GetContainerItemInfo` fields (itemID, icon, stackCount, hyperlink) are readable and not secret. Slot and item checks are skipped in combat. Read-only; output stays English. New file `Modules/SelfTest.lua`.

## Release 1.6.1 — player guides (#66)

- New task-based player guides in English and Czech: `Docs/GUIDE.md` and `Docs/GUIDE.cs.md` (linked from `Docs/README.md`), and a getting-started page in the repository root. No behaviour change.

## Release 1.6.0 — easier to use: Sell button, lane rules list, hints, settings footer (#60)

- **New (#60):** a small **Sell** button on the right of the Junk lane header, only while a vendor window is open and never in combat. One click sells the Junk lane, exactly like Ctrl+Shift+right-click on the header (same `BulkTransfer.TransferLane`, same guards and the same `Sold N items for ...` summary); the hidden gesture keeps working. The button tooltip says what it sells and shows the `Sell value`; the Junk header tooltip names the button. New module `Modules/HeaderSell.lua`: four events, each only shows or hides the button, no per-frame work, nothing protected.
- **New (#60):** Settings → **Lane rules** (the former "Learned" section): every item-to-lane rule with icon, name, lane and default lane, a **Remove** button (deletes the rule and refreshes the bag), **Remove all**, and an empty-state sentence.
- **New (#60):** hints: an empty lane (Junk, Trash, custom lanes) shows `No items` next to its count, an empty search or filter shows `Nothing matches` (was `No matches`). The Trash header tooltip now says clearly that items dropped there are destroyed, that this cannot be undone, and points to the Junk lane for selling. It also shows while a vendor window is open (before, the generic "sell lane" tooltip replaced it).
- **New (#60):** every checkbox in Settings has a one-sentence tooltip (lanes, Trash confirm, Features). No setting needs a `/reload`; all apply at once.
- **New (#60):** Settings footer: `BetterBackpack v1.6.0`, **Reset to defaults** (two clicks: the first changes the label to `Really reset?` for 3 seconds; same reset as `/bb reset`, then the bag and the window are repainted; not in combat) and **Report a problem** (a small window with one selectable text: issues link, addon and client versions, locale, versions of the other addons of the collection and the active settings as `key=value`; no item names, no lane names, no typed search text, no character name).
- **New (#60):** one-time first-run line `First time with BetterBackpack? Settings: /bb settings or the gear button on the bag.` The flag `welcomed` is in SavedVariables (also set for existing users once, and kept by `/bb reset all`).
- **Tests (#60):** new suites `bb_ui_sell`, `bb_ui_settings`, `bb_ui_hints`.
- **New (#64):** Czech translation of the whole interface (settings, tooltips, lane names, chat messages, Sell button, help). New `Locale/Lang.lua` (`Active`, `T`, `Set`) and `Locale/csCZ.lua`. Setting `language` = `auto` (default: Czech on a `csCZ` client or with the CzechForever addon) / `en` / `cs`; `/bb lang auto/en/cs` and a **Language** button in Settings → Features switch it at once. The saved lane keys and the report text stay English. Tests: new suite `bb_lang_smoke` (every text has a Czech entry, placeholder parity, rendered windows, switch).

## Release 1.5.0 — sold summary and Junk lane sell value (#49)

- **New (#49):** when a bulk sell (Ctrl+Shift+RMB on a lane header) or the auto-sell finishes at a vendor, one chat line reports `Sold N items for Xg Ys Zc`: the vendor price times stack count of what was actually sold (counted from the slot before each sale, and only when the slot verifiably changed). Items whose info is not cached yet are not counted; the line then ends with `(N unknown)`.
- **New (#49):** the Junk lane header tooltip shows `Sell value: Xg Ys` for the lane contents (never computed in combat; unknown items are skipped and marked `(N unknown)`).
- Prices come from the item info (sell price), cached per item id in a new small module `Modules/SellValue.lua`. No new events, no options, no auction prices.
- **Fix (#53):** using and moving items from the bag in combat, and after combat without reopening it. Left-click pickup, drop and swap, drag and the "drop in free slot" button no longer stop at the combat check (`C_Container.PickupContainerItem` is not protected); only the lane-teach on drop waits for the end of combat.
- **Fix (#53):** a bag opened with the bag key in combat had dead slots: the parked bag switched the slot buttons' mouse off and the combat-start snippet relied on `EnableMouse` in the restricted environment (an unsupported call aborts the whole snippet). Now the mouse of the slot buttons stays on; the parked bag **hides** them and the secure state driver only calls `Show()` at combat start. Nothing protected is touched from Lua in combat.
- **Fix (#53):** `PLAYER_REGEN_ENABLED` now re-asserts the bag unconditionally for its real visibility (new `Layout.RegenResync`): visible bag = full layout (secure buttons replace visual-only proxies, use attributes and mouse set, pending layout done), parked bag = current warm layout and inert slots. If the client still reports combat when the event runs it retries (bounded); a light check follows 0.5 s later and `Layout.Refresh` re-checks the state. Opening the bag out of combat re-syncs the use attributes of every slot.
- **Fix (#53):** the parked (closed) bag keeps its layout current while bag events arrive, so an item looted while it was closed is a usable slot when the bag is opened in combat (a layout cannot run in combat).
- **New (#53):** `/bb slots` prints slot button counters (placed, shown, mouse, usable = secure right-click ready, proxies, secure driver and its refs) for diagnosing combat problems. Limitation unchanged: a closed bag takes clicks in the area it was drawn until combat ends.
- **Perf (#56):** fewer container reads and widget calls per bag refresh and layout; behaviour unchanged. A refresh with 120 occupied slots went from about 960 `GetContainerItemInfo` + 2200 `GetContainerItemID` calls to 136 + 14 (one read per slot), a layout from about 3300 `SetAttribute` calls to 0 when nothing changed.
- **Perf (#56):** `Layout.Refresh` computes the occupied count and grid signature once and hands them to `DoLayout` as its baseline (no second scan at the end of the layout); the signature is built from numbers (`bag*1000+slot`) instead of one `string.format` per cell, and the separate occupied-count compare is gone (the signature contains it).
- **Perf (#56):** per-pass memo for container reads (`Slots.BeginPass` / `EndPass` / `Slots.Info`), used by the occupied check, classification, stack merge and slot paint. It lives only inside one refresh / layout, is emptied afterwards (also after an error) and is off in combat.
- **Perf (#56):** `Slots.Place` normalizes the slot once (after the paint, quality border and attributes) instead of up to five times, and only re-parents / re-anchors when the place changed; `Slots.SyncAttrs` writes the use attributes only when the item string or the vendor / mail / auction mode changed (any other writer, a forced re-sync and a re-acquired parked slot write them again).
- **Perf (#56):** item classification is cached per item id (class, recipe and type-string result); keyring, reagent bag and quality 0 junk are still decided per slot. Nothing is cached while the item data is missing (the id waits for `GET_ITEM_INFO_RECEIVED`); the cache is emptied when custom lanes or rules change and on `/bb reset`.
- **Tests (#56):** `bb_perf` counts the calls of one refresh, one layout and an idle refresh against recorded before-numbers and checks that lanes, positions, merged counts, item levels and use attributes equal the pre-change result.

## Release 1.4.1 — mouse parking, bank deposit and redraw fixes (#39, #40, #41, #46)

- **Fix (#39):** the parked bag left slot buttons mouse-disabled when it was opened in combat (the game refuses `EnableMouse` on protected frames in combat, and the failure was silent). `PLAYER_REGEN_ENABLED` now always syncs the slot and shell mouse with the real visible state, even when the bag stayed visible. In addition a secure state-driver frame (`[combat] 1; 0`, created out of combat, with frame refs to the secure slot buttons) switches their mouse on at combat start. Unverified in game; if the client refuses `EnableMouse` in the restricted snippet, only the after-combat sync applies.
- **Fix (#39):** the bag frame itself stayed `EnableMouse(false)` after a park; it is switched on again when the bag opens (`Layout.Show`, `SyncShellMouse(true)`).
- **Fix (#39):** the search box no longer keeps keyboard focus while the bag is parked or hidden (typing was swallowed).
- **Fix (#39):** the "combat frozen" flag is reset from `InCombatLockdown()` at `PLAYER_ENTERING_WORLD` (it stayed set after a `/reload` or zone change in combat).
- **Fix (#39):** login or `/reload` in combat with no bag frame yet no longer leaves you with no bag: when the combat open fails, Blizzard's bag is given back.
- **Limitation (#39):** a bag closed in combat stays an invisible click sink until combat ends (protected buttons cannot be switched off in combat). Because the combat-start switch cannot know whether the bag is open, a parked bag also takes clicks during combat.
- **Fix (#40):** the bank bulk deposit called `UseContainerItem` for everything, which equips weapons and uses consumables when the bank is not treated as the target. Items with an equip slot, an on-use spell or unknown info are now moved with the cursor into the first free slot of a bank bag (bank bag ids from `Enum.BagIndex`, guarded; verified that the source slot emptied) or skipped when no bank bag can be found. For the rest the pump verifies that the previous slot changed and stops at the first one that did not.
- **Fix (#41):** `Config.GetProfile` no longer re-runs the migration and default checks on every call (once per session per saved table, then a fast path while the schema is current); the corner texts read the profile once per slot.
- **Fix (#41):** `GET_ITEM_INFO_RECEIVED` queues a bag refresh only for item ids that are in the bags (set filled by the last layout pass).
- **Fix (#41):** dropping an item on a lane header no longer also collapses / expands the lane.
- **Fix (#41):** "drop in free slot" goes on to the next bag when a bag refuses the item, skips the reagent bag for non-reagents and special bags of another family, and no longer tries every free slot of a refusing bag.
- **Fix (#41):** tidy (`/bb sort`, `/bb stack`): an error in the sort, a timer or the refresh can no longer leave the tidy busy / the bag refresh suppressed; stack passes are chained on a timer until one merges nothing (at most 6) instead of two back-to-back passes.
- **Fix (#41):** corner texts: a secret `isBound` is no longer compared; "not BoE" is cached only when the tooltip really had data; the item level moves to the bottom-left on grey items (it overlapped the junk coin); dead `_bbGhost` check removed. The item level cache is only ever wiped out of combat.
- **Polish (#46):** one-line TOC notes, `X-Website`, `X-License`, `IconTexture`; login line is now `[BetterBackpack] v1.4.1 · /bb`; README install block, issues link and the note that settings open with `/bb settings` or the gear button.

## Release 1.4.0 — item level and BoE on gear, the closed bag no longer takes clicks

- **New (#35):** weapons and armor show their item level as a small number in the top-left corner of the slot, and unbound bind-on-equip gear of green quality or better shows a gold **BoE** in the top-right corner. Both can be turned off in Settings → Features. Results are cached per item link for the session; the tooltip is read at most once per item and never in combat (in combat only already known values are shown).
- **Fix:** after a fight the closed bag is kept "shown" at alpha 0 (so B works in combat), and its slot buttons stayed mouse-enabled. Clicking anything that lies where the bag was last drawn (for example the quest tracker) picked up or used an invisible slot (a healing potion on the cursor). Not only the slot buttons: lane headers, title buttons, the search box and every other mouse-enabled part of the parked bag are switched off too (they swallowed clicks and did nothing, e.g. on the quest tracker after a fight). Everything takes clicks only while the bag is visible; they are switched off when the bag is parked (out of combat) and on again when it opens. If the bag is opened in combat the game may refuse the change until combat ends.
- **Fix:** the bank / auction bulk transfer stops when the bank or auction house is closed during the transfer (the rest would have used or equipped the items) and a stale timer chain of an older transfer can no longer run next to the new one.
- **Fix:** cooldown and quest events no longer overwrite the summed count of a merged stack. SPELL_UPDATE_COOLDOWN only updates cooldown spinners and quest events only the quest markers (before: a full redraw of every slot, several times per global cooldown).
- **Fix:** a split-off stack keeps its own place in the lane order (it no longer takes over the main stack's remembered place); the free-slot drop also tries the reagent bag; a cancelled split no longer marks a later normal drop as separate.
- Only CURSOR_CHANGED is listened to for the drop button (CURSOR_UPDATE fired on every cursor shape change).
- **Fix:** the tidy / `/bb stack` merge pass treated every stack as having room (the item info has no max stack), so full stacks were "merged" and swapped by the server. It now uses the item's real max stack (unknown = skipped), checks that the pickup really put the item on the cursor, never reuses a source after a merge, reads each slot once per pass and includes the reagent bag.
- Typing in the search box relayouts once per 0.15 s pause instead of on every keystroke (slash search stays immediate).
- Bag events no longer allocate timers and closures per event: refreshes run ~0.05 s and ~0.55 s after the last event of a burst with reused callbacks (GET_ITEM_INFO_RECEIVED joins the same queue).
- Less garbage per slot: no per-call closure in the reagent / keyring bag checks, constant key tables and the bucket sort comparator are shared.

## Release 1.3.9 — stacks: opening, splitting and order

- **Fix:** the count of a merged stack disappeared after using an item: the light refresh set the summed count and then `SyncVisual` overwrote it with the count of the one slot it sits on (blank when that slot held 1). The sum is now written after the slots are synced.
- **Splitting a stack:** after Shift+click split the new stack was on the cursor, but the lanes show only occupied slots, so there was no cell to drop it into. While the cursor carries an item, a gold **+ drop in free slot** button appears next to the free-slot counter at the bottom of the bag; a click (or dropping on it) puts the item into the first free bag slot (the reagent bag is tried last, nothing happens in combat). The new stack then shows again as part of the merged stack.
- **Split stacks stay split:** the stack you split off with Shift+click and put down through the free-slot button stays its own icon with its own count (instead of merging back into one icon with the sum), so you can trade or sell just that part. It merges again when its count or item changes (after the trade) or after `/reload`. `/bb stack off` turns the visual merge off completely.
- **No "destroy this item?" prompt when dropping on an empty place:** while an item is on the cursor the whole bag window catches the click and puts the item into the first free bag slot (it lands in the lane of its item). Before, the click fell through to the game world. Dropping on a lane header does the same for an item that did not come from a dragged slot (a split stack).
- **Stable lane order while the bag is open:** a lane is sorted by bag position, so the first item that appeared after opening a clam was inserted before older ones, the layout was redone and the stack jumped one cell over (it looked like a sort). Items that were already shown keep their relative order and new ones go to the end of the lane. The order starts from the bag order again when the bag is opened and after `/bb sort` or `/bb stack`.
- **Fix:** using an item from a stack (for example opening clams) showed the stack in two slots for a moment, moved it and then one slot vanished. The stack merge key contained the slot's `isLocked` flag, which is only the transient "item in use / held by the cursor" state, so the slot being used briefly became its own stack. The merge key is now the item id alone.

## Release 1.3.8 — B works in combat again; no tooltips from the closed bag

- **Fix (regression of 1.3.7):** parking the closed bag off-screen made it impossible to re-open it with **B** during combat (a frame with secure children cannot be moved in combat), so it seemed to open and close at once. The bag stays at its on-screen position again.
- The closed (invisible) bag no longer shows tooltips: headers and slots ignore hover while it is hidden, and a tooltip that belongs to the bag is hidden when the bag closes.

## Release 1.3.7 — closed bag parked off-screen (superseded by 1.3.8)

- Tried to park the invisible shell of a closed bag off-screen; this broke B in combat and was reverted in 1.3.8. Settings opened with a closed bag centre on screen (kept).

## Release 1.3.6 — scroll bar only when needed

- Settings use Blizzard's `UIPanelScrollFrameTemplate` (arrows, track, wheel); the bar is hidden when the content fits.

## Release 1.3.5 — Blizzard scroll bar

## Release 1.3.4 — all item rules per character (schema 12)

- Every taught item rule (built-in lanes too) is saved per character. Former account rules are copied to **each** character on its first login. Account-wide: pins, collapse state, built-in lane toggles, search.

## Release 1.3.3 — Settings scroll, item names from the client cache

- Long Settings lists scroll; item names are requested from the client instead of showing `item:ID`.

## Release 1.3.2 — Learned list

- **Settings → Learned** lists every taught item: icon, name, its lane, its default lane, and **Forget**.

## Release 1.3.1 — Settings fixes

- Notes of other sections no longer stay visible (sparse pool hidden with `#`); destroy counts removed from the Trash list.

## Release 1.3.0 — Trash per character (schema 11)

- **Trash rules and state are per character** (rules, confirm flag, confirmed items, counts, log). **Destroy confirmation is on by default.** Former account rules are copied to every character on its first login.
- **Settings → Trash** lists what the character auto-destroys, with **Keep**.
- **`/bb reset`** now resets settings plus the current character only; **`/bb reset all`** wipes everything.

## Release 1.2.25 — closes with the window, saved position in combat

- BetterBackpack closes together with a vendor / mail / auction / bank window when it was closed before the window opened.
- Opening in combat uses the saved position (when present) instead of a fixed spot.
- Removed the "Bag bar opens native bag" switch (it never worked as described) and 17 dead functions (~380 lines) from `OpenClose.lua`. Single bags from the bag bar are always native.

## Release 1.2.24 — Junk lane always visible

- The Junk lane is drawn even when empty so items can be dragged onto it.

## Release 1.2.23 — auto-sell and selling fixes

- **Fix:** auto-sell never ran (`VendorJunk` captured `BulkTransfer`/`Layout` at load time, before they existed). Modules are now resolved lazily.
- **Selling by lane:** the **Junk** lane sells everything in it regardless of quality; the **Trash** lane is never sold; other lanes keep the safety filter.
- **Fix:** a stale merge hint could make plain right-click sell all stacks of the *previous* item in a slot.
- **Fix:** mail subject check was inverted (an existing subject was overwritten).
- **Fix:** `/bb selftest` no longer sells, attaches or deposits real items.
- **Fix:** forward references: bag-key hook retries, close-button size, cooldown refresh when opening in combat.
- **Combat:** `DoLayout` is deferred during lockdown and runs when combat ends; secure slot buttons are not resized in combat.

## Release 1.2.22 — post-sell empty slot linger

After vendor sell, emptied cells stayed lit until the last `QueueBagRefresh` tick (~1.5s) because early ticks only ran `RefreshLight` (no `DoLayout`).

- **`QueueBagRefresh`:** every tick calls `Layout.Refresh` (already gates DoLayout vs light via occ/sig); delays `0.05 / 0.2 / 0.55`.
- **BulkTransfer:** after merchant/mail pump or single RMB sell, invalidate grid sig + `Relayout`.
- **Normalize:** empty slots keep icon + `IconBorder` hidden (no revive glow before repack).

### Playtest (1.2.22)

1. `/reload` → `v1.2.22`; vendor → RMB sell one item → empty cell clears / grid packs within ~0.2s (no long lit hole).
2. Shift+RMB merged / Ctrl+Shift+RMB lane → same, no multi-second empty glow.

## Release 1.2.21 — hotfix: bags open (InventoryOccupiedCount)

**1.2.14+ regression:** `DoLayout` called `InventoryOccupiedCount()` before its `local function` (same Lua 5.1 scope bug as `VisibleGridSignature` in 1.2.13) → layout nil → bags crash/close.

- Forward-declare `InventoryOccupiedCount`; assign as upvalue (same pattern as `VisibleGridSignature`).
- `/bb selftest` asserts both helpers are callable.

### Playtest (1.2.21)

1. `/reload` → `v1.2.21`; **B** opens bags; loot/move item → grid stays up (no layout error).
2. `/bb selftest` → pass on `InventoryOccupiedCount` + `VisibleGridSignature`.

## Release 1.2.20 — auction house RMB

- **Auction open:** RMB no longer `use`/equips gear — Pickup + `ClickAuctionSellItemButton` into create-auction slot (same pattern as vendor/mail).

### Playtest (1.2.20)

1. `/reload` → `v1.2.20`; open AH → Auctions tab → RMB green gear in BB → item in sell slot (not equipped).

## Release 1.2.19 — white square after item use

- **After RMB use / click:** `UI-Quickslot2` NormalTexture stayed on the icon (Hearthstone white frame). Occupied slots hide bevel (`SyncBevelChrome`); reset on `OnMouseUp`.

### Playtest (1.2.19)

1. `/reload` → `v1.2.19`; RMB use food/hearth → no white square on the slot after.

## Release 1.2.18 — gear slot chrome / stale icons

- **IconBorder:** Forever GrabTex left a small black inset square on some greens — border always `SetAllPoints` SLOT.
- **Secret `iconFileID`:** `SetTexture` without reading; clear stale recycle so gloves don’t ghost onto the next cell; hide empty `IconOverlay*`.

### Playtest (1.2.18)

1. `/reload` → `v1.2.18`; open bags → **Výbava** greens — no black inset square; each slot shows its own item art.

## Release 1.2.17 — hotfix slot OnLeave tooltip

- **Slots.OnLeave** used invalid `self` / `BagsMatch` refs (1.2.16) → fixed; glow restore via `SetBagFocus`.

## Release 1.2.16 — character “Brašny” tooltip bleed

Bag-match glow no longer bleeds through character sheet bag tooltips; slot hints spaced below item lines.

## 1.2.16 — tooltip / z-order

- **CharacterFrame open:** skip bag-match glow (character `Brašny` tooltip clean).
- **BagIndicator:** inset, `BLEND` / lower `ARTWORK` — no ADD full-bleed over tooltips.
- **Slot tooltip:** blank spacer before RMB hints; hide glow while tooltip shown.
- **Lane header tooltip:** spacer between title and bulk hint.

### Playtest (1.2.16)

1. `/reload` → `v1.2.16`; open bags + **C** character → hover brašny slot — no green bleed; tooltip lines spaced.
2. Hover inventory slot — hints below item text, glow off while tip up.

## Release 1.2.15 — merge sell + selftest regression

Vendor/mail **Shift+RMB** (or merged-stack RMB) still sells **all** physical stacks after grid-anchor fixes — `CollectMergeGroup` uses `btn._bbMergedFrom` when representative `bag:slot` is empty.

## 1.2.15 — merge sell + `/bb selftest`

- **`CollectMergeGroup(bag, slot, mergedFromHint)`** — resolve merge key from any occupied sibling stack.
- **`BulkTransfer.TransferMergeGroup`** + **`Context.TrySpecialRmb`** pass `_bbMergedFrom`.
- **`/bb selftest`:** StackMerge + BulkTransfer smoke, `VisibleGridSignature` call, open/close test (existing).

### Playtest (1.2.15)

1. `/reload` → `/bb selftest` — pass + merge regression line.
2. Vendor → merged reagents → **Shift+RMB** — all stacks queue-sell (SV `actionTrace`).

## Release 1.2.14 — merge repack on stack click

After LMB on a merged stack (mussels), Materials lane no longer leaves an **empty first cell** or **green bag highlight** ghost while the stack is on the cursor.

## 1.2.14 — merged cursor pickup

- **`VisibleGridSignature`** includes representative `bag.slot` per cell — relayout when merge anchor shifts to another occupied stack.
- **`StackMerge.VisibleRepaintNeeded`:** full `DoLayout` when a visible merged icon points at an empty slot but siblings still exist.
- **Bag match glow:** skip indicator on empty slots.

### Playtest (1.2.14)

1. `/reload` → `v1.2.14`; merged Materials stacks → LMB pickup/split → first slot stays filled, no green glitch on empty well.

## Release 1.2.13 — hotfix: bags open

**1.2.12 regression:** **B** did nothing — `DoLayout` called `VisibleGridSignature` before its `local function` declaration (Lua scope → nil global → layout error).

- Forward-declare `VisibleGridSignature` (same pattern as `EnsureTitleChrome`).

### Playtest (1.2.13)

1. `/reload` → `v1.2.13`; **B** opens bags; merged grid packing from 1.2.12 still OK.

## Release 1.2.12 — pack merged grid (no holes)

Materials / Reagent lanes no longer show wide gaps or icons floating off-grid when stack merge collapses slots — grid repacks left like native.

## 1.2.12 — merge lane packing

- **`PickStableAnchor`:** never leave an **empty** representative slot in the grid; during cursor pickup paint from another occupied stack in the group; drop stale anchors when that bag:slot leaves the merge group.
- **`Layout.VisibleGridSignature`:** full `DoLayout` when collapsed **per-lane cell counts** change, not only total occupied slots (fixes 1.2.11 light-refresh leaving stale absolute positions).

### Playtest (1.2.12)

1. `/reload` → `v1.2.12`; stack merge on; several partial stacks (mussels) in Materials.
2. Lane rows pack left — no horizontal holes; icons stay inside bag frame (not over quest tracker).
3. Pick up / split merged stack — cell stable, no jump (1.2.11 behavior kept).

## Release 1.2.11 — stable merged-stack grid

Clicking or picking up a **merged** stack (e.g. mussels) no longer re-anchors the icon to another bag slot or runs a full layout on every `BAG_UPDATE` tick — no inventory jump, no ItemButton press “expand” animation.

## 1.2.11 — merged stack click stability

- **`StackMerge.PickStableAnchor`:** keep the same representative `bag:slot` while any stack in the merge group remains (including when the anchor is briefly empty on the cursor).
- **`Layout.RefreshLight`:** bag events sync icons + merged counts only; **`Layout.Refresh`** full `DoLayout` only when occupied-slot **count** changes (loot / destroy / new empty slot).
- **`QueueBagRefresh`:** early debounce ticks call `RefreshLight` only.
- **Slots:** `StopAnimating` on press; pushed texture = normal (no depress expand); hide `flash`.

### Playtest (1.2.11)

1. `/reload` → `loaded v1.2.11`; enable stack merge; put same item in 2+ slots (e.g. mussels).
2. **LMB** pick up / split / use from merged icon — grid cell stays fixed; bag frame does not reflow.
3. Loot a **new** item into an empty slot — one full relayout; counts update on existing stacks without jump.

## Release 1.2.10 — silent action trace

Bag-key and layout diagnostics write to SavedVariables only; chat stays quiet unless you use `forceChat`. Pair with Forever silent trace for agent playtests.

## 1.2.10 — TraceAction never chats

- **`TraceAction`:** always SessionLog only; chat **only** with `opts.forceChat` (not `/bb debug`, not `silentTrace off`).
- Fixes B-key spam when `silentTrace`/`actionTraceOn` off or legacy profile flags.

### Playtest (1.2.10)

1. `/reload` → `loaded v1.2.10`; `/bb debug on` + **B** — no `BAGKEY` / `onBagKey` in chat.
2. FElog/chat: errors only; `actionTrace` in SV after `/reload`.

## 1.2.8 — bag-key / combat / esc trace → SV only

- **No chat** for `onBagKey`, `combat-diag`, `combat B ·`, or `esc ·` (even with `/bb debug on`).
- **`BAGKEY`** lines in `actionTrace` / `sessionLog` (default silent trace on).
- **`/bb bagkey`** still prints diagnose to chat on demand.

### Playtest (1.2.8)

1. `/reload` → `v1.2.8`; press **B** — no `onBagKey` in chat.
2. `/bb debug on` + **B** — still no chat; `/bb dump` or SV shows `BAGKEY` tail.

## 1.2.7 — silent ACTION trace (agent-readable)

- **Silent by default:** `silentTrace` + `actionTraceOn` (schema **10**) — bulk/vendor diagnostics → SV, not chat.
- **ACTION lines:** lane bulk sell (`queued`/`sold`/`MISMATCH=1`), vendor auto-sell, esc debug when `profile.debug`.
- **Stores:** `sessionLog.export`, `actionTrace.export`, `lastActionTrace`; wiped each login.
- **Agent:** `./scripts/watch-forever-traces.sh` (shared with Plateband / FElog).

### Playtest (1.2.7)

1. `/reload` → `loaded v1.2.7` (no BulkTransfer spam).
2. Vendor → Ctrl+Shift+RMB lane or auto-sell → `/bb dump` shows `lastAction`.
3. Mac agent: `watch-forever-traces.sh watch 8` after one `/reload`.

## GitHub release 1.2.6 (PR merge `cursor/bb-shift-stack-recipe-9374`)

Tag `betterbackpack-v1.2.6` · includes **1.2.2–1.2.6**:

| Version | Highlights |
|---------|------------|
| **1.2.2** | Shift+RMB merged stack sell/mail; Recipes lane; Ctrl+Shift+RMB lane bulk |
| **1.2.3** | Recipe detection; stable merge anchors; merge-group transfer scan fix |
| **1.2.4** | Vendor auto-sell queue; per-char auto-sell + Settings preview (schema 8) |
| **1.2.5** | Mail subject from first attach when empty |
| **1.2.6** | Custom lanes + rules per character (schema 9) |

## 1.2.6 — custom lanes per character

- **Custom lanes** (`custom_*`), their **item assignments**, and drag-teach rules targeting those lanes live in `BetterBackpackDB.chars["Name-Realm"]` (schema **9**). Built-in lane toggles (`categories`, `hiddenDefaults`) and teachings to **default** lanes stay on account `profile`.
- **Upgrade:** first login after 1.2.6 copies `profile.customCategories` + `profile.itemRules` (custom_* only) into the **current** character, then clears account-wide custom storage.

### Playtest (1.2.6)

1. `/reload` → `loaded v1.2.6`.
2. Char A: Settings → Custom lanes → create lane + assign item → lane visible in bag.
3. Log to Char B → **no** Char A custom lane header.
4. Back to Char A → custom lane and assignments still there.
5. Built-in lane toggles (Recipes on/off) still shared unless you change them (expected).

## 1.2.5 — mail subject from first attach

- **Send mail:** when the subject field is **empty**, attaching an item (RMB, Shift merged stack, Ctrl+Shift lane bulk) sets the subject to that item’s **display name**. First successful attach wins; existing subject text is never overwritten.

### Playtest (1.2.5)

1. `/reload` → `loaded v1.2.5`.
2. Mailbox → Send; leave subject blank → **RMB** an item in BB → subject = item name.
3. Clear subject → **Shift+RMB** merged stack → subject = first stack’s item name.
4. New mail, blank subject → **Ctrl+Shift+RMB** lane header → subject = first attached item name.
5. Type a custom subject first → attach items → subject unchanged.

## 1.2.4 — vendor auto-sell (WFA-36)

- **Auto-sell reliability:** `MERCHANT_SHOW` uses the same `BulkTransfer` merchant **queue** as lane/merge sells (sync pump), re-scanning bag slots at sell time instead of one-off `TransferSlot` timer steps.
- **Per character:** grey toggle, Junk-lane toggle, and **marked itemIDs** live in `BetterBackpackDB.chars["Name-Realm"]` (schema **8** migrates the logged-in character from account `profile`).
- **Settings → Features:** lists **marked** items (drag row to teach, Remove) and **in bags now** preview with icons, names, stack count, and reason (grey / junk lane / marked). Chat summary names up to 6 items.

### Playtest (1.2.4)

1. `/reload` → `loaded v1.2.4`.
2. **Char A:** Settings → Features → enable **Auto-sell grey**; open Features — see grey junk in **In bags now** with icons.
3. Vendor → greys sell; chat `Bulk sold N / N · auto-sell` and item names (not count only).
4. **Char B:** disable grey, mark one item (drag to auto-sell row) → preview shows marked; vendor sells marked only.
5. Char A vs B toggles/marked lists differ after `/reload` (per character).

## 1.2.3 — playtest fixes (WFA-33/34/35)

- **Recipes (WFA-34):** broader detection — `C_Item.IsRecipeItem`, `GetItemClassAndSubClass`, trade-goods recipe subtype, `Recipe:` / `Pattern:` name prefixes; still respects taught rules and Settings lane toggle.
- **Merge layout (WFA-35):** lane lists sorted by bag/slot; merge **stable anchor** per merge key so opening one stack does not jump siblings; representative stays put until that slot empties.
- **Vendor/mail merge (WFA-33):** `CollectMergeGroup` scanned wrong bag ranges (`from`/`to` vs `bag`/`slots`) → always found 1 slot. Fixed inventory scan; shift latched on RMB down; merged icons transfer **whole group** on RMB at vendor/mail.

### Playtest (1.2.3)

1. `/reload` → `loaded v1.2.3`.
2. **Recipe** in bag → **Recipes** lane (disable lane in Settings → **Other**).
3. **3× same item** (stack merge): open/use one → other merged icons **same grid cells**.
4. Vendor: **RMB** merged icon → chat `moved N / N` or `sold N / N` for **all** stacks; mail same.
5. **Ctrl+Shift+RMB** lane header still bulk lane only.

## 1.2.2 — merged stack sell + Recipes lane

- **Vendor/mail:** **Shift+RMB** on a **stack-merged** slot sells/attaches **every physical stack** in that merge group (`StackMerge.CollectMergeGroup` → `BulkTransfer.TransferMergeGroup`). Plain **RMB** still moves one stack.
- **Lane bulk:** moved to **Ctrl+Shift+RMB** on the lane header (Shift+RMB alone no longer sells the whole lane).
- **Recipes lane:** built-in lane **Recipes** (`recipe` category); class **Recipe**, type/subtype heuristics, and **Learn** use-spell detection. Toggle in Settings → Lanes like other categories. Schema **7** adds `categories.recipe=true` for existing profiles.

### Playtest (1.2.2)

1. `/reload` → chat `loaded v1.2.2` · bulk hint mentions Ctrl+Shift header + Shift merged stack.
2. Duplicate stacks of one item (stack merge on) → vendor → **Shift+RMB** icon → all copies sell; **RMB** → one stack only.
3. **Ctrl+Shift+RMB** Materials (or other) header → whole lane sells; **Shift+RMB** header without Ctrl → collapse only (no lane sell).
4. Carry a recipe / pattern item → appears under **Recipes**; disable lane in Settings → item goes to **Other** (or next classifier).

## 1.2.1 — stack merge + lock state

- **StackMerge:** merge key is **`itemID` + `isLocked`** — locked and unlocked copies of the same item (e.g. lockboxes) show as **separate** visual stacks instead of one misleading icon.

## 1.2.0 — quest starter bang

- **Slots:** yellow **!** on bag slots when `C_Container.GetContainerItemQuestInfo` reports **`questID` and not `isActive`** (item begins a quest; not yet accepted). Uses Blizzard bang texture / `QuestBang` atlas; not shown for plain `isQuestItem` objectives.
- **Core:** `QUEST_ACCEPTED`, `QUEST_REMOVED`, `UNIT_QUEST_LOG_CHANGED` refresh open bag slot visuals (`RefreshCooldowns` → `SyncVisual` / `SyncQuestBang`).

## 1.1.9 — ship (combat B + ESC)

- **Combat B:** OOC **`EnsureCombatShell`** keeps **`Show`+alpha0** warm shell (`_bbKeepShown`); in combat toggle = alpha 1/0 on prebuilt frame (no `Hide` in lockdown). **`CloseOurs`** reparks shell OOC after close.
- **ESC (parked closed):** user-visible ⇔ `UISpecialFrames` via **`SyncBagUISpecialFrame`**. Parked keep-shown still counted as shown by Forever → **transient `Hide` only inside `CloseSpecialWindows`**, then **re-arm** (`_bbEscRearm`); no permanent `Hide` on warm shell.
- **ESC (user open):** listed in `UISpecialFrames`; one ESC closes bags; second ESC → game menu. **`CloseFromEsc`** fallback if needed.
- **ESC bugfix:** Blizzard **`CloseBackpack`** during close stack must not call **`onBagKey` open path** when `vis=false` — close-only no-op + skip during `_bbEscRearm`/`_bbEscPass`. **`BagKeyTrace`** order fix (nil in `BagCombatDiag`).
- **Debug:** `/bb debug on` → `bagEscTrace`, `combatBagTrace`, chat `esc ·` / `combat-diag`.

## 1.1.8

- **ESC (arch):** keep-shown `Show`+alpha0 on `ButtonFrameTemplate` still participates in ESC/CloseSpecialWindows on Forever even when **not** in `UISpecialFrames` (1.1.3 worked because shell was **Hidden**). Parked OOC: **transient `Hide` during `CloseSpecialWindows` only**, then re-arm keep-shown (combat B preserved). User-open: sync + normal UISpecial close. `_bbEscRearm` suppresses OnHide side effects.

## 1.1.7

- **ESC:** sync `UISpecialFrames` immediately before every `CloseSpecialWindows` (visible = listed, parked = not). Fallback `CloseFromEsc` if visible after orig. `NotifyHidden` ESC path + `OnHide` repark keep-shown shell after Blizzard `Hide`. `/bb debug on` → `bagEscTrace` + chat `esc ·` lines.

## 1.1.6

- **ESC:** `CloseSpecialWindows` guard no longer strips `UISpecialFrames` while bags are user-visible (1.1.x bug: first ESC opened game menu + left bags open). Parked keep-shown: strip only, no `Hide()` on ESC. `NotifyHidden` ignores OnHide from parked shell.

## 1.1.5

- **Combat B (fix):** restore **1.1.2 keep-shown** warm shell (`EnsureCombatShell` → `Show`+alpha 0). 1.1.4 parked with **`Hide()`** so combat could not `Show()` under lockdown → B dead. ESC: still strip `UISpecialFrames` when alpha 0 / `combatVisuallyHidden`; full `Hide()` only when `_bbKeepShown` is off (user had real open). **`CloseOurs`** reparks shell OOC. Removed ineffective `OnCombatEnter`/`OnCombatExit`. Debug: `/bb debug on` → `combat-diag` + `combatBagTrace` SV.

## 1.1.4

- **Combat B + ESC (failed live):** OOC `Hide()` after warm; `OnCombatEnter` on `PLAYER_REGEN_DISABLED` — combat B still broken (frame not `IsShown` in lockdown).

## 1.1.3

- **ESC:** disable OOC keep-shown (`Show`+alpha 0 after `EnsureCombatShell`); parked shell is **`Hide()`**. In-combat close still alpha-only; OOC `Hide()`. `CloseSpecialWindows` may `Hide()` invisible frame. LIVE had no `bagEsc` in SV until logout — use `/bb bagkey` after `/reload`.

## 1.1.2

- **ESC:** hard-strip `BetterBackpackFrame` from `UISpecialFrames` when alpha under 0.05 or parked; `CloseSpecialWindows` pre-hook; `bagEsc` SV snapshot; login sync retries. Combat `IsBagFrameVisible` requires alpha at least 0.05.

## 1.1.1

- **ESC:** `UISpecialFrames` for `BetterBackpackFrame` only while bags are user-visible — keep-shown combat shell (alpha 0, `Show()`) no longer blocks UIParent ESC.

## 1.1.0

- **B key (ship):** `ToggleBackpack` / `ToggleAllBags` / `OpenBackpack` / `CloseBackpack` replace + reassert; hook retries to +20s; `PLAYER_ENTERING_WORLD` + late `ADDON_LOADED`. BagShelves conflict warning.
- **Cleanup:** onBagKey chat + `bagKeyTrace` only when **`/bb debug on`**; no wrapper spam. **`/bb bagkey`** + silent `bagKeyHook` in SV for hook ownership.

## 1.0.13

- **B key:** hook `OpenBackpack` / `CloseBackpack`; retry toggles to +20s; `bagKeyHook` snapshot in SV; `wrap` bagKeyTrace lines; `PLAYER_ENTERING_WORLD` reassert; EnsureDB for trace persist.

## 1.0.12

- **BagShelves:** login conflict warn when loaded; `RestoreNativeBagFrames` guard fixed (was inverted). **`/bb bagkey`** — ToggleBackpack hook ownership + `bagKeyTrace`. If BagShelves is enabled at login, disable it (both replace bags).

## 1.0.11

- **B key:** `ReplaceToggle` / `ReplaceOpen` re-assert BB wrapper when `_G.ToggleBackpack` stolen (e.g. BagShelves in FELog); late `ADDON_LOADED` → `EnsureBagKeyReplace`. `bagKeyTrace` (last 16) in `BetterBackpackDB` mirrors chat onBagKey lines.

## 1.0.10

- **B key:** stop calling `RestoreBlizzardToggles` inside `ApplyBagKeyReplace` — `InstallHooks` runs it again at +0s/+1s; restore stripped the BB wrapper while `_replaced_ToggleBackpack` blocked re-hook (post-reload B dead, no new FELog after `1795291991`).

## 1.0.9

- **B / CloseOurs:** skip `RestoreNativeBagFrames` when `bagBarNativeBag` (default) — nothing to restore; live FELog nil @ `:153` / `:108` on `ToggleBackpack` → `CloseOurs`. `OpenOurs` → `local function`.

## 1.0.8

- **B / CloseOurs:** move `KeyRingFrameNames`, `ClearFocusBag`, `FocusBagsMatch`, … to `local function` before first use (live FELog nil @ ~108–153 on `ToggleBackpack` → `CloseOurs`); `pcall` on `ClearFocusBag` + `RestoreNativeBagFrames`.

## 1.0.7

- **B / CloseOurs:** `RestoreNativeBagFrames` restores keyring via static frame names (live FELog nil @ `OpenClose.lua:153`–`154` on `KeyRingFrameNames()` after 1.0.6 forward-decl). `NormalizeBagID` → proper `local function` + `SafeNum` type guard.

## 1.0.6

- **B / CloseOurs:** forward-decl `KeyRingFrameNames` — `RestoreNativeBagFrames` called it before `local function` binding (nil @ line 153; same Lua scope bug as 1.0.5 `NormalizeBagID`).

## 1.0.5

- **B / CloseOurs:** hoist `NormalizeBagID` + `BBKeyringBagIndex` before `KeyRingFrameNames` (main 1.0.0 scope bug; live FELog `ToggleBackpack` → nil @ ~153). No bag-bar hook changes.

## 1.0.4

- **Revert** 1.0.1–1.0.3 bag-bar work: restore `OpenClose.lua` from **1.0.0** (`ToggleBag` untouched). Bag-bar fix deferred.

## 1.0.0 (release)

- **Combat:** keep-shown bag shell; B toggles alpha without blocked `Show()` in lockdown.
- **Vendor:** `OpenAllBags` routes to BetterBackpack; CombinedBags parked while ours is open.
- **Bulk sell:** Shift+RMB lane header at merchant — sync sell in click (`BulkTransfer` + `ContainerAPI` bag indices).
- **Auto-sell:** grey junk at vendor (`VendorJunk`) — settings toggles.
- **English-only** UI strings and documentation cleanup; dropped legacy `/bb uklid` alias and Czech debug field names.

### 0.5.84 → 0.5.82 (bulk path)

- TOC load order: `BulkTransfer` after `Layout`; runtime `LayoutMod()`.
- Sync vendor pump (no `C_Timer` Pickup/Sell).
- Header Shift capture; `ListLaneSlots(unfiltered)` fix.