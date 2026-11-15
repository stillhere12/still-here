# still here

![still here icon](docs/assets/app-icon.png)

A calm macOS menu-bar app. It keeps your Mac awake during your work hours without ever clicking, notices when you've really stepped away, and sends new Microsoft Teams messages to your own Telegram bot.

- **Work hours.** Pick your days and hours. Jiggling starts and stops by itself; the menu shows how long until the day ends.
- **Gentle jiggle.** An invisible mouse event every interval (presets or your own value: `45s`, `2m`, `1h30m`), only while you're not using the Mac. Optionally the pointer slowly draws a 1 px nudge, a circle or a star and returns exactly where it was. "Stop early" holds jiggling until the next workday.
- **Knows when you're away.** Only your real keyboard, clicks, scrolling and pointer movement count, never its own events.
- **Teams → Telegram.** New messages from the Teams chat list go to your bot, all lowercase with tiny pixel glyphs (`▚ anna: hi`). Choose when: *i'm away*, *not in teams* or *always*; evenings and weekends stay quiet if you like. Own messages, muted chats and system events are skipped.
- **Pixel friends in the menu bar.** Pick a mascot: cat, ghost, frog, bunny, owl, sprout or a breathing dot. They move slowly while jiggling, rest after work, and stay still under Reduce Motion.
- **A small menu, a small settings window.** The menu shows your status, time left, recent messages and a start/stop jiggle switch. Settings has four places: *today*, *jiggle*, *messages*, *look*.
- **Bot commands:** `/status`, `/pause`, `/resume`, `/jiggle_on`, `/jiggle_off`, `/interval 90s`, `/stop_in 1h30m` (`/stop_in 0` cancels).

## How it reads Teams

Nothing talks to Microsoft or your company. still here reads the Teams window through the macOS Accessibility API, like a screen reader. New Teams only exposes its window when started with

```
WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility
```

still here starts Teams this way if it isn't running, and offers **restart teams with access** when Teams was opened the usual way.

## Install

Needs macOS 13+ and Swift 6 (Xcode or just the Command Line Tools).

```bash
./scripts/bundle.sh --install
```

This builds `still here.app`, signs it ad hoc, copies it to `~/Applications` and opens it. Then allow it in **System Settings → Privacy & Security → Accessibility**. With ad-hoc signing, macOS ties that permission to the exact build, so after rebuilding switch it off and on again.

## Connect your Telegram bot

Open **settings… → messages**:

1. In Telegram, create a bot with @BotFather (`/newbot`) and paste its token.
2. Send any message to your bot and press **i sent it, find my chat**.
3. Press **save and say hi**.

The token and chat id live in `~/Library/Application Support/Still Here/.env`, readable only by your user; settings sit next to it in `settings.json`. Message text is never written to disk.

## Before you use it at work

Forwarding work messages to a personal messenger and keeping your status "Available" while away may be against your employer's policies. Check first. **include message text** can be turned off so only the sender and chat are sent.

## Development

```bash
./scripts/test.sh                        # swift test (137 tests, fixture-based, no Teams needed)
SWIFT_CMD=build ./scripts/test.sh        # build
stillhere-check scan                     # live: Teams scan state and row counts, never text
stillhere-check jiggle --pattern circle  # live: one jiggle resets idle, pointer comes back
stillhere-check preview <dir>            # sprite sheets and the app icon as PNG
```

`scripts/test.sh` mirrors the sources into `~/.cache` before building, because this project's folder name contains a space, and passes the Swift Testing macro plugin path explicitly.
