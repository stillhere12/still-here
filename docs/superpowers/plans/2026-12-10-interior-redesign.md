# Interior Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild the panel, Settings and first launch in the approved paper-and-ink design, and redraw the app icon.

**Architecture:** New tokens and components live in one new file, `PrintKit.swift`; screens are rewritten on top of it; the engine, models and copy stay. Colours are dynamic `NSColor`s (light paper, dark carbon); fonts go through `Typeface`, which uses bundled Archivo and Courier Prime when present and system faces otherwise.

**Tech Stack:** Swift 6 toolchain (Swift 5 mode), SwiftUI + AppKit, macOS 13+, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-10-interior-redesign-design.md`

## Global Constraints

- macOS 13 minimum: no API newer than macOS 13 without an `#available` check.
- Colours exactly as in the spec; the five accent raw values stay `blue, lilac, sage, peach, graphite`.
- Default accent becomes `.peach` (red ink); saved settings keep theirs.
- Text contrast 4.5:1 or more on every ply; Reduce Motion stops every loop and the bubble pop.
- Copy is the app's existing English copy; new strings only for the first launch steps and the scene lines named in the spec.
- Run tests with `./scripts/test.sh`; build with `SWIFT_CMD=build ./scripts/test.sh`; screenshots with the app's `--self-check <dir>`.
- No commits unless the user asks.

## Review Focus

- Long values (`Nothing to report`, a custom timer like `Stops in 6 h 45 min`) must not push the panel past 300 pt: the value truncates or wraps, the row stays one line high.
- Dark appearance: every ply, ink, rule and bubble switches; nothing stays pink-on-white.
- Increase Contrast: rules get stronger (ink at 70%).
- A day whose end is before its start shows the inline error and a dashed bar in the week grid.
- Work hours off: Schedule hides days and hours and the week grid shows every day off.

---

### Task 1: Ink accents in the core

**Files:**
- Modify: `Sources/StillHereCore/Settings.swift` (`AccentColor.rgb`, `Settings.accent` default)
- Test: `Tests/StillHereCoreTests/SettingsTests.swift`

**Interfaces:**
- Produces: `AccentColor.rgb` returns the ink colours; `Settings().accent == .peach`.

- [ ] **Step 1: Write the failing tests** `accentDefaultsToRedInkAndDecodes` (`#expect(Settings().accent == .peach)`, `"sage"` still decodes) and `accentsAreTheFivePrintInks` (peach `(138, 28, 50)`, blue `(31, 69, 168)`, lilac `(88, 59, 160)`, sage `(20, 87, 63)`, graphite `(38, 38, 43)`, compared as `rgb * 255` rounded).
- [ ] **Step 2: Run** `./scripts/test.sh --filter accent`; expect both to fail.
- [ ] **Step 3: Change the values and the default.**
- [ ] **Step 4: Run** the same filter; expect PASS.

### Task 2: App icon

**Files:**
- Modify: `Sources/StillHereCore/PixelArt.swift` (`AppIcon.render(pixels:)`)
- Test: `Tests/StillHereCoreTests/PixelArtTests.swift`

- [ ] **Step 1: Write the failing test** `appIconIsPinkPaperWithTheCat`: at 512 px the pixel at (0.2, 0.2) of the body is within 6 of `#F5CBD3` per channel, and some pixel in the lower half matches the cat's ginger `#E89B52`.
- [ ] **Step 2: Run** `./scripts/test.sh --filter appIcon`; expect the new test to fail.
- [ ] **Step 3: Redraw:** the 824/1024 squircle in pink ply with a soft shadow; the cat (`Sprites.catBusy` frame 0, `Inks.cat`) in whole pixels on a thin ink ground line; from 64 px a white speech bubble with an ink outline and three typed dots above right; below 64 px only the cat, larger. Keep the existing size handling.
- [ ] **Step 4: Run** the filter; expect PASS (and `appIconRendersAtRequestedSize`).

### Task 3: PrintKit

**Files:**
- Create: `Sources/StillHere/PrintKit.swift`
- Modify: `Sources/StillHere/StillHereApp.swift` (call `Typeface.registerBundledFonts()` first thing), `scripts/bundle.sh` (copy `Sources/StillHere/Fonts/*` into `Contents/Resources/Fonts` when present)

**Interfaces (produces):**
- `enum Ply { static let panel, overview, schedule, appearance, bubble: Color }`, `enum Paper { static let typed, secondary: Color }`, `func ink(_ accent: AccentColor) -> Color` (light: the accent; dark: 72% towards white), `PaperRule` (1 pt, ink 38%, 70% with Increase Contrast).
- `enum Typeface { static func registerBundledFonts(); static func wordmark(_ size: CGFloat) -> Font; static func printed(_ size: CGFloat) -> Font; static func typed(_ size: CGFloat, bold: Bool = false) -> Font }`.
- Views: `PrintedLabel(text:symbol:)`, `PaperRule()`, `Pill(title:selected:hovered:spoken:width:action:)`, `PrintedSwitchStyle: ToggleStyle`, `PrintButton(title:symbol:primary:action:)`, `FactRow(label:symbol:value:)`, `WorkdayRule(progress:start:end:)`, `SpeechBubble: InsettableShape`, `CompanionSays(style:active:line:)`, `TypedField(label:placeholder:text:invalid:onSubmit:)`, `SettingsTabs(nav:)`.

- [ ] **Step 1: Write the file;** build with `SWIFT_CMD=build ./scripts/test.sh`; expect success.

### Task 4: Menu bar panel

**Files:** Modify `Sources/StillHere/MenuPanel.swift` (body), `Sources/StillHere/MenuWindow.swift` (`PanelChrome.background`: ply layer, 12 pt corners, window shadow kept).

- [ ] **Step 1: Rewrite** the panel per the spec, reusing `StatusCopy`, `TimerChoice`, `AccessBeat`, `HoverState.panel` and the ⌘J/⌘,/⌘Q shortcuts.
- [ ] **Step 2: Snapshots:** `--self-check` → `panel-light`, `panel-dark`, `state-*-panel-*` match the canvas board "Panel, states".

### Task 5: Scene, week grid and schedule controls

**Files:** Modify `Sources/StillHere/Mascots.swift` (`MascotScene` drawn as a two-colour print), `Sources/StillHere/WorkHoursControls.swift` (`WeekdayPicker` as day boxes, `TimeChip` as a typed field with an underline, `HoursEditor` without the timeline; add `WeekGrid(hours: WorkHours, today: Int, now: Int)`; remove `DayTimeline`, `HoursDraft`, `HoursKnob`).

- [ ] **Step 1: Rewrite;** build; expect success.

### Task 6: Settings window and first launch

**Files:** Modify `Sources/StillHere/SettingsView.swift` (tabs in the title bar row, plies per section, Overview with the first-launch steps when access is missing, Schedule, Appearance), `Sources/StillHere/StillHereApp.swift` (snapshot list unchanged).

- [ ] **Step 1: Rewrite;** build; run all tests; expect the suite to pass as it did before this work.
- [ ] **Step 2: Snapshots** of every page light and dark and the timer, off and access states; compare with the canvas boards; fix in one batch; shoot again once.
