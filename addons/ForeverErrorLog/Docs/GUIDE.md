# Forever Error Log - player guide

Short and practical. The full reference is in [README.md](README.md). Czech version: [GUIDE.cs.md](GUIDE.cs.md).

## What it is

Forever Error Log (FElog) catches the Lua errors of all your addons and keeps them in a window you can copy from, so you can send them to the addon author instead of fighting the Blizzard error popup. It does **not** fix errors, it does not send anything anywhere on its own, and it cannot write files (the client has no file access).

## First five minutes

1. At character select, open the AddOns list and check that **ForeverErrorLog** is enabled. A newly installed addon needs a full game restart, `/reload` is not enough.
2. Log in. Expect this line in chat: `[ForeverErrorLog] v0.5.0 · /felog`. If it ends with `capture OFF (/felog on)`, capture is disabled: type `/felog on`.
3. On a brand-new install you also see `First time with ForeverErrorLog? /felog opens the error window.` once.
4. Type `/felog`. The error window opens (empty is good: `No errors stored.`). There is no separate settings window; options are slash commands (see Settings explained).
5. Leave the defaults: the Blizzard popup is off, errors are collected quietly, and the minimap button blinks when a new one arrives.

## Recipes

### I want to know what it records and why

It records Lua errors from every addon (message, a call stack, the addon name, how many times it repeated) and, optionally, blocked addon actions. Use it when something looks broken, an addon misbehaves, or an author asks "do you get any errors?".

### I want to open the error window

1. Type `/felog` (it opens and closes the window; `/ferrors` and `/forevererrors` work too), or left-click the minimap button.
2. Drag the window or the button to move them. Esc closes the window.
3. Right-click on the button only prints a hint to chat.
4. No button? ForeverErrorLog is also in the addon list of the minimap's addon button, and Options > AddOns > Forever Error Log has an **Open settings** button; both open the same window.

### I want to read an error

Errors are listed newest first, 20 per page; use the `<` and `>` buttons to change page. Each looks like `1. [AddonName] ×3 message`: the number, the addon, a repeat count (only if more than one), the message, then the stack below it. Identical errors are counted, not repeated. The top of the window shows the report header and "View: ... - N error(s) - page X/Y".

### I want to copy the whole report and send it

1. `/felog`, click into the text, press Ctrl+A, then Ctrl+C.
2. Paste it into your message or a new issue. The header already contains the issues link, the FElog version, the game client build, the locale and the versions of the loaded Forever addons.

### I want a ready text for a GitHub issue

1. In the list, click into the error you want (otherwise the first error of the page is used).
2. Click **Copy for GitHub issue**.
3. In the small box, press Ctrl+C. Esc closes it.
4. Check the text for character, guild and realm names before posting publicly (the box and the text itself remind you: "Check for character, guild and realm names before posting publicly"). Open a new issue at the Issues link and paste. The first line is `Title: <addon>: <first line of the error>`; use it as the issue title.

### I want to understand the "Blizzard combat restriction" line
1. Some errors get one extra line in the window and in the "Copy for GitHub issue" text: `Blizzard combat restriction in <addon>; report it to that addon's author`.
2. It appears when the error mentions secret values, taint, or a blocked or forbidden action (`ADDON_ACTION_BLOCKED` / `ADDON_ACTION_FORBIDDEN`). It means the game itself refused something that addon tried, usually in combat.
3. It is only a note: FElog never disables any addon. Report the error to the author of the addon named in the line, with the copied text.

### I want to check that error capture works (selftest)
1. Type `/felog selftest`.
2. FElog sends one deliberate error through its real handler and checks that it is stored under the addon ForeverErrorLog and that the handler that was active before still receives it. A probe stands in for that handler, so no popup appears. The test error is removed again afterwards; your list is left as it was.
3. It also checks that the blocked-action events are registered, that `debugstack` returns a stack, and that the issue text of a huge error stays within 60000 characters.
4. The result is one PASS, FAIL or SKIP line each and a summary (English). All PASS = capture works. Paste a FAIL into an issue.

### I want to see only one addon's errors

Click the **Filter** button (bottom of the window). Each click cycles through "All addons" and the addons that have errors in the current list. The list and the text you copy follow the filter.

### I want to see this session or the previous one

Click **This session** or **Previous**. A new list starts at every login and `/reload`; the previous one is kept (the last 8 are archived, **Previous** shows the most recent). In chat, `/felog list` shows the last 15 of this session and `/felog archive` summarises older ones.

### I want to clear the errors

1. Click **Clear**. On **This session** it clears at once (the list is archived first, so it shows under **Previous**).
2. On **Previous** the button changes to **Really clear?**; click again within 3 seconds to confirm. This one is permanent.
3. In chat, `/felog clear` does the same as Clear on the current session.

### I want to turn capture off or on

1. `/felog off` stops capture; errors then go to the default handler only.
2. `/felog on` starts it again.
3. To check the state, look at the login line: `capture OFF (/felog on)` means it is off.

### I want the Blizzard error popup back

`/felog ui on` shows it again, `/felog ui off` hides it. The choice is saved across `/reload` and relog. `/felog ui` alone prints the current value. Capture works either way.

### I want to see blocked addon actions (taint)

`/felog taint on` (default) records when the game blocked or forbade an addon from doing something. They appear as `[blocked] <addon> tried <function>` (or `[forbidden] ...`). It means an addon tried a protected action, usually in combat or from tainted code; it is a hint for the author, not always a visible problem. `/felog taint off` stops recording.

### I want the minimap button to stop blinking

It glows for about 2 seconds when a new error arrives and the window is closed. `/felog blink off` turns it off, `/felog blink on` back on. `/felog minimap` hides or shows the button itself.

### I want to change the language

Click **Language** at the bottom of the window or type `/felog lang auto`, `/felog lang en` or `/felog lang cs`. Auto uses Czech with a Czech client or when the CzechForever addon is loaded. Error messages, stacks and the report header always stay English.

### I want to know whether an error belongs to a Forever addon, and report it

1. Look at the addon name in square brackets: `ForeverErrorLog`, `BetterBackpack`, `Plateband`, `Wayfarer`, `Seekwell`, `Seekwell_Locations` are the monorepo addons.
2. Use **Copy for GitHub issue** and paste into a new issue at https://github.com/sirTurbisCZ/wow-forever-addons/issues.
3. Errors from other addons: report them to that addon's author, with the copied report.

If it does not work: make sure the error really happened after login (the list resets on each load), and that capture is on.

## Settings explained

There is no settings window. Everything is a command and is saved and applies immediately, no `/reload` needed.

| Setting | Default | What it changes |
|---|---|---|
| Capture (`/felog on` / `off`) | on | Records errors. Off hands them to the normal handler. |
| Blizzard popup (`/felog ui on` / `off`) | off | Shows the default error popup. |
| Taint capture (`/felog taint on` / `off`) | on | Records blocked/forbidden addon actions. |
| Minimap blink (`/felog blink on` / `off`) | on | Button glows on a new error. |
| Minimap button (`/felog minimap`) | shown | Hides or shows the button. |
| Language (`/felog lang auto` / `en` / `cs`) | auto | Window, tooltip and chat language. |

## Commands

| Command | What it does |
|---|---|
| `/felog` | Open or close the error window |
| `/felog help` | Help and status |
| `/felog list` | Last 15 errors of this session (chat) |
| `/felog clear` | Clear the error list (archived first) |
| `/felog on` / `off` | Capture on or off |
| `/felog ui on` / `off` | Blizzard popup |
| `/felog taint on` / `off` | Taint capture |
| `/felog blink on` / `off` | Minimap blink |
| `/felog minimap` | Show or hide the minimap button |
| `/felog lang auto` / `en` / `cs` | Language |
| `/felog reset` | Reset settings to defaults and clear the log |

Diagnostics (mostly for authors): `/felog dump`, `/felog session`, `/felog archive [dump]`, `/felog dev on` / `off` (developer telemetry, off by default), `/felog selftest` (checks the pieces in the running game and prints one PASS / FAIL / SKIP line each; the stored list is left as it was).

## When something does not work

- Is **ForeverErrorLog** enabled at character select? After a new install restart the game fully; after an update `/reload`.
- The folder must be named exactly `ForeverErrorLog` with the `.toc` inside.
- No errors shown: check the login line for `capture OFF`, run `/felog on`, and check you are on **This session**, not **Previous**, and the filter is "All addons".
- Another error-handling addon: if **BugGrabber** is installed, FElog listens to it instead of replacing the error handler.
- Version: shown in the login line and in the window footer.
- To report a problem: the window footer shows the issues link; use **Copy for GitHub issue** (or copy the whole report) and paste it at https://github.com/sirTurbisCZ/wow-forever-addons/issues. The addon has no "Report a problem" button.
- If the list has not saved to disk, `/reload` or log out once; the file is `WTF/Account/<Account>/SavedVariables/ForeverErrorLog.lua`.

## Limits and good to know

- It only sees errors that reach the Lua error handler; it cannot see crashes or errors that happen before it loads.
- Messages and stacks are capped at 1500 characters; a very long page is cut with `... (page truncated, use Next)`. Only the last 8 earlier lists are kept.
- Not verified in the game for this guide: the exact look of the window and the minimap glow; the text was checked against the code.
- It does not send data anywhere.
- Taint and "combat restriction" lines come from the game's own events; what they mean for a particular addon is for its author to judge.
- Not verified in the game for this guide: that every kind of error reaches the list (for example errors that happen before FElog loads do not).

## Troubleshooting

- **The list is empty:** the login line must not say `capture OFF`; `/felog on`. Are you on **This session**, with the filter on "All addons"? The list restarts at every login and `/reload`.
- **No minimap button:** `/felog minimap`, or use the addon list of the minimap's addon button, or Options > AddOns > Forever Error Log > **Open settings**.
- **Blizzard's popup is back or missing:** `/felog ui on` / `off`.
- **An error mentions a Blizzard combat restriction:** report it to the author of the addon named in the line.
- **Not sure it works:** `/felog selftest`.
- **Posting an error publicly:** use **Copy for GitHub issue** and check the text for character, guild and realm names first.

<!-- screenshot: the error window with one error, Filter and Copy for GitHub issue visible -->
