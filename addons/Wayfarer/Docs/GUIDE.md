# Wayfarer: player guide

Czech version: [GUIDE.cs.md](GUIDE.cs.md). Technical reference: [README.md](README.md).

## What it is

Wayfarer is one addon with one minimap button and one settings window. It marks party and raid members on nameplates, shows class procs (and an Arcane Blast stack meter for mages) in a small HUD, and lets you fish with one key.

It does not play for you: it never hooks a fish, never casts your rotation and never changes Blizzard's own health bars or action buttons.

## First five minutes

1. Check the install: at character select, Wayfarer must be enabled. A newly installed addon needs a full game restart (`/reload` is not enough the first time). After login you see `[Wayfarer] v0.5.2 · /wf` in chat and a small round button at the minimap.
2. Open the settings: left-click the minimap button or type `/wf`. Sections on the left: General, Party marks, Procs, Fishing. Hover any option for a one-line explanation.
3. Worth changing now: in Party marks pick the colour mode; in Fishing choose your key; in Procs tick the buffs you want as icons.
4. Check it works: join a group and look at the nameplates of your party; for procs use `/wf proc test` (out of combat).
5. The language follows your client; change it with `/wf lang`.

## Recipes

### I want to see party and raid members on nameplates
1. Turn on friendly player nameplates in the game: Options > Nameplates. The settings window shows an orange hint while they are off.
2. Be in a group.
3. Each member gets a coloured outline around the health bar and a small tag left of it: P for party, R for raid.
4. Settings > Party marks: Use the class colour (default on) gives every class its own colour. Turn it off to use one colour for party and one for raid (the two colour swatches become active). Outline thickness is 1 to 4.
5. Switch it off and on with the minimap button's right-click or `/wf marks off` / `on`.

If it does not work: a nameplate seen for the first time in combat gets its mark after the fight.

### I want to use the minimap button
- Left-click: settings window. Right-click: party marks on or off. Drag: move it around the minimap (saved).
- No button? Wayfarer is also in the addon list of the minimap's addon button (click: settings), and in Options > AddOns > Wayfarer the **Open settings** button opens the same window.
- Lost it? `/wf minimap reset`. Hide or show it: `/wf minimap off` / `on`, or Settings > General > Show the minimap button.

### I want the Arcane Blast stack meter (mage)
1. Procs must be enabled (default on) and Arcane Blast stack meter ticked.
2. Cast Arcane Blast. The meter has 4 pips and a countdown number (seconds left) to the right; it appears with the first Blast and disappears when the stacks run out.
3. While a Blast is being cast, the next pip is shown dimmed (incoming). It lights up when the cast succeeds and goes out if you are interrupted or the cast fails.
4. At 4/4 the meter pulses gold and, with the dump hint on, shows Arcane Wrath and Arcane Missiles icons.
5. In combat the game may hide the real stack count, so Wayfarer predicts it from your casts and corrects it when the aura is readable.

### I want to move or lock the HUD, and test it
1. Out of combat type `/wf proc test` (or Settings > Procs > Test mode): fake 0 to 4 stacks and all proc icons light up one by one. It ends by itself after 30 seconds.
2. Click Unlock position (or `/wf proc unlock`) and drag the HUD. It locks itself after 90 seconds, or use `/wf proc lock`.
3. Scale % changes the size (50 to 200). `/wf proc reset` returns position and scale to default.

### I want proc icons that also work in combat
In combat the game hides your auras from addons. Wayfarer therefore lets a Blizzard-made aura container draw the icons (icon, duration swipe, stack count); Wayfarer never reads the aura. Missile Barrage and Shadow Trance also mark their spell through the proc glow, which is readable in combat.
1. Settings > Procs > Proc icons must be ticked.
2. If you see no icons in combat, run `/wf proc diag` in combat with a proc up and `/wf proc container off` to fall back to the old icons (they always work out of combat).
3. Restricted on this client: Wayfarer cannot read your auras in combat, and the container is built out of combat only (login, entering the world, end of combat), so changes made in combat apply after it.

### I want to choose which buffs show as procs
1. Out of combat open Settings > Procs and scroll to Buffs I can see now: one row per buff you have right now.
2. Tick Show as proc next to a buff. It gets an icon while it is on you, in and out of combat. Untick to remove.
3. Your class's built-in procs are ticked and locked. The list holds at most 40 saved buffs.
4. In combat the list cannot refresh and keeps its last state.
5. By hand: `/wf proc add <spellId>`; the id of a buff you have is shown by `/wf proc auras`. `/wf proc ids` lists the followed ids.

### I want procs on another class
Every class has built-in proc icons that show while the buff is up. There is no stack meter outside the mage.

| Class | Proc | What it tells you | Ids |
|---|---|---|---|
| Mage | Clearcasting | your next spell costs no mana | tested |
| Mage | Missile Barrage | Arcane Missiles is empowered (the game also lights up that spell) | tested |
| Mage | Presence of Mind | your next spell is instant | tested |
| Mage | Heating Up | crits stack and make the next Pyroblast faster (the game lights up Pyroblast) | unverified |
| Mage | Fingers of Frost | 2 charges for 15 s | unverified |
| Shaman | Clearcasting (Elemental Focus) | your next damage spell costs less mana | unverified |
| Shaman | Flurry | faster attacks after a critical hit | unverified |
| Shaman | Nature's Swiftness | your next nature spell is instant | unverified |
| Shaman | Maelstrom Weapon | stacks up to 5, each makes Lightning Bolt 20 % faster and cheaper | unverified |
| Druid | Clearcasting (Omen of Clarity) | your next spell costs no mana | unverified |
| Druid | Nature's Grace | your next spell is cast faster | unverified |
| Druid | Nature's Swiftness | your next nature spell is instant | unverified |
| Druid | Eclipse | Wrath charges the next Starfires, up to 4 | unverified |
| Priest | Inner Focus | your next spell costs no mana and crits more | unverified |
| Priest | Spirit Tap | faster mana regeneration for a while after a kill | unverified |
| Priest | Power Infusion | more spell power and cheaper spells for a short time | unverified |
| Priest | Holy Purpose (Searing Light) | your next Holy Nova costs no mana | unverified |
| Warlock | Shadow Trance (Nightfall) | your next Shadow Bolt is instant (the game lights up Shadow Bolt) | unverified |
| Warlock | Decimation | a 10 s window that empowers Soul Fire | unverified |
| Paladin | Infusion of Light | your next Holy Light is faster | unverified |
| Paladin | Redoubt | more block chance for 10 s after you are hit | unverified |
| Warrior | Enrage | an Enrage buff that can start after a damaging hit | unverified |
| Warrior | Flurry | +10 % attack speed for 15 s | unverified |
| Hunter | Quick Shots | +30 % ranged haste for 12 s | unverified |
| Hunter | Rapid Killing | the next shot after a kill hits harder, 20 s | unverified |
| Rogue | Remorseless | more crit on your next strike for 20 s after a kill | unverified |

The icon only shows that the buff is on you; Wayfarer does not change what the buff does. The short descriptions are the usual Classic meaning or taken from the addon's code notes, so the exact numbers on Forever may differ. "Unverified" means the spell id comes from a public source and has not been confirmed on Forever yet: ids unverified, check with `/wf proc auras` while the buff is up. Wake of Fire, Revelation and Vengeance are left out on purpose (not sure enough), and so are abilities that merely become usable (Overpower, Revenge, Riposte, Mongoose Bite) and cooldown buffs.

If an icon is missing: run `/wf proc auras` while the buff is up and report the id and name, or add it yourself as in the previous recipe.

### I want one-key fishing
1. Settings > Fishing: Fish with one key is on by default, but nothing is bound until you choose a key.
2. Click the Fishing key button, press a key (or a middle or side mouse button). Escape or left/right click cancels. Or `/wf fish key F` (`ALT-F`, `BUTTON4`). Clear removes it.
3. Equip a fishing pole (by default the key is taken only then).
4. Press the key: it casts. When you see or hear the splash, press the same key again: it catches the fish. While the line is in the water the key does not cast again. With Auto Loot off, the next press takes the loot. One press is one action.
5. Your own key bindings are not changed; Wayfarer overrides the key while fishing is on and tells you if it replaces one of yours.

If it does not work: SKTools Easy Fishing and other one-key fishing addons overlap with this. Use only one of them on the same key; the settings and `/wf fish status` warn when another is active.

### I want to see quest items and gathering nodes
1. Settings > General: tick **Highlight quest items and gathering nodes**, or type `/wf highlight on`. It is off by default.
2. Quest items in the world sparkle.
3. With Herbalism or Mining, walk up to a herb or ore node and face it (about 20 yards). Gold sparkles rise from it, under the game's own pick or herb icon. The game picks one object at a time, so only the nearest one in front of you is marked; nothing shows in combat.
4. This changes game settings (loot sparkle and interact targeting), so the game may also pick other objects near you. Untick to get your own values back; do that before you remove Wayfarer.

If it does not work: node names are recognised on an English game client only. `/wf highlight` shows the professions found.

### I want to check what is going on
`/wf status` shows what is enabled. `/wf proc status` says why the procs HUD runs or not. `/wf proc diag` (in combat with a proc up) shows what the client lets the addon read. `/wf probe cdm` (read-only) lists as PASS / INFO lines what the client lets the addon see of the Cooldown Manager; `/wf probe cdm arm` takes the same sample 2 s into the next combat and when it ends, and prints both after combat. `/wf fish status` shows the key and conflicts. `/wf selftest` checks the pieces in the running game (proc spell ids, the combat icon container, the fishing key binding round trip, an overlapping SKTools Easy Fishing, blocked actions) and prints one PASS / FAIL / SKIP line each; paste it into an issue if something is off.

### I want to check that Wayfarer works in my game (selftest)
1. Out of combat type `/wf selftest`.
2. It prints one PASS, FAIL or SKIP line each for: the proc spell ids of your class (do they resolve with the expected name), the combat icon container, the fishing key (a test key is set and cleared again), an overlapping SKTools Easy Fishing, and the number of actions the game blocked (should be 0). The last line is a summary. The output is English.
3. A FAIL on a proc id names the id and what the game answered: that id is wrong on Forever, report it with the output of `/wf proc auras`. SKIP means the check needs something first (for example to be out of combat).
4. It changes nothing you would notice. Paste the output into an issue when something is off.

### I want to report a problem
1. Open the settings (`/wf`), click **Report a problem** at the bottom, press Ctrl+C in the box.
2. The text holds: the issues link, the Wayfarer version, client build, locale, your class (for example MAGE), the versions of the loaded addons from this collection and your settings as `key=value` lines. It has no character, guild or realm names: only known setting keys are listed, a value is printed only when it is a short plain word or number (else `?`), and lists show only their numbers.
3. Paste it into a new issue at https://github.com/sirTurbisCZ/wow-forever-addons/issues, add the output of `/wf selftest` and say what you did. Still glance over your own message for names before posting publicly.

### I want to change the language
`/wf lang auto`, `/wf lang en` or `/wf lang cs`, or the Language button in Settings > General. Auto means Czech for a Czech client or when CzechForever is loaded. No `/reload` needed. Diagnostic output and the problem report stay English.

### I want to reset everything
Settings > Reset to defaults (click twice; the first turns it into Really reset? for 3 seconds), or `/wf reset`. The chosen language is kept.

## Settings explained

None of the settings needs a `/reload`.

**General**

| Option | Default | What it does |
|---|---|---|
| Show the minimap button | on | Shows or hides the round button |
| Highlight quest items and gathering nodes | off | Quest items sparkle; your herb and ore nodes get gold sparkles |
| Language | Auto | Auto, English or Čeština |

**Party marks**

| Option | Default | What it does |
|---|---|---|
| Mark party and raid members on nameplates | on | Whole module |
| Coloured outline around the health bar | on | The outline |
| Small tag (P / R) left of the bar | on | The tag |
| Use the class colour | on | Off = the two colours below |
| Party colour / Raid colour | green / orange | Used only without class colour |
| Outline thickness | 2 | 1 to 4 |

**Procs** (Procs and timers)

| Option | Default | What it does |
|---|---|---|
| Enable procs and timers | on | Whole module |
| Arcane Blast stack meter (mage only) | on | Pips and timer |
| Show the next stack dimmed while the cast runs | on | The incoming pip |
| Proc icons | on | Icons of procs and ticked buffs |
| Dump hint at max stacks | on | Arcane Wrath and Missiles at 4/4 |
| Glow on action bar buttons (own overlay) | off | Extra glow over matching buttons; the buttons are not changed |
| Scale % | 100 | 50 to 200 |
| Unlock position, Test mode, Reset position | | Place the HUD |
| Buffs I can see now | | Tick Show as proc |

**Fishing**

| Option | Default | What it does |
|---|---|---|
| Fish with one key | on | Nothing is bound until a key is set |
| Fishing key / Clear | not set | Choose or remove the key |
| Only while a fishing pole is equipped | on | Take the key only with a pole |
| Reach the bobber with the key | on | Raises interact range during a cast, put back after |
| Splash only | off | While the line is out: sound on (also if you play without it), effects and master volume at full, music, ambience and dialog silent. Everything is put back when the cast ends. Other game effects near you are loud too |

## Commands

Also `/wayfarer`.

| Command | What it does |
|---|---|
| `/wf`, `/wf settings` | Open or close settings |
| `/wf marks on` / `off` | Party and raid marks |
| `/wf minimap on` / `off` / `reset` | The minimap button |
| `/wf proc on` / `off` | Procs and timers |
| `/wf proc test` / `unlock` / `lock` / `reset` | Place the HUD |
| `/wf proc add <spellId>` / `ids` | Add a buff as proc / list followed ids |
| `/wf proc auras` | List the buffs and debuffs on you with their ids (use it to check or report a proc id) |
| `/wf proc container on` / `off` / `refresh` | Combat icon container or old icons only |
| `/wf fish on` / `off` / `key <KEY>` / `clear` | One-key fishing |
| `/wf highlight on` / `off` | Quest items and gathering nodes |
| `/wf lang auto` / `en` / `cs` | Language |
| `/wf reset` | Default settings |
| `/wf help` | Command list |
| Diagnostics: `/wf status`, `/wf proc status`, `/wf proc diag`, `/wf proc auras`, `/wf proc debug`, `/wf probe cdm`, `/wf fish status`, `/wf selftest` | see the recipe "I want to check what is going on" |

## When something does not work

1. Is Wayfarer enabled at character select? After a new install restart the game fully; after an update `/reload`.
2. In combat the game limits what addons can read: proc icons come from the container, and some changes (fishing key, container) wait until combat ends.
3. Conflicts: SKTools Easy Fishing or another fishing addon on the same key.
4. Turn a part off: `/wf marks off`, `/wf proc off`, `/wf fish off`, `/wf minimap off`.
5. Version: shown in the login line, at the bottom of the settings window (Wayfarer vX.Y.Z) and in `/wf status`.
6. Report: Settings > Report a problem opens a text with versions and settings (no personal data). Press Ctrl+C, paste it into a new issue at https://github.com/sirTurbisCZ/wow-forever-addons/issues and describe what you did.

## Limits and good to know

- Not verified in the game yet: that the container shows your own auras in combat on this client, the Arcane Blast window (assumed 18 s) and whether a new cast refreshes it (both are learned from the real aura; `/wf proc status` shows default or learned), and the proc ids of every class except the tested mage ones (Clearcasting, Missile Barrage, Presence of Mind). Some procs may therefore show no icon until the id is confirmed.
- Procs without a glow (for example Clearcasting, Flurry) can only be shown in combat through the container.
- Marks need friendly nameplates and are created out of combat.
- Only your own class is tracked for built-in procs.
- Nothing is sent anywhere; the saved data is the addon's settings.
## Troubleshooting

- **No icon for a proc:** the id may be wrong on Forever. Get the buff, run `/wf proc auras`, and report the id and name, or tick the buff under Settings > Procs > Buffs I can see now.
- **No proc icons in combat:** `/wf proc diag` in combat with a proc up, then `/wf proc container off` for the old icons.
- **No marks on nameplates:** turn on friendly player nameplates (Options > Nameplates) and be in a group; a plate first seen in combat gets its mark after the fight.
- **Fishing key does nothing:** pick a key (`/wf fish key F`), equip a pole, `/wf fish status`; another one-key fishing addon (SKTools Easy Fishing) on the same key conflicts.
- **No minimap button:** `/wf minimap reset`, or use the addon list of the minimap's addon button or Options > AddOns > Wayfarer.
- **Something is off:** `/wf selftest`, then **Report a problem** and paste both into an issue. Errors: `/felog` if ForeverErrorLog is installed.

<!-- screenshot: Arcane Blast meter with 4 pips and the countdown -->
<!-- screenshot: party marks on nameplates -->
