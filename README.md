# wow-forever-addons

Addons for **World of Warcraft Forever** (Interface 16001), shipped as a monorepo.

Install from [Releases](https://github.com/sirTurbisCZ/wow-forever-addons/releases): download the zip of the addon you want, extract so you get `Interface/AddOns/<AddonName>/`, then `/reload` in game.

**New here?** Start with [Getting started](GETTING-STARTED.md) ([česky](GETTING-STARTED.cs.md)): which addon you need, how to install and update, where each addon's settings are (Esc > Options > AddOns > **Open settings**, the AddOns menu at the minimap, the addon's own button or slash command), how to check that everything loaded, what to do and what to paste into an issue when something breaks, and an FAQ.

## Addons

| Addon | Slash | What it does | Guide |
|-------|-------|--------------|---|
| [ForeverErrorLog](addons/ForeverErrorLog/Docs/README.md) | `/felog` | Collects Lua errors from all addons into SavedVariables and a window you can copy a GitHub issue text from. The Blizzard error popup is off by default (`/felog ui on` brings it back). | [guide](addons/ForeverErrorLog/Docs/GUIDE.md) · [česky](addons/ForeverErrorLog/Docs/GUIDE.cs.md) |
| [Plateband](addons/Plateband/Docs/README.md) | `/pb` | One aura row above each nameplate's name: your debuffs and other players' debuffs on enemies, debuffs and short buffs on friendly units, dispellable enemy buffs. Colour-coded with a shape cue per kind, with tooltips; **My debuffs first** shows only your own debuffs on enemies. | [guide](addons/Plateband/Docs/GUIDE.md) · [česky](addons/Plateband/Docs/GUIDE.cs.md) |
| [BetterBackpack](addons/BetterBackpack/Docs/README.md) | `/bb` | Category-lane bags that open, close and use items in combat like the game's bags (`/bb combat` records what the bag did), a Junk lane that sells everything in it, per-character rules and an auto-destroy Trash lane. Auctions are not posted for you. | [guide](addons/BetterBackpack/Docs/GUIDE.md) · [česky](addons/BetterBackpack/Docs/GUIDE.cs.md) |
| [Seekwell](addons/Seekwell/Docs/README.md) | `/sw` | Find items and mobs: drop tables of your target (hotkey), a browser with search and a zone map, silver map pins, wishlist with alerts and a reminder when you enter a dungeon, a Quest items page, learning from your loot. Reads Tnny's Mob Loot and, optionally, the forever-db data. | [guide](addons/Seekwell/Docs/GUIDE.md) · [česky](addons/Seekwell/Docs/GUIDE.cs.md) |
| [Seekwell_Locations](addons/Seekwell_Locations/Docs/README.md) | — | Optional data for Seekwell: original Classic mob spawn points (GPL-3.0), loaded on demand. | — |
| [Wayfarer](addons/Wayfarer/Docs/README.md) | `/wf` | One minimap button and one settings window: party / raid nameplate marks, procs and timers for every class (mage Arcane Blast meter; proc ids other than the tested mage ones are unverified), one-key fishing, an optional highlight of quest items and gathering nodes. | [guide](addons/Wayfarer/Docs/GUIDE.md) · [česky](addons/Wayfarer/Docs/GUIDE.cs.md) |
| [Auctionwell](addons/Auctionwell/Docs/README.md) | `/aw` | Auction house window: search, buy, sell and cancel on your clicks only, price history and trend, break-even floor price, sniper that only alerts, profit ledger, and a tooltip line on gear saying whether to vendor, auction or disenchant. | [guide](addons/Auctionwell/Docs/GUIDE.md) · [česky](addons/Auctionwell/Docs/GUIDE.cs.md) |

Each addon has its player documentation in `Docs/README.md` (reference) and `Docs/GUIDE.md` / `Docs/GUIDE.cs.md` (task-first guide) and its history in `Docs/CHANGELOG.md`. Each addon also has a read-only check for bug reports: `/bb selftest`, `/pb selftest`, `/wf selftest`, `/sw selftest`, `/felog selftest` (and `/bb combat` for the bag in combat); [Getting started](GETTING-STARTED.md) explains what to paste into an issue.

## Issues and contributing

Found a bug or have an idea? Open an [issue](https://github.com/sirTurbisCZ/wow-forever-addons/issues); see [CONTRIBUTING.md](CONTRIBUTING.md) for what to include.

## Release tags

`felog-v<version>`, `plateband-v<version>`, `betterbackpack-v<version>`, `wayfarer-v<version>`, `auctionwell-v<version>`, `seekwell-v<version>`, `seekwell-locations-v<version>` — for example `plateband-v0.8.1`. The version must equal the `## Version` in the addon's `.toc`. A tag builds a zip whose root is the addon folder and publishes it as a GitHub Release with the newest changelog section as its notes (the workflow also syntax-checks every Lua file first, and only accepts tags on commits that are on `main`).

## License

[MIT](LICENSE). Exception: `addons/Seekwell_Locations` carries third-party spawn data under GPL-3.0 (see its `LICENSE.txt` and `DATA-CREDITS.txt`).
