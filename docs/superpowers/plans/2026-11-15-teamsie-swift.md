# Teamsie in Swift — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rewrite Teamsie as a native Swift menu-bar app with a calm Stoic-like Settings window, a standard macOS menu, animated pixel icons, work hours by weekday and lowercase pixel-flavoured Telegram messages, keeping all behaviour of the Rust version.

**Architecture:** One Swift package. `TeamsieCore` holds pure, unit-tested logic (ported from Rust) plus thin macOS adapters (Accessibility, CGEvent input, IOKit power, Teams control, login item, pixel art/GIF). `Engine` combines them in one `tick` that tests drive with fakes. The `Teamsie` executable is the AppKit/SwiftUI shell (status item, native `NSMenu`, Settings window); `teamsie-check` is a small CLI for live checks.

**Tech Stack:** Swift 6.4 (tools 6.0), macOS 13+, AppKit, SwiftUI, ApplicationServices (AX, CGEvent), IOKit, ImageIO, ServiceManagement, URLSession; Swift Testing (`swift test`, no Xcode).

**Spec:** `docs/superpowers/specs/2026-11-15-teams-telegram-notifier-design.md` — base design and Addenda A–E (E is authoritative where they differ).

## Global Constraints

- Same behaviour as Rust v0.1 unless Addendum E says otherwise: Teams read via Accessibility only, Teams launched with `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility`; detection by chat-row (preview, time) change; own/muted/system/empty skipped; silent baseline on start and after Teams recovers; text never on disk; Telegram plain text to the saved chat only.
- Never clicks or types. Cursor patterns: nudge 1 px, circle, star (radius 10 pt), **45 ms per step**, always back to start.
- Paths/formats unchanged: `~/Library/Application Support/Teamsie/.env` (0600; `TELEGRAM_TOKEN`, `TELEGRAM_CHAT_ID`, optional `ME_NAME`) and `settings.json` (unknown/missing keys → defaults). Bundle id `local.teamsie`.
- Defaults: jiggle on, interval 60 s, move cursor off, pattern nudge, notify on, send when *not in Teams*, away after 3 min, include text on, notify only during work hours on, work hours on, same hours every weekday, Mon–Fri 09:00–18:00, icon pixel cat, open at login on.
- Telegram copy all lowercase with pixel glyphs; the sender's message text is kept verbatim. Animated pixel-cat GIF only with "connected", `/status` and end-of-day messages.
- Calm UI: system light/dark, warm off-white / soft charcoal, muted soft-blue accent, SF Pro Rounded headings, rounded cards, gentle fades; menu-bar icon template images ≈16 pt tall, animations 3–4 fps, static under Reduce Motion.
- No real names, tokens or employer names in the repo.

## Review Focus

1. Work-hour edges: a Monday 17:59 → 18:00 transition turns jiggling off once and sends one end-of-day message; Saturday never starts it; a Mac asleep over 18:00 still sends it once on wake. (Tasks 3, 9)
2. Teams without access or closed, screen locked, Mac asleep: one notice, no flood after recovery, jiggling stops while locked. (Tasks 6, 9)
3. Bot not connected: no request is sent, at most 50 messages wait in the outbox and go out in order once a bot is connected. (Tasks 6, 9)
4. The cursor pattern never counts as user activity and the cursor ends where it started. (Tasks 5, 7)
5. Long/odd message text (1000+ chars, emoji, newlines, `<_*`): truncated to 1000 + `…`, sent verbatim, header lowercase only. (Task 4)

---

### Task 1: Archive Rust, scaffold the Swift package, AX snapshot and chat-row extraction

**Files:** tag `rust-v0.1`; `git rm` Rust (`Cargo.*`, `src/`, `tests/*.rs`, `ui/common.css`, `ui/status.html`, `ui/settings.html`, `scripts/bundle.sh`); move `tests/fixtures/teams_tree.json` → `Tests/TeamsieCoreTests/Fixtures/teams_tree.json`. Create `Package.swift`, `Sources/TeamsieCore/AX.swift`, `Sources/TeamsieCore/Extract.swift`, `Sources/teamsie-check/main.swift`, `Tests/TeamsieCoreTests/ExtractTests.swift`.

**Interfaces — Produces:** `public struct AXNode: Codable, Equatable { role, title, value, description: String?, children: [AXNode] }` (`role` non-optional); `AX.isTrusted() -> Bool`, `AX.requestTrust() -> Bool`, `AX.pid(named:) -> pid_t?`, `AX.frontmostPID() -> pid_t?`, `AX.snapshot(pid:maxDepth:) throws -> AXNode` (sets `AXManualAccessibility`/`AXEnhancedUserInterface`, 20 000-node cap); `public enum ChatKind { direct, group, meeting }`; `public struct ChatRow: Equatable { chat, kind, sender: String?, text, time, own, muted }`; `public func extractChatRows(_ root: AXNode) -> [ChatRow]?`.

- [ ] Step 1: tag, remove Rust, scaffold package (targets `TeamsieCore`, `Teamsie`, `teamsie-check`, test target with fixture resource); `swift build` succeeds with stub files.
- [ ] Step 2: port the 9 extract tests (fixture names now `(Contoso)`): `extractsSixRowsInOrder`, `directRow`, `ownRow`, `groupRow`, `mutedMeetingRow`, `systemPreviewHasNoSender`, `rowWithoutPreviewHasEmptyText`, `sectionRowsSkipped`, `noChatsOutlineGivesNil`. `swift test` → FAIL.
- [ ] Step 3: implement `AXNode` decoding and `extractChatRows` (same rules as Rust `extract.rs`) → PASS; implement `AX` adapters.
- [ ] Step 4: `teamsie-check scan` prints only the scan state, row count and timing. Live: with Teams launched with access → `readable, rows: N>0`. Commit.

### Task 2: Settings, secrets, durations

**Files:** `Sources/TeamsieCore/Settings.swift`, `Secrets.swift`, `Durations.swift`; tests `SettingsTests.swift`, `DurationTests.swift`.

**Interfaces — Produces:** `public struct Settings: Codable, Equatable` with the Global defaults (`jiggle, intervalSecs, moveCursor, pattern: CursorPattern(nudge|circle|star), notify, notifyWhen: NotifyWhen(away|notInTeams|always), awayMinutes, showText, onlyDuringWork, workHours: WorkHours, icon: IconStyle(cat|dot|ghost|cursor), launchAtLogin`), JSON keys snake_case, decoding fills missing keys with defaults, `Settings.load(from:) -> Settings`, `save(to:) throws` (atomic); `public struct WorkHours: Codable, Equatable { enabled, sameEveryDay, days: [Weekday: DayHours] }` with `DayHours { on, start, end }` in minutes from midnight; `public struct Secrets { token, chatID: Int64, meName: String? }` with `parse(_:)`, `load(from:)`, `save(to:)` (0600); `parseDuration(_:bare: DurationUnit) -> TimeInterval?`, `clampInterval(_:)` (1 s … 7 d), `formatShort(_:)` ("1 h 30 min", "2 min 30 s"), `formatLeft(_:)` ("2 h 15 min", "12 min", "<1 min").

- [ ] Step 1: tests — `defaultsMatchSpec`, `partialJSONFillsDefaults`, `corruptJSONGivesDefaults`, `saveLoadRoundtrip`, `secretsParse…` (4 cases from Rust), `secretsSaveIs0600`, durations (`45s`, `5m`, `1h30m`, `2d`, `1h 15m`, `90 мин`, `2ч`, bare number per unit, garbage rejected, clamp). → FAIL. **Step 2:** implement → PASS. Commit.

### Task 3: Work hours

**Files:** `Sources/TeamsieCore/WorkHours.swift` (logic); test `WorkHoursTests.swift`.

**Interfaces — Produces:** `WorkHours.isWorking(at: Date, calendar: Calendar) -> Bool`; `WorkHours.endOfWork(after: Date, calendar:) -> Date?` (end of the current period, nil if not working); `WorkHours.nextStart(after: Date, calendar:) -> Date?` (within 7 days); `WorkHours.hours(for: Weekday) -> DayHours` (honours `sameEveryDay`, using Monday's hours).

- [ ] Step 1: tests (fixed calendar `Europe/Minsk`): `mondayInsideIsWorking`, `mondayBeforeStartAndAtEndNotWorking` (09:00 inclusive, 18:00 exclusive), `saturdayNotWorking`, `endOfWorkIsToday1800`, `nextStartFromFridayEveningIsMonday0900`, `sameEveryDayUsesMondayHours`, `perDayHoursWhenNotSame`, `disabledMeansAlwaysWorking`. → FAIL. **Step 2:** implement → PASS. Commit.

### Task 4: Telegram (copy, parsing, bot setup, client)

**Files:** `Sources/TeamsieCore/Telegram.swift`, `TelegramCopy.swift`, `BotSetup.swift`; tests `TelegramTests.swift`, `BotSetupTests.swift`.

**Interfaces — Produces:** `public enum Command: Equatable { pause, resume, status, jiggleOn, jiggleOff, stopIn(minutes: Int), interval(seconds: Int) }`; `parseUpdates(_ body: Data, chatID: Int64) -> (next: Int64?, commands: [Command])`; `format(_ n: Notification, showText: Bool) -> String`; `Copy` constants (lowercase, glyphs): direct `"▚ anna:\nПривет"` (header lowercased, text verbatim), group `"▚ склад север · олег:\nОтчёт готов"`, hidden `"▚ склад север · олег: new message"`, `teamsNotRunning = "▞ teams isn't running"`, `teamsNoAccess = "▞ teams is open without access. open teamsie settings → general → restart teams with access"`, `connected = "▚ teamsie is connected. new teams messages will land here"`, `endOfDay = "▞ work's done for today. jiggle is off. see you tomorrow"`, replies `"▖ notifications paused"`, `"▗ notifications on"`, `"▘ jiggle on"`, `"▘ jiggle off"`, `"▝ jiggle stops in 30 min"`, `"▝ timer cancelled"`, `"▝ jiggle interval: 1 min 30 s"`; `looksLikeToken`, `parseGetMe`, `findChat`; `TelegramClient(token:chatID:)` with `async` `send(_:)`, `sendAnimation(gif: Data, caption:)` (multipart), `getUpdates(offset:timeout:)`, `getMe()`; errors never include the token.

- [ ] Step 1: tests — format (direct, group, hidden, truncate 1000 + `…`, markup/newlines kept, header lowercase while text keeps case), `parseAllCommands`, `botSuffix`, `stopInDurations` (`1h30m` → 90), `intervalDurations`, `invalidArgsIgnored`, `otherChatIgnoredOffsetAdvances`, `emptyResult`, setup (`getMeOK`, `getMeError`, `findChatLatestPrivate`, `findChatNone`, `tokenShape`), `multipartBodyContainsGifAndCaption` (pure builder). → FAIL. **Step 2:** implement → PASS. Commit.

### Task 5: Tracker, presence, jiggler, patterns

**Files:** `Sources/TeamsieCore/Tracker.swift`, `Presence.swift`, `Jiggler.swift`, `Pattern.swift`; tests for each.

**Interfaces — Produces:** `Tracker(meName:)`, `observe(_ rows: [ChatRow]) -> [Notification]`, `rebaseline()`; `Presence(awayAfter:)`, `update(_ s: InputSample, now: TimeInterval /*monotonic*/, ignoreCursorUntil: TimeInterval?) -> PresenceState`; `Jiggler` with `stopAt: Date?`, `decide(cfg: JiggleConfig, wall: Date, now: TimeInterval, realIdle: TimeInterval, locked: Bool) -> JiggleAction (.none, .post, .postAndMove, .stopTimerFired)`; `cursorPath(_ p: CursorPattern, from: CGPoint, radius: CGFloat) -> [CGPoint]`, `Pattern.stepInterval = 0.045`.

- [ ] Step 1: port all Rust tests (tracker 13, presence 9, jiggle 8, pattern 5) plus `circleAndStarTakeAboutOneAndHalfSeconds` (`path.count * stepInterval` within 1.2…1.8 s). → FAIL. **Step 2:** implement → PASS. Commit.

### Task 6: Core gating, outbox, commands, status text

**Files:** `Sources/TeamsieCore/Core.swift`, `Commands.swift`; tests.

**Interfaces — Produces:** `TeamsScan { notRunning, noAccess, rows([ChatRow]) }`, `TeamsStatus`, `Ctx { away, teamsFront, working }`, `NotifyConfig { notify, when, paused, showText, onlyDuringWork }`, `Core.onScan(_:ctx:cfg:now:) -> [String]`, `Outbox(capacity: 50)` with `push`, `flush(send:) async -> Int`; `StatusInfo` and `statusText(_:) -> String` (lowercase: `"at your desk"` / `"away 12 min"`, `"teams: readable"`, `"jiggle: on, stops in 1 h 30 min"`, `"work ends in 2 h 15 min"` / `"outside work hours, next start mon 09:00"`, `"notifications: on"`); `Runtime { settings, jiggler, paused }`, `apply(_ cmd: Command, to: inout Runtime, wall: Date, status: StatusInfo) -> String`.

- [ ] Step 1: port core (12) and commands (6) tests with lowercase copy, plus `outsideWorkHoursHoldsBackWhenOnlyDuringWork`, `statusTextShowsWorkEnd`. → FAIL. **Step 2:** implement → PASS. Commit.

### Task 7: macOS adapters and live jiggle check

**Files:** `Sources/TeamsieCore/Input.swift`, `Teams.swift`, `LoginItem.swift`; `Sources/teamsie-check/main.swift` (`jiggle` subcommand); tests `AdapterSmokeTests.swift`.

**Interfaces — Produces:** `Input.cursor()`, `Input.idleSeconds(_: InputKind)`, `Input.postMouseMoved()`, `Input.trace(_ points: [CGPoint], step: TimeInterval)`, `Input.screenLocked()`, `SleepAssertion.hold(reason:) -> SleepAssertion?` (released on `deinit`), `Input.hidIdleSeconds()`; `Teams.launchArguments` (`--env`, flag, `-a`, `Microsoft Teams`), `Teams.isRunning`, `Teams.launchWithAccess()`, `Teams.quit(timeout:) -> Bool`, `Teams.restartWithAccess()`, `Teams.scan(maxDepth:) -> TeamsScan`; `LoginItem.setEnabled(_:)` via `SMAppService.mainApp` (ignored outside a bundle).

- [ ] Step 1: smoke tests (`cursorIsFinite`, `idleNonNegative`, `screenLockedReturns`, `sleepAssertionHoldsAndReleases`, `launchArgumentsCarryFlag`, `scanReturnsAVariant`) → FAIL. **Step 2:** implement → PASS.
- [ ] Step 3: live `teamsie-check jiggle` and `teamsie-check jiggle --pattern circle`: HID idle drops below 1 s, cursor ends where it started. Commit.

### Task 8: Pixel art (menu-bar icons and Telegram GIF)

**Files:** `Sources/TeamsieCore/PixelArt.swift`, `GIF.swift`; test `PixelArtTests.swift`.

**Interfaces — Produces:** `PixelSprite { width, height, frames: [[UInt8]] /*0/1 per pixel*/, fps }`; sprites `cat.dance` (4 frames), `cat.sleep` (2), `ghost.bob` (4), `cursor.still` (1); `dotFrames(count: 24)` (procedural breathing dot); `IconStyle.sprite(active: Bool) -> PixelSprite`; `PixelArt.templateImage(frame:sprite:pointHeight: 16) -> NSImage` (`isTemplate = true`); `GIF.make(sprite:scale:fg:bg:) -> Data` via ImageIO.

- [ ] Step 1: tests — every sprite frame has `width*height` cells and at least one lit pixel; cat dance frames differ; fps ≤ 4; `dotFrames` radii rise then fall; template image is 16 pt tall and `isTemplate`; GIF data starts with `GIF89a` and has the sprite's frame count. → FAIL. **Step 2:** draw the sprites (my art) and implement → PASS. Commit.

### Task 9: Engine (one tick of the app) with fakes

**Files:** `Sources/TeamsieCore/Engine.swift`; test `EngineTests.swift`.

**Interfaces — Produces:** `protocol System { input sample, post/move, frontmost-is-Teams, Teams scan, now/wall }`; `final class Engine` (owns Runtime, Core, Presence, Tracker, work-hour state) with `tick(system:) -> [Outgoing]` where `Outgoing { text(String), animation(gif: Data, caption: String) }` and `snapshot() -> EngineSnapshot` (everything the menu and Settings show: presence, time left, recent 5 messages, Teams status, bot state is outside).

Rules: effective jiggle = `settings.jiggle && (!workHours.enabled || isWorking)`; at a working→not-working transition send `Copy.endOfDay` with the sleeping-cat GIF once per day; at not-working→working send nothing; stop timer fires as before; ignore-cursor window = pattern duration + 1 s.

- [ ] Step 1: tests with a fake `System` — `jiggleOnlyInsideWorkHours`, `endOfDayMessageOnceAt1800`, `weekendNeverJiggles`, `stopTimerTurnsJiggleOff`, `notificationsFollowNotifyWhenAndWorkHours`, `recentKeepsLastFive`, `lockedStopsJiggle`. → FAIL. **Step 2:** implement → PASS. Commit.

### Task 10: The app — status item, native menu, Settings window

**Files:** `Sources/Teamsie/TeamsieApp.swift` (`@main`, `NSApplication` accessory), `AppModel.swift` (`@MainActor ObservableObject`: engine timer 2 s, Telegram sender/poller tasks, bot setup flow, persistence), `StatusItemController.swift` (animated template icon, `NSMenu` rebuilt in `menuNeedsUpdate`), `SettingsWindow.swift`, `SettingsViews/*.swift` (Today, Work hours, Jiggle, Notifications, Telegram, Appearance, General), `Theme.swift`.

- Menu (only): status line · time-left line · up to 5 recent messages (`10:21  anna — привет…`, truncated) · a problem line only when action is needed · separator · `Settings…` (⌘,) · `Quit Teamsie` (⌘Q).
- Settings: sidebar list of the seven sections; calm theme per Global Constraints; progressive disclosure exactly as spec E; every control writes `settings.json` immediately; bot setup as in Rust (check token → find chat → save + connected message with GIF).
- [ ] Step 1: `swift build -c release` with no warnings; `swift test` all green.
- [ ] Step 2: launch the built binary briefly with `--self-check` (builds the menu and Settings view off-screen, prints the menu item titles, exits) → menu titles match the spec. Commit.

### Task 11: Bundle, install, README, push, live check

**Files:** `scripts/bundle.sh`, `packaging/Info.plist` (reuse), `README.md` (rewrite for Swift), app icon optional.

- [ ] Step 1: `scripts/bundle.sh --install` → `~/Applications/Teamsie.app` (ad-hoc signed, `codesign -v` silent), quits a running Rust Teamsie first.
- [ ] Step 2: commit, push `feat/teams-tg` (now Swift) to the private repo.
- [ ] Step 3: live with the user: icon size and animations; menu content; Settings sections and hidden parts; bot connected card; `/status` reply with GIF; a Teams message → lowercase ping; work-hours end (temporarily set end to now+2 min) → one end-of-day message, jiggle off.
