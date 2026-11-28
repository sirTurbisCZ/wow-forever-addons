# Wayfarer: player guide

Czech version: [GUIDE.cs.md](GUIDE.cs.md). Technical reference: [README.md](README.md).

## What it is

Wayfarer is one addon with one minimap button and one settings window. It marks party and raid members on nameplates, shows class procs (and an Arcane Blast stack meter for mages) in a small HUD, and lets you fish with one key.

It does not play for you: it never hooks a fish, never casts your rotation and never changes Blizzard's own health bars or action buttons.

## First five minutes

1. Check the install: at character select, Wayfarer must be enabled. A newly installed addon needs a full game restart (`/reload` is not enough the first time). After login you see `[Wayfarer] v0.4.0 · /wf` in chat and a small round button at the minimap.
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
Shaman (Clearcasting from Elemental Focus, Flurry, Nature's Swiftness), druid (Clearcasting from Omen of Clarity, Nature's Grace, Nature's Swiftness), priest (Inner Focus, Spirit Tap, Power Infusion) and warlock (Shadow Trance) show an icon while the buff is up. There is no stack meter. These spell ids are not verified on Forever yet: if an icon is missing, run `/wf proc auras` while the buff is up and report the id and name, or add it yourself as in the previous recipe. Warrior, rogue, hunter and paladin have no built-in procs, but you can still tick buffs.

### I want one-key fishing
1. Settings > Fishing: Fish with one key is on by default, but nothing is bound until you choose a key.
2. Click the Fishing key button, press a key (or a middle or side mouse button). Escape or left/right click cancels. Or `/wf fish key F` (`ALT-F`, `BUTTON4`). Clear removes it.
3. Equip a fishing pole (by default the key is taken only then).
4. Press the key: it casts. When you see or hear the splash, press again: it reels in. With Auto Loot off, the next press takes the loot. One press is one action.
5. Your own key bindings are not changed; Wayfarer overrides the key while fishing is on and tells you if it replaces one of yours.

If it does not work: SKTools Easy Fishing and other one-key fishing addons overlap with this. Use only one of them on the same key; the settings and `/wf fish status` warn when another is active.

### I want to check what is going on
`/wf status` shows what is enabled. `/wf proc status` says why the procs HUD runs or not. `/wf proc diag` (in combat with a proc up) shows what the client lets the addon read. `/wf fish status` shows the key and conflicts.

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
| Louder splash | off | Sound effects at full volume during a cast, put back after |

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
| `/wf proc container on` / `off` / `refresh` | Combat icon container or old icons only |
| `/wf fish on` / `off` / `key <KEY>` / `clear` | One-key fishing |
| `/wf lang auto` / `en` / `cs` | Language |
| `/wf reset` | Default settings |
| `/wf help` | Command list |
| Diagnostics: `/wf status`, `/wf proc status`, `/wf proc diag`, `/wf proc auras`, `/wf proc debug`, `/wf fish status` | see the recipe "I want to check what is going on" |

## When something does not work

1. Is Wayfarer enabled at character select? After a new install restart the game fully; after an update `/reload`.
2. In combat the game limits what addons can read: proc icons come from the container, and some changes (fishing key, container) wait until combat ends.
3. Conflicts: SKTools Easy Fishing or another fishing addon on the same key.
4. Turn a part off: `/wf marks off`, `/wf proc off`, `/wf fish off`, `/wf minimap off`.
5. Version: shown in the login line, at the bottom of the settings window (Wayfarer vX.Y.Z) and in `/wf status`.
6. Report: Settings > Report a problem opens a text with versions and settings (no personal data). Press Ctrl+C, paste it into a new issue at https://github.com/sirTurbisCZ/wow-forever-addons/issues and describe what you did.

## Limits and good to know

- Not verified in the game yet: that the container shows your own auras in combat on this client, the Arcane Blast window (assumed 18 s) and whether a new cast refreshes it (both are learned from the real aura; `/wf proc status` shows default or learned), and the proc ids of shaman, druid, priest and warlock.
- Procs without a glow (for example Clearcasting, Flurry) can only be shown in combat through the container.
- Marks need friendly nameplates and are created out of combat.
- Only your own class is tracked for built-in procs.
- Nothing is sent anywhere; the saved data is the addon's settings.
<!-- screenshot: Arcane Blast meter with 4 pips and the countdown -->
<!-- screenshot: party marks on nameplates -->
