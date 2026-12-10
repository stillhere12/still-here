# still here

<img src="docs/assets/app-icon.png" width="120" alt="still here icon">

A macOS menu bar app that keeps your Mac awake during work hours, so your status stays green while you step away.

<img src="docs/assets/menu-panel.png" width="300" alt="menu bar panel">

## What it does

- Keeps your Mac awake on a schedule. You set work days and hours; it starts and stops by itself.
- Acts only while you are away from the keyboard and mouse, and never clicks or types. The pointer traces a small shape and returns to the same pixel.
- "Stop after" pauses it after 30 minutes to 4 hours, or any time you type, until your next workday.
- Coffee breaks. Set up to three times a day and a length (10 to 30 minutes) in Schedule: at each one a notification sends you off and Still Here pauses for the break, so the pointer stays put, then picks up again on its own. While it runs you can also take one from the menu bar with ⌘B.
- A pixel companion sits in the menu bar. It looks busy while the app works and naps the rest of the time. There are eleven to choose from (cat, ghost, snail, bunny, penguin, duck, hamster, sprout, palm, mug and robot). In Appearance they stand in a little two-colour scene whose sky follows your workday.
- The interior is printed like office paper: pink, white and canary sheets, and one ink you pick (red, blue, violet, green or black) for every label, rule and switch. Typed values are set in Courier Prime and printed labels in Archivo, both bundled under the SIL Open Font License.
- Your companion says a one-line aside in a speech bubble, in the spirit of old game loading screens: "Looking busy on your behalf…", "Synergy postponed."
- Overview draws your day as a comic strip: clocking in, then each time you stepped away, with your companion keeping a tally of the nudges on the wall. Earlier strokes fade, the paper warms from morning to afternoon, and the frames dress for the season: snow, blossom, butterflies or falling leaves. Today's log stays on your Mac (`day.json` in Application Support) and starts afresh each day.

<img src="docs/assets/settings-overview.png" width="800" alt="settings, overview page">

## Install

You need macOS 13 or later and Swift 6. The Command Line Tools are enough; Xcode is not needed.

```bash
./scripts/bundle.sh --install
```

The script builds the app, puts it in `/Applications` and opens it. On the first launch a short welcome walks you through Accessibility access, your work hours, coffee breaks and a companion, then folds itself into the menu bar. To see it again, click Welcome in Settings → Appearance, or launch with `open -a "still here" --args --welcome`.

<img src="docs/assets/welcome.png" width="800" alt="first-launch welcome">

The app is signed with a local certificate, "Still Here Local Signing", that the script makes once in its own keychain (`~/Library/Keychains/stillhere-signing.keychain-db`). Its signature stays the same from one build to the next, so the permission survives rebuilds. When the signature does change (the first install with it, or a new certificate), the script clears the old, stale entry and macOS asks once more. If no certificate can be made, the app is signed ad hoc and asks after every rebuild.

## Teams and Telegram (switched off)

Earlier versions read new Microsoft Teams messages through the Accessibility API and forwarded them to a Telegram bot. That part is switched off since 0.4.0, and its code is still in place. To bring it back, set `messaging` to `true` in `Sources/StillHereCore/Features.swift` and rebuild. The setup steps are in this README's git history.

## A note for work use

Keeping your status active while you are away may break your employer's rules.

## Development

```bash
./scripts/test.sh                   # run the tests
SWIFT_CMD=build ./scripts/test.sh   # build only
./scripts/dev-watch.sh              # rebuild on request; see the comments in the script
```
