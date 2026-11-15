# Teamsie (menu-bar jiggler + Teams → Telegram notifier) Implementation Plan — v2

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `Teamsie.app`, a Rust menu-bar app that keeps the Mac "active" without clicking (jiggler with stop timer and optional cursor nudge), knows when the user is really away, reads the Teams chat list through Accessibility and pings the user's Telegram bot about new messages while they are away.

**Architecture:** Pure, unit-tested core modules (`config`, `telegram`, `extract`, `tracker`, `presence`, `jiggle`, `core`, `commands`) fed by thin macOS adapters (`ax`, `input`, `teams`) and driven by a `tao` event loop with a `tray-icon`/`muda` menu plus two worker threads (scanner every 2 s, Telegram long-poll). The scrubbed fixture `tests/fixtures/teams_tree.json` stands in for Teams in tests.

**Tech Stack:** Rust stable (edition 2021), `accessibility-sys`, `core-foundation`, `core-graphics`, IOKit via `extern "C"`, `sysinfo`, `serde`/`serde_json`, `ureq`, `tray-icon`, `muda`, `tao`, `wry` (popover panel UI, HTML/CSS bundled).

**Spec:** `docs/superpowers/specs/2026-11-15-teams-telegram-notifier-design.md` (base design + addenda A and B).

## Global Constraints

- macOS 27, new Teams (`MSTeams`, `com.microsoft.teams2`). Teams is readable only when launched with `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility`.
- No Microsoft Graph / company API / Teams settings change. Only Accessibility reads, synthetic mouse-moved events, IOKit power assertions, Telegram Bot API.
- The app never clicks or types. Cursor moves only when "Двигать курсор" is on: 1 px and straight back.
- Message text never written to disk. Telegram: plain text (no `parse_mode`), only to `TELEGRAM_CHAT_ID`; other chats ignored.
- Defaults: jiggle on, interval 60 s (menu presets 30 s / 1 min / 2 min / 5 min), move cursor off, notify on, only-when-away on, away after 3 min, launch at login on, poll 2 s.
- First scan after start / after Teams recovers is a silent baseline. Own (`You: `), muted, system and empty previews never ping.
- Stop timer uses wall clock (`SystemTime`), so it fires correctly after the Mac slept.
- Paths: `~/Library/Application Support/Teamsie/{.env,settings.json}` (.env chmod 600); bundle id `local.teamsie`; LaunchAgent `~/Library/LaunchAgents/local.teamsie.plist`.
- No real names, message text or tokens in the repo (`.env`, `probe-out/` gitignored, fixture scrubbed).

## Review Focus

1. Teams running without the flag (e.g. its own autostart after reboot): status "без доступа", exactly one Telegram notice after 30 s, no crash, silent re-baseline once relaunched with access. (Task 8)
2. Screen locked or Mac asleep: jiggling stops, user counts as away, no flood of old messages after unlock/wake. (Tasks 6, 7, 8)
3. The optional cursor nudge never flips presence to "на месте"; a real mouse move does within one scan. (Task 6)
4. Long or odd preview text (1000+ chars, emoji, `<`, `_`, newlines): truncated to 1000 chars + `…`, sent verbatim as plain text. (Task 3)
5. Telegram unreachable: up to 50 queued messages kept in order and retried, no crash. (Task 8)

---

### Task 1: Accessibility snapshot + probe + scrubbed fixture — DONE except Steps 9–10

**Files (exist):** `Cargo.toml`, `src/lib.rs`, `src/ax.rs`, `src/bin/ax_probe.rs`, `tests/ax_node.rs`. **Create:** `src/bin/make_fixture.rs`, `tests/fixtures/teams_tree.json`.

**Interfaces (exist):** `ax::Node {role, title, value, description, children}`, `ax::outline`, `ax::is_trusted`, `ax::find_pid(&str) -> Option<i32>`, `ax::snapshot(pid, max_depth) -> Result<Node, AxError>`.

- [x] Steps 1–8: scaffold, tests (6 green), probe, gate passed with the env flag (ledger).
- [ ] **Step 9: Write `src/bin/make_fixture.rs`** (dev tool): reads `probe-out/teams-tree.json`, keeps the path root → `AXOutline(description "Chats")` with every title on that path replaced by `Chat | Тест`, takes one real chat row that has 3 static texts and one that has 2 as templates (all title/value/description in their subtrees cleared), and emits these rows, in order, under a section row titled `Chats`:
  1. `Chat Анна Смирнова (Contoso) Away Last message Привет, ты на месте? 10:15` — statics `Анна Смирнова (Contoso)`, `10:15`, `Привет, ты на месте?`
  2. `Chat Борис Ким (Contoso) Last message You: Да, сейчас 10:16` — `Борис Ким (Contoso)`, `10:16`, `You: Да, сейчас`
  3. `Group chat Склад Север Last message Олег: Отчёт готов 10:20` — `Склад Север`, `10:20`, `Олег: Отчёт готов`
  4. `Meeting chat Планёрка Muted Last message Ирина: Всем привет 09:00` — `Планёрка`, `09:00`, `Ирина: Всем привет`
  5. `Meeting chat Еженедельная встреча Last message Recording is ready 08:00` — `Еженедельная встреча`, `08:00`, `Recording is ready`
  6. `Chat Вера Ли (Contoso) Last message 11.11` (2-static template) — `Вера Ли (Contoso)`, `11.11`
  Writes `tests/fixtures/teams_tree.json`.
- [ ] **Step 10: Privacy check + commit.** Every word ≥4 letters from the probe's static texts, except Teams UI words, must be absent from the fixture: a one-off script prints the count of leaks; Expected: `0`. Commit (`test: scrubbed Teams tree fixture`).

### Task 2: Secrets and settings

**Files:** Create `src/config.rs`; Test `tests/config.rs`.

**Interfaces — Produces:**
- `pub struct Secrets { pub token: String, pub chat_id: i64, pub me_name: Option<String> }`; `Secrets::parse(&str) -> Result<Secrets, ConfigError>`; `Secrets::load(&Path) -> Result<Secrets, ConfigError>` (stderr warning if mode looser than 0600). `pub enum ConfigError { Missing(&'static str), Invalid(&'static str), Io(String) }`.
- `#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)] #[serde(default)] pub struct Settings { pub jiggle: bool, pub interval_secs: u64, pub move_cursor: bool, pub notify: bool, pub only_when_away: bool, pub away_minutes: u64, pub launch_at_login: bool }` with `Default` = the Global Constraints defaults; `Settings::load(&Path) -> Settings` (missing or corrupt file → defaults); `Settings::save(&self, &Path) -> std::io::Result<()>` (write `*.tmp`, rename).
- `pub fn app_dir() -> PathBuf` → `$HOME/Library/Application Support/Teamsie`.

- [ ] **Step 1: Failing tests:** `secrets_parse_required` (`TELEGRAM_TOKEN=123:abc`, `TELEGRAM_CHAT_ID=42` → chat_id 42, me_name None); `secrets_me_name_optional` (`ME_NAME=Jane` → `Some("Jane")`); `secrets_missing_token` (`Err(Missing("TELEGRAM_TOKEN"))`); `secrets_bad_chat_id` (`Err(Invalid("TELEGRAM_CHAT_ID"))`); `secrets_ignore_comments_blank_quotes_unknown_keys`; `settings_defaults` (true, 60, false, true, true, 3, true); `settings_partial_json_fills_defaults` (`{"interval_secs":30}`); `settings_corrupt_json_gives_defaults`; `settings_save_load_roundtrip` (unique dir under `std::env::temp_dir()`).
- [ ] **Step 2:** `cargo test --test config` → FAIL (not defined). **Step 3:** implement. **Step 4:** → PASS. **Step 5:** commit.

### Task 3: Telegram

**Files:** Create `src/telegram.rs`, `src/tracker.rs` (only `pub struct Notification { pub chat: String, pub sender: String, pub text: String }` for now); Test `tests/telegram.rs`.

**Interfaces — Produces:** `#[derive(Debug, PartialEq)] pub enum Command { Pause, Resume, Status, JiggleOn, JiggleOff, StopIn(u32) }`; `pub fn format_message(n: &Notification, show_text: bool) -> String`; `pub fn parse_updates(body: &str, chat_id: i64) -> (Option<i64>, Vec<Command>)`; `Client::new(token, chat_id)`, `Client::send(&self, &str) -> Result<(), TgError>`, `Client::get_updates(&self, offset: Option<i64>, timeout_s: u64) -> Result<String, TgError>` (token never in `Display`).

- [ ] **Step 1: Failing tests:** `format_direct_chat` (chat = sender = `Анна` → `"Анна:\nПривет"`); `format_group_chat` (`Склад Север`/`Олег` → `"Склад Север — Олег:\nОтчёт готов"`); `format_hidden_text` (→ `"Склад Север — Олег: новое сообщение"`); `format_truncates_to_1000_chars_plus_ellipsis`; `format_keeps_markup_and_newlines`; `parse_all_commands` (`/pause`, `/resume`, `/status`, `/jiggle_on`, `/jiggle_off`, `/stop_in 30` → `StopIn(30)`, `/stop_in 0` → `StopIn(0)`); `parse_bot_suffix` (`/pause@example_bot`); `parse_stop_in_without_number_is_ignored`; `parse_other_chat_ignored_but_offset_advances`; `parse_empty_result` → `(None, [])`.
- [ ] **Step 2:** `cargo test --test telegram` → FAIL. **Step 3:** implement (`ureq` 3, JSON body for `sendMessage`, request timeout = long-poll + 10 s). **Step 4:** → PASS. **Step 5:** commit.

### Task 4: Extract chat rows

**Files:** Create `src/extract.rs`; Test `tests/extract.rs`.

**Interfaces — Produces:** `#[derive(Debug, Clone, PartialEq)] pub enum ChatKind { Direct, Group, Meeting }`; `#[derive(Debug, Clone, PartialEq)] pub struct ChatRow { pub chat: String, pub kind: ChatKind, pub sender: Option<String>, pub text: String, pub time: String, pub own: bool, pub muted: bool }`; `pub fn extract(root: &Node) -> Option<Vec<ChatRow>>` — `None` when no `AXOutline` with description `Chats` exists (Teams without access).

Rules: chat rows = `AXRow` whose title starts with `Chat `, `Group chat ` or `Meeting chat `; static texts read in order, not descending into nested `AXRow`s; `muted` = title contains ` Muted `; preview `You: x` → own, text `x`, sender None; Direct non-own → sender = chat; Group/Meeting `Name: x` → sender `Name`; no `Name: ` prefix → sender None (system).

- [ ] **Step 1: Failing tests** (fixture): `extracts_six_rows_in_order`; `direct_row` (Анна: sender `Some("Анна Смирнова (Contoso)")`, text `Привет, ты на месте?`, time `10:15`, own false); `own_row` (Борис: own true, text `Да, сейчас`); `group_row` (sender `Some("Олег")`, text `Отчёт готов`, kind Group); `muted_meeting_row` (muted true); `system_preview_has_no_sender`; `row_without_preview_has_empty_text`; `section_rows_skipped`; `no_chats_outline_gives_none`.
- [ ] **Step 2:** `cargo test --test extract` → FAIL. **Step 3:** implement. **Step 4:** → PASS. **Step 5:** commit.

### Task 5: Tracker

**Files:** Modify `src/tracker.rs`; Test `tests/tracker.rs`.

**Interfaces — Produces:** `Tracker::new(me_name: Option<String>) -> Tracker`; `Tracker::observe(&mut self, rows: &[ChatRow]) -> Vec<Notification>`; `Tracker::rebaseline(&mut self)`. State: per chat name, last `(text, time)`; kept for chats that scroll out of view.

- [ ] **Step 1: Failing tests:** `first_observe_silent`; `changed_preview_notifies_once`; `unchanged_silent`; `same_text_new_time_notifies`; `own_skipped`; `muted_skipped`; `system_skipped`; `empty_text_skipped`; `sender_equal_to_me_name_skipped` (case-insensitive); `new_chat_first_seen_silent`; `chat_reappearing_unchanged_silent`; `chat_reappearing_changed_notifies`; `rebaseline_silences_next_observe`. Notification for direct: `chat == sender`.
- [ ] **Step 2:** `cargo test --test tracker` → FAIL. **Step 3:** implement. **Step 4:** → PASS. **Step 5:** commit.

### Task 6: Presence (am I away?)

**Files:** Create `src/presence.rs`; Test `tests/presence.rs`.

**Interfaces — Produces:** `pub struct InputSample { pub cursor: (f64, f64), pub idle_key_secs: f64, pub idle_click_secs: f64, pub idle_scroll_secs: f64, pub locked: bool }`; `Presence::new(away_after: Duration)`; `Presence::set_away_after(&mut self, Duration)`; `Presence::update(&mut self, s: &InputSample, now: Instant, ignore_cursor_until: Option<Instant>) -> PresenceState`; `pub struct PresenceState { pub away: bool, pub idle_for: Duration }`.

Approach: `last_real = max(last_real, now - min(idle_*))`; a cursor change counts as real (`last_real = now`) unless `now < ignore_cursor_until`; the first sample only records the cursor. `away = locked || now - last_real >= away_after`.

- [ ] **Step 1: Failing tests:** `present_at_start`; `away_after_three_minutes_without_input`; `key_press_returns_present`; `click_or_scroll_returns_present`; `cursor_move_returns_present`; `own_nudge_within_ignore_window_does_not_count`; `locked_is_away_immediately`; `idle_for_reports_time_since_real_input`.
- [ ] **Step 2:** `cargo test --test presence` → FAIL. **Step 3:** implement. **Step 4:** → PASS. **Step 5:** commit.

### Task 7: Jiggler (scheduler + macOS input adapter)

**Files:** Create `src/jiggle.rs`, `src/input.rs`, `src/bin/jiggle_check.rs`; Test `tests/jiggle.rs`, `tests/input_smoke.rs`.

**Interfaces — Produces:**
- `jiggle.rs`: `pub struct JiggleCfg { pub enabled: bool, pub interval: Duration, pub move_cursor: bool }`; `#[derive(Debug, PartialEq)] pub enum JiggleAction { None, Post, PostAndNudge, StopTimerFired }`; `Jiggler::new()`; `Jiggler::set_stop_at(&mut self, Option<SystemTime>)`; `Jiggler::stop_at(&self) -> Option<SystemTime>`; `Jiggler::decide(&mut self, cfg: &JiggleCfg, wall: SystemTime, now: Instant, real_idle: Duration, locked: bool) -> JiggleAction`.
  Order: stop timer reached → `StopTimerFired` (once, clears timer; caller turns jiggle off); disabled or locked → None; `real_idle < interval` → None; less than `interval` since last jiggle → None; else Post / PostAndNudge and remember `now`.
- `input.rs`: `cursor() -> (f64, f64)`; `idle_secs(kind: InputKind) -> f64` with `InputKind { Key, Click, Scroll }` (Click = min over left/right/other mouse-down; `CGEventSourceSecondsSinceLastEventType`, combined session state); `post_mouse_moved()` (mouse-moved event at the current location, posted to the HID tap); `nudge_cursor()` (warp +1 px, then back); `screen_locked() -> bool` (`CGSessionCopyCurrentDictionary` → `CGSSessionScreenIsLocked`); `SleepGuard::hold(reason: &str) -> Option<SleepGuard>` (`PreventUserIdleDisplaySleep` assertion, released on `Drop`); `hid_idle_secs() -> Option<f64>` (IOHIDSystem `HIDIdleTime`, for verification).

- [ ] **Step 1: Failing tests (`tests/jiggle.rs`):** `disabled_does_nothing`; `active_user_does_nothing` (real_idle 10 s, interval 60 s); `idle_user_gets_post`; `no_second_post_before_interval`; `move_cursor_gives_post_and_nudge`; `locked_does_nothing`; `stop_timer_fires_once_by_wall_clock` (wall passes stop_at while `now` barely moved → `StopTimerFired`, next call not); `cancel_stop_timer`.
- [ ] **Step 2:** `cargo test --test jiggle` → FAIL. **Step 3:** implement `jiggle.rs`. **Step 4:** → PASS.
- [ ] **Step 5: Failing smoke tests (`tests/input_smoke.rs`):** `cursor_is_finite`; `idle_secs_non_negative`; `screen_locked_is_false_in_session`; `sleep_guard_holds_and_releases`. → FAIL. **Step 6:** implement `input.rs` → PASS.
- [ ] **Step 7: Live check `cargo run --bin jiggle_check`:** waits until `hid_idle_secs() > 5` (prints a hint to leave the mouse alone), posts one event, prints idle before/after and cursor before/after. Expected: idle after < 1 s, cursor unchanged; with `--nudge` cursor ends where it started. **Step 8:** commit.

### Task 8: Core (notification gating, Teams status, outbox, status text)

**Files:** Create `src/core.rs`; Test `tests/core.rs`.

**Interfaces — Produces:** `pub enum TeamsScan { NotRunning, NoAccess, Rows(Vec<ChatRow>) }`; `#[derive(Debug, Clone, Copy, PartialEq)] pub enum TeamsStatus { Readable, NoAccess, NotRunning }`; `pub struct NotifyCfg { pub notify: bool, pub only_when_away: bool, pub paused: bool, pub show_text: bool }`; `Core::new(me_name: Option<String>)`; `Core::on_scan(&mut self, scan: TeamsScan, away: bool, cfg: &NotifyCfg, now: Instant) -> Vec<String>`; `Core::teams_status(&self) -> TeamsStatus`; `Outbox::new(cap)`, `push(Vec<String>)`, `flush<E>(&mut self, send: impl FnMut(&str) -> Result<(), E>) -> usize`; `pub fn status_text(s: &StatusInfo) -> String` with `pub struct StatusInfo { pub away: bool, pub idle_for: Duration, pub teams: TeamsStatus, pub jiggle: bool, pub stop_in: Option<Duration>, pub notify: bool, pub paused: bool }`.
- Copy (my call): `⚠️ Teams не запущен`; `⚠️ Teams запущен без доступа. Нажми «Перезапустить Teams с доступом» в меню Teamsie`.

- [ ] **Step 1: Failing tests:** `rows_while_away_are_sent`; `rows_while_present_are_recorded_not_sent` (only_when_away; later away with same rows → nothing); `only_when_away_off_sends_while_present`; `paused_or_notify_off_sends_nothing_but_records`; `not_running_notice_once`; `no_access_notice_only_after_30s_and_once`; `recovery_rebaselines_silently`; `outbox_keeps_unsent_on_error`; `outbox_caps_50_drops_oldest`; `status_text_present_and_away` (contains `На месте` / `Отошёл 12 мин`, Teams state word, `таймер: 1 ч 30 мин` when set).
- [ ] **Step 2:** `cargo test --test core` → FAIL. **Step 3:** implement. **Step 4:** → PASS. **Step 5:** commit.

### Task 9: Teams control

**Files:** Create `src/teams.rs`; Test `tests/teams.rs`.

**Interfaces — Produces:** `pub fn launch_args() -> Vec<String>` (args for `/usr/bin/open`: `--env`, `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility`, `-a`, `Microsoft Teams`); `pub fn launch_with_access() -> std::io::Result<()>`; `pub fn quit(timeout: Duration) -> bool` (AppleScript quit by bundle id, waits until `MSTeams` is gone); `pub fn restart_with_access() -> std::io::Result<()>`; `pub fn scan(max_depth: usize) -> TeamsScan` (`find_pid("MSTeams")` → `snapshot` → `extract`; snapshot error or `None` → `NoAccess`).

- [ ] **Step 1: Failing tests:** `launch_args_carry_accessibility_flag`; `scan_returns_a_variant_without_panicking`. → FAIL. **Step 2:** implement → PASS.
- [ ] **Step 3: Live:** add `src/bin/teams_check.rs` printing only the scan variant and row count (never texts). Expected with Teams launched with access: `Readable, rows: N` with N > 0. **Step 4:** commit.

### Task 10: Menu-bar app (popover panel per spec Addendum C — show the user a static mockup first and get approval)

**Files:** Create `src/commands.rs`, `src/login_item.rs`, `src/app.rs`, `src/main.rs` (`[[bin]] name = "teamsie"`); Test `tests/commands.rs`, `tests/login_item.rs`.

**Interfaces — Produces:**
- `commands.rs`: `pub struct Runtime { pub settings: Settings, pub jiggler: Jiggler, pub paused: bool }`; `pub fn apply(rt: &mut Runtime, cmd: &Command, wall: SystemTime, status: &StatusInfo) -> String` (reply text). Replies (my call): `⏸ Уведомления на паузе`, `▶️ Уведомления включены`, `🖱 Шевеление включено`, `🖱 Шевеление выключено`, `⏲ Шевеление остановится через N мин`, `⏲ Таймер отменён`, `/status` → `status_text`.
- `login_item.rs`: `pub fn plist(app_exe: &Path) -> String` (Label `local.teamsie`, ProgramArguments = exe, RunAtLoad true, KeepAlive false); `pub fn set_enabled(on: bool, app_exe: &Path) -> std::io::Result<()>`.
- `app.rs`/`main.rs`: tray icon (two generated 18×18 template icons), menu exactly as the spec's Form section; scanner thread every 2 s: input sample → presence → jiggler decide → post/nudge (+ `ignore_cursor_until = now + 1 s`) → `teams::scan` → `core.on_scan` → outbox flush; `SleepGuard` held while jiggle on and not locked; Telegram thread: drain backlog at start, long-poll 30 s, `commands::apply`, reply via outbox; menu refreshed each second via an `EventLoopProxy` user event; settings saved on every toggle; at start: load `.env` from `app_dir()` (missing → menu status "нет .env" and no Telegram), launch Teams with access if not running, sync login item.

- [ ] **Step 1: Failing tests:** `pause_resume`; `jiggle_on_off_updates_settings`; `stop_in_30_sets_timer_30_minutes_from_wall`; `stop_in_0_cancels`; `status_returns_status_text`; `plist_has_label_program_and_run_at_load`.
- [ ] **Step 2:** `cargo test --test commands --test login_item` → FAIL. **Step 3:** implement `commands.rs`, `login_item.rs` → PASS.
- [ ] **Step 4:** implement `app.rs`/`main.rs`; `cargo build --release` with no warnings; `cargo test` (whole suite) green. **Step 5:** commit.

### Task 11: Bundle, install, live verification

**Files:** Create `scripts/bundle.sh`, `packaging/Info.plist`, `README.md`.

- [ ] **Step 1:** `packaging/Info.plist`: `CFBundleIdentifier local.teamsie`, `CFBundleName Teamsie`, `CFBundleExecutable teamsie`, `LSUIElement true`, `NSAccessibilityUsageDescription` (Russian). `scripts/bundle.sh`: release build → `target/Teamsie.app` → `codesign --force --sign - --deep` → copy to `~/Applications/Teamsie.app`; moves the project `.env` to `app_dir()` if not there yet (chmod 600, never printed).
- [ ] **Step 2:** run it; Expected: `codesign -v ~/Applications/Teamsie.app` silent, `.env` mode `-rw-------` in app_dir.
- [ ] **Step 3: Live checks with the user** (grant Accessibility to Teamsie.app first): icon in the menu bar; after 10 idle minutes Teams stays Available and the cursor never moved (and moves 1 px and back with the option); status flips to "Отошёл" after 3 min and back on mouse move; a colleague's message while away → Telegram ping, while present → none; `/status`, `/pause`, `/resume`, `/stop_in 1` (jiggling stops after a minute, note arrives); "Перезапустить Teams с доступом" works; Teams launched without flag → one notice after 30 s; screen lock stops jiggling; login item starts Teamsie after logout/login.
- [ ] **Step 4:** README (install, permissions, .env, menu, commands, re-grant after rebuild); commit.
