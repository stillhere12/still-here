# still here

<img src="docs/assets/app-icon.png" width="120" alt="still here icon">

A macOS menu bar app that keeps your Mac awake during work hours, so your status stays green while you step away.

<img src="docs/assets/menu-panel.png" width="300" alt="menu bar panel">

## What it does

- Keeps your Mac awake on a schedule. You set work days and hours; it starts and stops by itself.
- Acts only while you are away from the keyboard and mouse, and never clicks or types. The pointer traces a small shape and returns to the same pixel.
- "Stop after" pauses it after 30 minutes to 4 hours, or any time you type, until your next workday.
- A pixel companion sits in the menu bar. It looks busy while the app works and naps the rest of the time. There are eleven to choose from (cat, ghost, frog, bunny, owl, duck, hamster, sprout, palm, mug and dot). In Settings they stand in a little two-colour scene whose sky follows your workday.
- The interior is printed like office paper: pink, white and canary sheets, and one ink you pick (red, blue, violet, green or black) for every label, rule and switch. Typed values are set in Courier Prime and printed labels in Archivo, both bundled under the SIL Open Font License.
- Your companion says a one-line aside in a speech bubble, in the spirit of old game loading screens: "Looking busy on your behalf…", "Synergy postponed."

<img src="docs/assets/settings-overview.png" width="800" alt="settings, overview page">

## Install

You need macOS 13 or later and Swift 6. The Command Line Tools are enough; Xcode is not needed.

```bash
./scripts/bundle.sh --install
```

The script builds the app, puts it in `/Applications` and opens it. Allow it in System Settings → Privacy & Security → Accessibility.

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
