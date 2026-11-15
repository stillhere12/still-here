# Teams → Telegram notifier (design, short)

Date: 2026-11-15. Status: approved (base design + addenda A and B, with the user's changes: stop timer kept, cursor movement as an option).

## Intent and why
The user's work laptop keeps Microsoft Teams (desktop app, corporate account)
open and "active" all day (an auto-clicker simulates activity). Because Teams
thinks the user is at the computer, it never sends push notifications to the
phone, and no desktop banner appears while its window is focused. The user
misses messages when away from the laptop. They want a ping in Telegram
when someone writes to them.

## Goals
- Detect new incoming Teams messages by reading the Teams window on the
  laptop itself (macOS Accessibility API), including messages that arrive in
  the chat that is currently open on screen.
- Send a Telegram message: chat/sender + message text.
- `/pause` and `/resume` commands in the Telegram bot (the auto-clicker makes
  idle-time detection of "user is away" impossible, so presence is manual).
- Runs in the background on the laptop, starts at login (LaunchAgent).

## Non-goals
- Replying from Telegram, message history, search, other messengers,
  several Teams accounts, automatic "am I away" detection.

## Anti-goals (a failure even if it technically works)
- Any call to Microsoft Graph or other company APIs, any Azure app
  registration, admin request, mailbox rule, or change to Teams settings.
  Only the Teams app itself talks to Microsoft servers.
- Duplicate or spammy pings (re-renders of the same message, own messages,
  a flood of old messages on startup).
- Message text stored on disk, or sent anywhere except the user's own bot chat.

## Constraints
- macOS 27, Microsoft Teams.app, Accessibility permission granted once to
  the host process. Teams must be running with its window available
  (screen not locked / lid open) for the UI tree to be readable.
- Telegram Bot API over HTTPS. Bot created by the user in @BotFather; token
  and chat id live in a local `.env` (chmod 600). The bot ignores any other
  chat id.
- Note for the user: message text leaves the corporate environment through
  Telegram. A `SHOW_TEXT` flag lets it send only "who wrote" if that matters
  for company policy.

## Approaches considered
- A. Read the Dock badge count: simple, but no sender/text, and misses a
  message arriving in the chat that is open (Teams marks it read at once).
- **B. Read the Teams window via Accessibility API (chosen).** Gives sender
  and text, catches the open chat. Cost: one-time permission, somewhat
  fragile across Teams updates.
- C. Screenshots + on-device OCR: works whatever the UI looks like, but
  heavier and cruder. Fallback if B cannot read the text.

## Design (my calls, builder can adjust)
1. **Feasibility probe first.** With Teams running, dump the Accessibility
   tree and confirm that chat list items, unread markers and message text
   are exposed. Chromium/WebView-based apps often need
   `AXManualAccessibility` set on the app to expose the tree. If text is not
   exposed, stop and come back to the user with option C.
2. Poll about every 2 s. Per chat, remember the tail of the last seen
   messages (in memory only) and treat only messages appended after that
   tail as new. This way scrolling up (older history appearing) or
   switching chats never produces pings, and identical repeated messages
   ("ок", "ок") still do. The first scan after start is the baseline and
   sends nothing.
3. Skip messages whose sender is the user.
4. Send new messages to Telegram via `sendMessage`; a background thread
   long-polls `getUpdates` for `/pause` and `/resume`.
5. **Rust (the user's choice).** `accessibility-sys` + `core-foundation` for
   the Accessibility tree, `ureq` for the Telegram Bot API, LaunchAgent
   plist for autostart.

## Left to the builder
Exact AX roles/identifiers, polling interval, de-dup details, how to detect
"own message", message formatting, error handling when Teams is closed
(retry quietly, send one "Teams not running" notice).

---

## Addendum A (2026-11-15): what the probe showed

- Teams (WebView2) exposes **nothing** through Accessibility unless it is
  launched with `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility`
  (`open --env ... -a "Microsoft Teams"`). With it: full tree (~1000 nodes).
- The chat list is `AXOutline` (description `Chats`) with one `AXRow` per chat.
  Row title: `<Chat|Group chat|Meeting chat> <name> [status] [Muted] Last message <preview> <time>`.
  Row static texts in order: name, time, preview (preview missing on some rows).
  Own message preview starts with `You: `; group preview is `Sender: text`;
  1:1 preview has no prefix (sender = chat name). Muted chats carry `Muted`.
- **Detection changes:** a new message = the (preview, time) of a chat row
  changed since the last scan. This covers every visible chat, including the
  open one, and is immune to scrolling inside a chat. Own (`You:`), muted,
  and system previews (group/meeting preview without `Sender:`) are skipped.
  Known gap: the same text from the same sender in the same minute is not
  seen as new (preview and time unchanged).

## Addendum B (2026-11-15): one menu-bar app with a built-in jiggler

### Why
The user keeps Teams "Available" with a third-party auto-clicker and wants
our own replacement (modelled on Auto Mouse Jiggler Mover, analysed from its
bundle metadata and imported APIs) with the Teams→Telegram notifier built in,
in Rust. Clicking auto-clickers are risky (they click whatever is under the
cursor when windows change); ours never clicks.

### What the reference app does (and what we keep)
| Reference feature | Ours |
|---|---|
| Synthetic mouse-moved event at the current cursor position (`CGEventCreateMouseEvent` + `CGEventPost`), no visible movement | **Keep** (default interval 60 s) |
| Prevent system/display idle sleep (`IOPMAssertionCreateWithName`) | **Keep** while jiggling is on |
| Interval 1 s – 7 days | Menu presets: 30 s, 1 min, 2 min, 5 min |
| "Let go when I move the mouse" | Jiggle only when real input has been idle ≥ interval |
| Pause on screen lock | **Keep** (locked → stop jiggling; notifications continue) |
| Launch at login | **Keep** (LaunchAgent) |
| Stop timer | **Keep**: menu "Остановить через ▸ 30 мин / 1 ч / 2 ч / 4 ч / 8 ч / Отменить таймер", Telegram `/stop_in <минуты>`. At expiry jiggling turns off (the app and the notifier keep running) and a Telegram note is sent |
| Optional real cursor movement | **Keep as an option** (menu "Двигать курсор", off by default): move the cursor 1 px and straight back; the away detector ignores cursor changes within 1 s of our own move |
| Purchases, rating prompt, log window | Drop (non-goals) |

### New: knowing when the user is really away
Our jiggler never clicks or types, and moves the cursor only in the optional
mode (1 px and straight back, ignored for 1 s by the detector). So **real**
activity = the cursor position changed, or a key/click/scroll happened
(`CGEventSourceSecondsSinceLastEventType` for keyDown, mouse-down and
scroll types, which our mouse-moved events do not touch). No event tap, so
no Input Monitoring permission.
- Present → away after `AWAY_MINUTES` (default 3) without real input, or
  immediately when the screen is locked.
- Telegram pings are sent **only while away** (default; menu toggle
  "Только когда отошёл" can turn this off). `/pause` still overrides.
  Messages that arrive while present are recorded, not sent later.

### Teams launching
- Menu item "Перезапустить Teams с доступом": quit Teams, relaunch with the flag.
- At app start: if Teams is not running, start it with the flag.
- If Teams runs but its tree has no `Chats` outline for 30 s: menu status
  "Teams без доступа" and one Telegram notice. No automatic restart
  (restarting drops presence for ~30 s; the user decides).

### Form
- macOS menu-bar app `Teamsie.app` (`LSUIElement`), Rust: `tray-icon` +
  `muda` menus on a `tao` event loop; workers on background threads.
- Menu: status line ("На месте" / "Отошёл N мин"; Teams: "читается" /
  "без доступа" / "не запущен"; stop-timer time left); ✓ Шевеление мышью;
  Интервал ▸; ✓ Двигать курсор; Остановить через ▸; ✓ Уведомления в Telegram;
  ✓ Только когда отошёл; Перезапустить Teams с доступом; ✓ Запускать при
  входе; Выйти. Two template icons (active / idle).
- Telegram commands: `/pause`, `/resume`, `/status`, `/jiggle_on`, `/jiggle_off`,
  `/stop_in <минуты>`.
- Settings (toggles, interval) in `~/Library/Application Support/Teamsie/settings.json`;
  secrets stay in `~/Library/Application Support/Teamsie/.env` (chmod 600).
- Signing: ad-hoc by default. Note: with ad-hoc signing macOS ties the
  Accessibility grant to the exact build, so it must be re-granted after each
  rebuild. A local self-signed certificate keeps the grant across rebuilds;
  it is created only if the user agrees.

### Non-goals (addendum)
Windows/Linux, a settings window, purchases, auto-restarting Teams without
the user.

### Verification the builder must do live
- A synthetic mouse-moved event resets the system idle time
  (`ioreg -c IOHIDSystem | grep HIDIdleTime` drops) and Teams stays Available.
- The cursor does not move; the away detector does not count our own events.

## Addendum C (2026-11-15): visual design

The user wants the app to look like the hermes-agent.nousresearch.com/desktop
**website** (not the Hermes app). Observed there: flat electric blue
background `#0000F2`, off-white text `#F2F2F2`, deep blue `#000091` for
secondary surfaces, very condensed light-weight display type (Rules Gothic
Condensed, weight 200, tight tracking), small uppercase labels in a
mono-flavoured face (Aeonik Fono), off-white buttons with blue uppercase text
and ~2 px corners, grainy halftone/etched textures.

A native NSMenu cannot be styled, so the UI becomes a **popover panel**:
left click on the menu-bar icon opens a borderless panel (~360×540) under the
icon rendered by a `wry` WebView from bundled HTML/CSS; it closes when it
loses focus. Right click shows a minimal native menu (open panel, quit). The
menu-bar icon itself stays a monochrome template image (macOS rule).
Fonts: free look-alikes bundled offline (condensed display + mono), since the
site's fonts are commercial. The panel holds the same controls and status as
the menu in Addendum B. A static mockup is shown to the user before Task 10.

## Addendum D (2026-11-15): user requests during the build

- **English UI and messages** (panel, Telegram notices, replies, status).
- **Connect your own bot from the app** (for other people too): paste the
  @BotFather token → app checks it (`getMe`, shows @username) → user writes
  any message to the bot → app finds the private chat (`getUpdates`) →
  test message → saved to `app_dir()/.env` (0600). "Disconnect" removes it.
- **Cursor patterns** for "Move cursor": 1 px nudge, small circle, small
  five-pointed star (~20 px); every path returns to the start point.
- **Custom values**: interval and stop timer accept free input (`45s`, `5m`,
  `1h30m`, `2d`; bare number = seconds for interval, minutes for timer);
  interval 1 s … 7 days. Telegram: `/interval <value>`, `/stop_in <value>`.
- **Notify when** setting replaces "only when away": Away / Not in Teams
  (away, or another app is in front; default) / Always.
- **Two windows**: a status popover under the menu-bar icon (status, recent
  pings, quick toggles, stop timer, pause, restart Teams, "Settings…") and a
  separate Settings window (interval, cursor pattern, notify-when, show text,
  Telegram bot, launch at login, away threshold). Same visual language
  (Addendum C).

## Addendum E (2026-11-15): Swift rewrite, calm design, native menu

Supersedes the popover/WebView UI of Addenda B–D. Behaviour (Teams reading,
detection, presence, jiggle, Telegram, bot setup, custom values,
notify-when) stays; how it is built and shown changes.

### Decisions by the user
- **Rewrite in Swift** (Swift 6 package, AppKit + SwiftUI, no Xcode needed;
  tests with Swift Testing). The Rust version stays in git history
  (tag `rust-v0.1`) and is removed from `main` once the Swift app works.
- **Calm look like the Stoic app, with a soft blue accent**: follows system
  light/dark, warm off-white / soft charcoal backgrounds, muted soft-blue
  accent, rounded type (SF Pro Rounded) for headings, generous spacing,
  rounded cards, gentle fades; short, kind copy. No grain, no electric blue.
- **Work hours by weekday**: start and end per weekday (default Mon–Fri
  09:00–18:00, "same hours every weekday" on). Jiggling switches on by
  itself at the start and off at the end; the menu shows "work ends in
  2 h 15 min" (or when work starts next). The one-off stop timer stays.
- **Menu-bar icon styles** (Settings → Appearance), all small (≈16 pt tall
  template images): pixel cat (dances slowly while jiggling, sleeps when
  not), breathing dot (slow pulse), pixel ghost (bobs gently), small
  cursor (static). Animations are slow (≈3–4 fps; dot ≈4 s per breath) and
  stop under Reduce Motion.
- **Clicking the icon opens a standard macOS menu** (NSMenu, drawn by the
  system in the current macOS design) with only: status ("at your desk" /
  "away 12 min"), time left (work end or stop timer, whichever is sooner),
  the last few messages, and "Settings…" / "Quit". A problem line appears
  only when something needs action (e.g. "Teams needs a restart" → click
  restarts it with access).
- **Everything else lives in the Settings window**, with progressive
  disclosure: the bot setup steps show only when no bot is connected or
  after "Use another bot…"; notification options are disabled with a
  "Connect Telegram first" hint when no bot; the cursor pattern shows only
  when "Move the cursor" is on; "Away after" shows only when the chosen
  "Send when" uses it; per-day hours show only when "same hours" is off.
- **Slower cursor patterns**: circle/star take ≈1.5 s (≈45 ms per step).
- **Telegram copy is all lowercase**, with small pixel-style glyphs
  (e.g. `▚ anna:`), my call: the sender's own message text is kept as
  written (lowercasing someone's words changes them). A small animated
  pixel cat (GIF made by the app, same art as the icon) goes with
  "connected", `/status` and end-of-day messages only — never with each
  notification, so pings stay quick and quiet.

### Settings window sections (my proposal)
Today (status, jiggle on/off, stop early…) · Work hours · Jiggle (interval
presets + custom, move cursor, pattern) · Notifications (send to Telegram,
send when, away after, include text, only during work hours: on by
default) · Telegram (connected card or setup steps) · Appearance (icon
style) · General (open at login, Teams access).
- **Name: "still here"** (user's choice, written in lowercase everywhere:
  app name `still here.app`, menu, Settings title, bot copy). Module names
  `StillHere*`, bundle id `local.stillhere`, data folder
  `~/Library/Application Support/Still Here/` (the old `Teamsie` folder is
  migrated on first start). Plus an app icon (pixel cat, soft blue).
