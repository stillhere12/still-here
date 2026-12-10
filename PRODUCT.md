# Product

<!-- impeccable:product-schema 1 -->

## Platform

macos

Native macOS menu bar app in SwiftUI and AppKit, macOS 13 or later, Liquid Glass on macOS 26 and later. No iOS, iPadOS or web client. The design work for it is drawn as HTML mockups first and then rebuilt in SwiftUI.

## Users

People who work on a Mac in a remote or hybrid job, where a chat client (Microsoft Teams) turns their status from green to away when the Mac sits idle. During work hours they step away from the desk (coffee, lunch, a child, a delivery) and want the status to stay green without thinking about it. They glance at the menu bar panel a few times a day and open Settings rarely: once to set up, then to change the schedule or pick a companion. (Inferred from the README and the app's copy; not confirmed in an interview.)

## Product Purpose

Still Here keeps the Mac awake during the user's work hours, so their status stays green while they are away. It starts and stops on its own schedule, acts only while the user is away from the keyboard and mouse, and never clicks or types: the pointer traces a small shape and returns to the same pixel. Success means the user forgets it is running and trusts it when they look.

## Positioning

The mechanism is presence on a schedule: it works only inside the user's work hours and only while they are away, and it pauses by itself until the next workday. A pixel companion in the menu bar shows that state at a glance (busy while it works, napping the rest of the time), and a dry one-line aside under the status gives it a voice.

## Operating Context

- The menu bar panel opens under the status item, 300 pt wide, like the system's Wi-Fi menu: the switch, the state, today's work hours, "Stop after" timers, Settings and Quit.
- The Settings window has a sidebar with Overview, Schedule and Appearance. A fourth section, Messages, is hidden while the messaging feature is switched off.
- On first launch the app needs Accessibility access to move the pointer; until it is granted, the panel and Overview show a request.
- It runs at a work desk, often next to colleagues, video calls and screen sharing. (Inferred.)

## Capabilities and Constraints

- Keep awake now / stop now (⌘J), from the panel switch or the Overview button.
- Work hours: on or off; days Monday to Sunday; the same hours every day or different hours per day; start and end times; a day whose end is before its start never runs.
- Nudge interval: 30 s, 1 min, 2 min, 5 min, or a typed value such as 90s or 3m. Only while the user is away from the keyboard and mouse.
- "Stop after": 30 min, 1 h, 2 h, 4 h, or a typed time such as 45m or 1h30m; cancel the timer; afterwards it pauses until the next workday (or turns off when work hours are off).
- Right now: whether the user is at the desk or away and for how long, the last nudge, the interval.
- Companion: eleven pixel mascots (cat, ghost, frog, bunny, owl, duck, hamster, sprout, palm, mug, dot), each 16×16 palette art with a busy loop and a rest loop, blinking now and then.
- Accent color: blue, lilac, sage, peach, graphite.
- A small scene in Settings: the sky follows the workday, a sun crosses it, at night a moon and twinkling stars; palm and duck stand by the sea.
- Open at login.
- States: starting, keeping awake (at the desk / away / timer running / last 30 minutes), paused until the next workday, turned off, Accessibility access needed, access just granted.
- Messages (forwarding Microsoft Teams messages to a Telegram bot) is switched off since 0.4.0; its code stays behind a feature flag.
- The interface is in English.

## Brand Commitments

- The name is Still Here.
- The pixel companions stay as they are: their 16×16 art, palettes and animations. (Confirmed by the user, 2026-12-09.)
- The dry humor of the asides stays: original lines, never mean, safe for a colleague to read over the user's shoulder, sentence case, 2 to 5 words, at most 30 characters; gerund phrases ending in "…" while it works, short statements ending in "." while it rests. (Confirmed by the user, 2026-12-09; rules from `Sources/StillHere/Quips.swift`.)
- The current app icon (a pixel ghost with a crescent moon) is not a commitment and may change.

## Evidence on Hand

- Current screenshots: `docs/assets/menu-panel.png`, `docs/assets/settings-overview.png`; older pixel-style screenshots: `docs/assets/settings-look.png`, `docs/assets/settings-jiggle.png`.
- The companions' art and palettes: `Sources/StillHereCore/PixelArt.swift`. The asides: `Sources/StillHere/Quips.swift`.
- No testimonials, user counts, reviews or press. None may be invented.

## Product Principles

1. The state and the main switch come first; everything else is one level down.
2. It says plainly what it does: it keeps the Mac awake, never clicks or types, and only acts while the user is away.
3. Character lives in the companion and the asides, never at the cost of clarity or speed.
4. It is safe to have on screen at work.

## Accessibility & Inclusion

The current app keeps WCAG AA contrast (4.5:1) for text in light and dark mode, stronger lines with Increase Contrast, a still interface with Reduce Motion, VoiceOver labels and announcements, keyboard shortcuts (⌘J, ⌘,, ⌘Q) and focus rings. A redesign keeps that floor.
