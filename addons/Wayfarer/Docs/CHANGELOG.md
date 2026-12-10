# Wayfarer changelog

## Release 0.5.4 — highlight quest items and gathering nodes (#123)

- **New (#123):** one setting, **Highlight quest items and gathering nodes** (Settings > General or `/wf highlight on`), off by default.
  - Quest items keep the game's loot sparkle; it is put back after a graphics preset turns it off.
  - A herb or ore node of a gathering profession you have gets gold sparkles rising from it, under the game's own pick or herb icon, while the game picks it as the nearby object (about 20 yards, one at a time, English client names, hidden in combat).
  - It changes a few game settings (loot sparkle and soft targeting) and puts yours back when switched off.
- What the client reports about nearby objects is kept in the saved variables (last 30 lines) for diagnosis. Not tried in the game yet.

## Release 0.5.3 — one-key fishing that catches, and only the splash to hear (#118 #120)

- **Fix:** while the line is in the water the fishing key is the game's **Interact** key for the whole cast. Before, it became that only when the addon recognised the bobber, otherwise a second press cast again.
- **New (#120):** **Splash only** (was "Louder splash"): while the line is out the game sound is turned on even if you play with it off, effects and master volume are at full, music, ambience and dialog are silent. Everything is put back afterwards.
- What the client reports while fishing is kept in the saved variables (last 30 lines) for diagnosis.

## Release 0.5.2 — unused code removed (#115)

- **Internal (#115):** unused proc HUD code removed; no change in behaviour.

## Release 0.5.1 — Cooldown Manager probe and shared code (#88 #90)

- **New (#90):** read-only `/wf probe cdm` (and `/wf probe cdm arm` to sample in combat) reports what the client lets the addon see of the Cooldown Manager. Diagnostics moved to `Modules/ProcDiag.lua`.
- **New (#93):** every `/wf probe cdm` sample is also kept in the saved variables (`WayfarerDB.probeRuns`, the last 6 runs), so the full output can be read from the file after `/reload` or logout instead of copying it from chat.
- **Internal (#88):** language, first-run flag, reset and tooltip code unified with the other addons; `/wf lang` accepts upper case; the first-run line is no longer shown again to users who upgrade.

## Release 0.5.0 — procs for every class, safer report, downgrade-safe settings, fishing recovery, addon compartment, selftest (#72 #73 #74 #75 #77 #78 #84)

- **Procs for all classes (#75):** warrior (Enrage, Flurry), hunter (Quick Shots, Rapid Killing), rogue (Remorseless) and paladin (Infusion of Light, Redoubt) get proc icons; the module now works for every class (only an unknown class stays off, `/wf proc status` says why). Added to the existing classes: mage Heating Up and Fingers of Frost, shaman Maelstrom Weapon (and Elemental Focus now also follows aura 12536), druid Eclipse, warlock Decimation, priest Holy Purpose (Searing Light). Presence of Mind got its Czech name. Low-confidence procs (Wake of Fire, Revelation, Vengeance) are left out, and so are abilities that become usable (Overpower, Revenge, Riposte, Mongoose Bite) and cooldown buffs. **Ids unverified:** the new ids come from a public source; check each with `/wf proc auras` while the buff is up. Settings > Procs, the proc list, the HUD, the combat container and the Czech texts follow the class tables; README and both guides list the procs per class.
- **Report a problem (#73):** the report lists only keys that exist in the defaults template (no free-text keys or values); a string value is printed only when it is at most 32 characters of letters, digits, `_`, `-` and `.`, anything else shows as `?`; id lists print only their numbers.
- **Settings file (#72):** an older Wayfarer no longer lowers `schemaVersion` of a file written by a newer one (downgrade-safe); missing keys are still filled in.
- **EasyFish (#74):** the CVars changed during a fishing session are restored at the next login and again at `PLAYER_ENTERING_WORLD` when a stale marker (`easyFish.restore`) is found (waits for the end of combat), and a stale override binding is dropped and bound again as configured. A running session is not touched.
- **Addon compartment and Options entry (#77):** Wayfarer shows in the addon list of the minimap's addon button (click: settings window, tooltip on hover) and in Options > AddOns with one **Open settings** button (Czech: Otevřít nastavení). The category is registered only when the client has the Settings API (inside `pcall`); `Settings.OpenToCategory` is never called (it taints the Options panel). New file `Modules/Compartment.lua`, three `AddonCompartmentFunc*` lines in the `.toc`.
- **Secret auras (#78):** the proc HUD asks `C_Secrets.ShouldAurasBeSecret` before it polls the player's auras; while the client says they are secret the poll is skipped (the proc glow still shows icons), otherwise nothing changes. Without that API the reads happen as before.
- **`/wf selftest` (#84):** a diagnostic that checks, inside the running game, that every proc spell id resolves with the expected name, the AuraContainer API, an override binding set and cleared out of combat, an overlapping SKTools Easy Fishing and the `ADDON_ACTION_BLOCKED` count; one PASS / FAIL / SKIP line each and a summary. Output stays English. New file `Modules/SelfTest.lua`.

## Release 0.4.1 — player guides (#66)

- New task-based player guides in English and Czech: `Docs/GUIDE.md` and `Docs/GUIDE.cs.md` (linked from `Docs/README.md`), and a getting-started page in the repository root. No behaviour change.

## Release 0.4.0 — pick your own procs, tooltips, footer (#61)

- **Procs: "Buffs I can see now"** (Settings > Procs): one row per buff you have right now (icon, name, checkbox **Show as proc**). Tick a buff and its icon is shown while the buff is on you, in and out of combat (saved; the combat container follows the id from then on, changes made in combat are applied when it ends). Untick to remove it. Your class's built-in procs are shown ticked and locked; ticked buffs that are not on you at the moment stay listed so you can remove them. The list is read out of combat only (in combat it says so and keeps the last list); it refreshes when the section is shown and when your buffs change. Works for every class, also those without built-in procs. `/wf proc add <spellId>` and `/wf proc ids` use the same storage (`procHUD.learnedIds`, plus the new `procHUD.userIds` for the ticks that can be removed again).
- **Tooltips:** every checkbox, slider and colour swatch in the settings window has a one-sentence tooltip. None of the settings needs a `/reload`.
- **Footer:** the settings window shows `Wayfarer vX.Y.Z`, a **Reset to defaults** button (two clicks: the first turns it into "Really reset?" for 3 seconds) and **Report a problem**, which opens a copyable text with the issues link, addon and client versions, locale, class, the versions of the other forever addons that are loaded and your settings as `key=value` lines (no names or other personal data).
- **First run:** the very first login prints one extra line pointing to the minimap button, `/wf` and the Procs list (`WayfarerDB.welcomed`, never again, also not after a reset).
- **Czech translation (#64):** the whole interface (settings window, tooltips, footer, chat lines, help and usage lines, minimap tooltip) is available in Czech. New `language` setting (`auto` | `en` | `cs`, default `auto`: Czech for a `csCZ` client or when CzechForever is loaded), `/wf lang auto/en/cs` and a **Language** button in Settings > General; open windows update at once. Texts live in `Locale/csCZ.lua`, looked up through `Wayfarer.Lang.T`; English stays the fallback for anything without an entry. Debug and status output and the problem report stay English. Reset to defaults keeps the chosen language.
- `/wf reset` and the Reset button share one code path (`Wayfarer.ResetAll`); the container id list is rebuilt from the saved ids on every Apply and is only pushed to the game when it changed.

## Release 0.3.2 — help text and small fixes (#54)

- Help and usage lines use a slash instead of a pipe between words: the client reads `|r`, `|t`, `|n`, `|k` and similar as escape codes and swallowed part of the text (for example `on|off|reset`).
- `/wf proc test` in combat prints only the refusal (it used to add a contradicting 'test mode off'); the TOC icon path uses single backslashes.

## Release 0.3.1 — audit fixes and polish

- **Proc icons in combat (#47):** in combat the player's auras are secret on this client, so aura-based proc icons did not show while fighting. Procs that make a spell glow are now also read from the proc glow (SPELL_ACTIVATION_OVERLAY_GLOW_SHOW / HIDE and C_SpellActivationOverlay.IsSpellOverlayed), which is readable in combat: Missile Barrage (glow on Arcane Missiles) and Shadow Trance (glow on Shadow Bolt). `/wf proc status` shows the number of glow events. Procs without a glow (Clearcasting / Arcane Concentration, Flurry, ...) can only be shown when the client lets addons read auras.
- **Proc icons in combat, second part (#47):** the proc icons are now drawn by a Blizzard-managed aura container (`Modules/ProcContainer.lua`), which shows icon, duration swipe and stack count from C code, so the addon never has to read the secret aura. It follows the aura ids of your class's procs plus ids learned automatically whenever a proc is readable out of combat (saved, at most 40, `procHUD.learnedIds`). It is built out of combat only; if this client has no such container or refuses it, the old icons are used as before (test mode always uses them). New: `/wf proc add <spellId>`, `/wf proc ids`, `/wf proc container on|off|refresh`; `/wf proc diag` and `/wf proc status` show the container state. NOT verified in the game yet: whether the container shows the player's own auras in combat on this client (see README, "Procs in combat"). `/wf proc auras` no longer fails (its filter list was undefined).
- **#44 Procs:** one aura pass per update, shared by all entries (reusable maps by spell id and by name, no new tables per tick; the by-name fallback is repeated at most once a second while nothing is found, buffs only unless the Arcane Blast stack aura is looked up); the 10 Hz ticker no longer scans the aura list for every missing proc.
- **#44** The "incoming" pip is only cleared by the stop, failure or interrupt of the cast that set it (cast GUID or spell id; when unreadable it stays unless nothing is being cast).
- **#44** A successful Arcane Blast whose spell id is secret (combat) now counts its stack when its START was recognised (assumes the successful cast is the one that started).
- **#44** Saved data with a wrong type for a settings block (for example `procHUD = true`) is repaired with the defaults; `GetProfile` checks the blocks too.
- **#44** Party marks: roster changes are coalesced into one refresh 0.2 s later. The Party marks section shows a hint while friendly nameplates are off.
- **#46 Polish:** shorter addon notes, `X-Website`, `X-License` and `IconTexture` in the .toc; login line `[Wayfarer] vX.Y.Z · /wf`; `/wf settings`; `/wf reset` prints "settings reset"; minimap tooltip "Drag: move"; README: install first, Issues link, fishing overlap note, no version in the heading, no "Coming next".

## Release 0.3.0 — procs for shaman, druid, priest and warlock

- **Upcoming stack (#36):** while an Arcane Blast is being cast the next pip is shown dimmed (the stack is only applied when the cast finishes); it lights up on success and disappears on interrupt, failure or stop. Setting `procHUD.upcoming` (default on), checkbox in the Procs section.
- **#34:** proc icons for more classes (icon only, no stack meter, shown while the buff is up): shaman (Clearcasting from Elemental Focus, Flurry, Nature's Swiftness), druid (Clearcasting from Omen of Clarity, Nature's Grace, Nature's Swiftness), priest (Inner Focus, Spirit Tap, Power Infusion) and warlock (Shadow Trance). Buffs are found by id or by name (English and Czech client text). The ids are unverified; use `/wf proc auras` in the game to check them. Dropped for lack of evidence on Forever: Elemental Mastery (not a spell there) and Tiger's Fury.
- Test mode lights up all proc icons one by one, however many a class has. The settings window lists which classes have procs.
- (#31) Missile Barrage icon, from the former 0.2.14:
- The free-cast buff of the Arcane Concentration talent (Clearcasting icon) is also found by the names Clearcasting / Arcane Concentration (and the Czech texts), not only by id 12536.
- **Fix (#31):** the Missile Barrage proc icon was not shown on Forever. A proc entry was dropped when the game gave no spell info for its aura id (the stack meter had a fallback, procs had none) and a proc was only searched by id. Proc entries are now kept, the aura is found by id or by name (English and Czech client text) and the icon is taken from the aura itself when the spell lookup has none. The icon does not depend on Arcane Blast stacks.

## Release 0.2.13 — less garbage per tick

- `Config.GetProfile()` returns the saved profile directly instead of merging the default table on every call (timer ticks, nameplate updates).
- **Fishing key picker:** the full-screen key capture closes when combat starts (it could swallow the next key).
- **Procs:** `SPELLS_CHANGED` is always listened to, so a module switched off while spell data was still loading re-checks; the player `UNIT_AURA` event no longer runs a full update while the 0.1 s ticker is active; the Arcane Blast aura is read once per update.

## Release 0.2.12 — procs and one-key fishing

- **Procs and timers (mage):** Arcane Blast stack meter (4 pips and the 18 s countdown from the first cast, not refreshed by later casts), shown with the first Blast and gone when the stacks run out. The count is predicted from your casts and corrected from the real aura whenever it is readable (a missing aura never clears the meter). At 4/4 the meter pulses gold and shows what is usable: Arcane Wrath when off cooldown, Arcane Missiles while Missile Barrage is up. Clearcasting, Missile Barrage and Presence of Mind icons. Movable HUD (unlock locks itself after 90 s, test mode ends after 30 s), scale, optional glow over action buttons. Settings section "Procs", `/wf proc` (`debug` and `auras` help find spell ids). Priest, shaman and druid have an empty trigger table, ready for later.
- **One-key fishing** (Settings → Fishing, `/wf fish`): one press loots an open fishing loot window, reels in the bobber when it is the soft-interact target, or casts Fishing (not in combat, swimming, mounted or in a vehicle). Never hooks on its own. The key is an override binding on Wayfarer's own frame, changed only out of combat and released when the module is off or the key is cleared; your own bindings are untouched. By default only while a fishing pole is equipped. While a cast runs: raised interact reach to the bobber and an optional louder splash, put back when the cast ends. A warning when another addon with its own one-key fishing is active.
- Settings window in the BetterBackpack layout: section list on the left (General, Party marks, Procs, Fishing), scrollable content, scrollbar only when needed. The party and raid colour swatches are disabled while "Use the class colour" is on.

## Release 0.1.2

- Settings window uses the same layout as BetterBackpack: section list on the left (General, Party marks, Procs, Fishing), scrollable content on the right, scrollbar only when needed.

## Release 0.1.1

- Settings: the party and raid colour swatches are disabled (greyed out) while "Use the class colour" is on.

## Release 0.1.0 — first version

- Minimap button (left-click settings, right-click marks on/off, drag to move) and one settings window (`/wf`).
- Party and raid marks on nameplates: coloured outline around the health bar and a P / R tag; class colour or one custom colour per group. The Blizzard health bar is not touched.
