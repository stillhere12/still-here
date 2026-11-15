# still here

<img src="docs/assets/app-icon.png" width="120" alt="still here icon">

A macOS menu bar app that keeps your Mac awake during work hours and sends new Microsoft Teams messages to your Telegram bot.

![jiggle settings](docs/assets/settings-jiggle.png)

## What it does

- Jiggles on a schedule. You set work days and hours; it starts and stops by itself. It only acts while you are not using the Mac, and it never clicks or types.
- Forwards Teams messages to Telegram. You choose when: only while you are away, whenever Teams is not the app in front, or always.
- Shows a pixel mascot in the menu bar. The menu has your status, the time left in the work day, recent messages and a start/stop switch.
- Takes bot commands: `/status`, `/pause`, `/resume`, `/jiggle_on`, `/jiggle_off`, `/interval 90s`, `/stop_in 1h30m`.

![messages settings](docs/assets/settings-messages.png)

![look settings](docs/assets/settings-look.png)

## Install

You need macOS 13 or later and Swift 6.

```bash
./scripts/bundle.sh --install
```

The script builds the app, puts it in `~/Applications` and opens it. Allow it in System Settings → Privacy & Security → Accessibility. The app is signed ad hoc, so macOS asks for that permission again after every rebuild.

## Connect Telegram

Open settings → messages.

1. Create a bot with @BotFather and paste its token.
2. Send your bot any message, then press "i sent it, find my chat".
3. Press "save and say hi".

The token is stored in `~/Library/Application Support/Still Here/.env`, readable only by your user. Message text is not written to disk.

## How it reads Teams

The app reads the Teams window through the macOS Accessibility API and does not call any Microsoft service. Teams exposes its window only when started with this variable, so the app launches Teams that way:

```
WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility
```

## A note for work use

Forwarding work messages to a personal messenger, or keeping your status active while you are away, may break your employer's rules. You can turn off "include message text" to send only the sender and chat name.

## Development

```bash
./scripts/test.sh                   # run the tests
SWIFT_CMD=build ./scripts/test.sh   # build only
```
