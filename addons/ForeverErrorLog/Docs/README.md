# Forever Error Log

New here? Read the guide: [GUIDE.md](GUIDE.md) / [GUIDE.cs.md](GUIDE.cs.md)

Captures Lua errors from **all** addons into SavedVariables so you can share them without fighting the Blizzard error popup queue.

## Install

1. Download the latest `ForeverErrorLog-*.zip` from [Releases](https://github.com/sirTurbisCZ/wow-forever-addons/releases).
2. Extract it to `World of Warcraft/_forever_/Interface/AddOns/ForeverErrorLog`.
3. Enable the addon at character select. A newly installed addon needs a full game restart (`/reload` is not enough).

Expect `[ForeverErrorLog] v0.5.0 · /felog` in chat (`· capture OFF (/felog on)` when capture is disabled).

## Commands

| Command | What it does |
|---------|----------------|
| `/felog` | Open or close the error window (same as the minimap button) |
| `/felog settings` | Open the error window |
| `/felog minimap` | Show or hide the minimap button |
| `/felog blink on` / `/felog blink off` | The minimap button blinks for about 2 s on a new error while the window is closed (default on) |
| `/felog taint on` / `/felog taint off` | Record blocked/forbidden addon actions (default on) |
| `/felog help` | Help and status |
| `/felog list` | Summary of this session's errors (last 15) |
| `/felog dump` | Recent errors with stacks, printed to chat |
| `/felog session` | Tail of this load's session log |
| `/felog archive [dump]` | Error lists of earlier loads (last 8 are kept) |
| `/felog clear` | Clear the error list (it is archived first) |
| `/felog selftest` | Diagnostic: checks in the running game that a deliberate error is stored with the right addon and still reaches the previous handler, that the taint events are registered, `debugstack` works and the issue text stays under 60000 characters; one PASS / FAIL / SKIP line each and a summary (English) |
| `/felog reset` | Reset settings to defaults and clear the log |
| `/felog on` / `/felog off` | Enable or disable capture. **Off** hands errors to the default handler. |
| `/felog ui on` / `/felog ui off` | Show or hide the Blizzard error popup. Saved; survives `/reload` and relog. |
| `/felog dev on` / `/felog dev off` | Developer telemetry (off by default) |
| `/felog lang auto` / `en` / `cs` | Interface language (see Language) |

Aliases: `/ferrors`, `/forevererrors`. `/felog history` and `/felog ls` are aliases of `archive` and `list`.

## Error window

`/felog` or a left-click on the minimap button opens a window with this session's errors, newest first, 20 per page. Click into the text, press Ctrl+A then Ctrl+C to copy the whole report (it starts with the issues link, client build, locale and addon versions) and paste it into a bug report. **This session** / **Previous** switch between the current and the last saved list, **Clear** empties the list shown (on **Previous** it asks for a second click), a page that is too long ends with a "page truncated" line, Esc closes. Drag the window or the minimap button to move them.

**Filter** (bottom left) cycles through "All addons" and the addons that have errors in the list shown; the list and the text you copy are limited to that addon. **Copy for GitHub issue** opens a small box with a ready title (`<addon>: <first line of the error>`), the same header and one error with its stack, plus the issues link: click into an error in the list first to pick it, otherwise the first error of the page is used. Click into the box, Ctrl+C, paste into a new issue; Esc closes it. The hint and the text remind you to check for character, guild and realm names before posting publicly. Errors caused by Blizzard combat restrictions (secret values, taint, blocked actions) get one extra line naming the addon to report it to; nothing is disabled. The bottom of the window shows the version and the issues link.

The first time after a new install FElog prints `First time with ForeverErrorLog? /felog opens the error window.` once. When a new error is recorded and the window is closed, the minimap button blinks for about 2 seconds (`/felog blink off` turns that off).

Blocked or forbidden addon actions (taint) appear in the list as `[blocked] <addon> tried <function>`; `/felog taint off` stops that.

## Language

The window, minimap tooltip, chat messages and help are available in English and Czech. `/felog lang auto/en/cs` or the **Language** button at the bottom of the error window switches it; the setting is saved as `language`. `auto` (default) uses Czech with a Czech game client or when the **CzechForever** addon is loaded (it ships fonts with Czech diacritics; the default fonts may lack them), otherwise English. Error messages, stacks, the report header and the *Copy for GitHub issue* text always stay English.

## Default behavior

- Errors are **collected** into `ForeverErrorLogDB`; a short `[ForeverErrorLog]` line appears in chat for each **new** error.
- The Blizzard error popup is **off** by default (it queues old errors and is painful to dismiss). `/felog ui on` turns it back on and stays on.
- Identical errors are counted, not repeated.
- Every `/reload` or login starts a fresh error list; the previous one is moved to the archive (`/felog archive`).
- Capture off (`/felog off`) or a failure inside FElog never swallows an error: it goes to the normal handler.
- If **BugGrabber** is installed, FElog listens to it instead of replacing the error handler.

## Sharing a bug

1. Reproduce the error (or wait until it appears — chat shows the `[ForeverErrorLog]` line).
2. `/reload` once (or log out) so SavedVariables are written to disk.
3. Send this file:

`World of Warcraft/_forever_/WTF/Account/<Account>/SavedVariables/ForeverErrorLog.lua`

Inside: `errors` (this load), `errorArchive` (earlier loads, trimmed to 1000 characters per message/stack) and `sessionLog` (this load).

You can also use `/felog list` and `/felog dump` for a quick view in chat.

## Notes

- The Forever client has no `io` library, so addons cannot write files; everything goes to SavedVariables.
- Developer telemetry (`/felog dev on`) lets other addons (for example Plateband) append diagnostic lines and status data to the session log. Nothing is sent anywhere.

## Issues

Bug reports and ideas: [github.com/sirTurbisCZ/wow-forever-addons/issues](https://github.com/sirTurbisCZ/wow-forever-addons/issues).

## Troubleshooting

| Symptom | What to try |
|---------|-------------|
| Addon does not load | Folder name must be exactly `ForeverErrorLog` and the `.toc` must be inside it |
| No errors captured | `/felog on`, then `/reload`; confirm another addon actually errors |
| Want the Blizzard popup | `/felog ui on` |
| Want a clean slate | `/felog clear` (list) or `/felog reset` (settings + list) |
