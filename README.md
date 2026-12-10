# Still Here

<img src="docs/assets/app-icon.png" width="96" alt="Still Here app icon">

**Stay green in Teams, Slack and Zoom while you step away.**

Still Here is a mouse jiggler for the Mac that knows when to work. It sits in the menu bar, waits until you leave the keyboard during your work hours, then nudges the pointer a pixel and back, so your Mac stays awake and your status stays active. It never clicks or types.

<img src="docs/assets/menu-panel.png" width="300" alt="Still Here menu bar panel">

## Why Still Here

- **Works with any app that marks you away.** Microsoft Teams, Slack, Zoom, Discord: they all go by how long the Mac has been idle, and Still Here keeps that short. Caffeine and Amphetamine only stop the Mac from sleeping; your status still turns yellow.
- **Only when you're away.** While you use the Mac it does nothing at all.
- **On your schedule.** Set work days and hours and it starts and stops by itself. Pause it from the menu bar, or have it stop in 30 minutes to 4 hours.
- **Coffee breaks.** Up to three a day on a schedule, or one right now. The pointer stays put until the break is over.
- **Your day as a comic strip.** Each time you stepped away, and how many nudges covered for you, kept as a tally on the wall by a pixel cat.
- **Eleven companions, five inks.** Choose who lives in your menu bar and the colour everything is printed in.

<img src="docs/assets/settings-overview.png" width="800" alt="Still Here settings: the day as a comic strip">

## Install

You need macOS 13 or later and Swift 6; the Command Line Tools are enough.

```bash
git clone https://github.com/stillhere12/still-here.git
cd still-here
./scripts/bundle.sh --install
```

The app opens with a short welcome that sets up Accessibility access, your hours, breaks and a companion. The script signs it with a local certificate it creates once, so macOS remembers the permission between builds.

<img src="docs/assets/welcome.png" width="800" alt="Still Here first-launch welcome">

## Privacy

Everything stays on your Mac. Still Here only checks how long you have been idle. It doesn't look at your screen, your apps or your messages, and it makes no network requests.

## Fair warning

Keeping your status active while you're away may be against your employer's rules. Use it with judgment.

## Development

```bash
./scripts/test.sh                   # tests
SWIFT_CMD=build ./scripts/test.sh   # build only
./scripts/dev-watch.sh              # rebuild on request
```
