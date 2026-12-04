# Contributing

## Issues

[Open a new issue](https://github.com/sirTurbisCZ/wow-forever-addons/issues/new/choose) and pick a form. English or Czech are both fine. One problem or idea per issue.

| Form | Use it for | What helps most |
|---|---|---|
| Bug report | broken, blocked, slow or wrong-looking behaviour | exact steps, the **Report a problem** text, `/felog` errors |
| Idea or improvement | new features and easier use | the situation in game, and how to check that it works |
| Game data | proc icons, spell ids, drop sources, also "this works" | `/wf proc auras` while the buff is up |

Proposals fit best when they keep the addons simple: few options, one minimap button and one settings window each, nothing heavy at login or per frame. The addons show information and never play for you: no action without a key press or click, no rotation advice, no interrupt or cooldown logic, no automatic marking or targeting.

### What happens next

| Label | Meaning |
|---|---|
| `needs-triage` | new, not looked at yet |
| `needs-info` | we asked a question; the issue may be closed if nothing comes back |
| `confirmed` | reproduced, or the cause is found; accepted ideas get this label too |
| `needs-live-test` | the change passes offline tests but must still be tried in the game |
| `duplicate`, `wontfix` | closed, with a link or a reason |

An issue is closed by the pull request that fixes it. The release that contains it is named in the addon's `Docs/CHANGELOG.md` with the issue number.

## Changes

Every fix and feature goes through an issue first. Pull requests reference it (`Closes #N` in the description) so it closes on merge.

Before opening a pull request, run the syntax check on every Lua file:

```sh
find addons -name '*.lua' -type f -exec luac5.1 -p {} \;
```

## Releases

A release is a tag named `<addon>-v<version>`: `felog`, `plateband`, `betterbackpack`, `wayfarer`, `auctionwell`, `seekwell` or `seekwell-locations`, for example `plateband-v0.8.1`. The version must equal the `## Version` in the addon's `.toc`. Push tags one at a time. The workflow checks the version, syntax-checks the Lua files, builds the zip and publishes a GitHub Release using the newest section of the addon's `Docs/CHANGELOG.md`.
