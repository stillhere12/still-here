import AppKit
@preconcurrency import StillHereCore
import SwiftUI

// MARK: - Navigation

enum SettingsSection: String, CaseIterable, Identifiable {
    case overview, schedule, appearance, messages
    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Overview"
        case .schedule: return "Schedule"
        case .appearance: return "Appearance"
        case .messages: return "Messages"
        }
    }

    /// The SF Symbol on the section's tab.
    var symbol: String {
        switch self {
        case .overview: return "house"
        case .schedule: return "calendar"
        case .appearance: return "paintpalette"
        case .messages: return "paperplane"
        }
    }

    /// The tile colour the Messages page's rows still use.
    var tint: Color {
        switch self {
        case .overview: return TileColor.overview
        case .schedule: return TileColor.schedule
        case .appearance: return TileColor.appearance
        case .messages: return TileColor.messages
        }
    }

    /// The paper the section is printed on, so you know where you are
    /// before you read.
    var paper: Color {
        switch self {
        case .overview, .messages: return Paper.overview
        case .schedule: return Paper.schedule
        case .appearance: return Paper.panel
        }
    }

    /// Sections with a tab. Messages hides while `Features.messaging` is off.
    static var visible: [SettingsSection] {
        allCases.filter { $0 != .messages || Features.messaging }
    }
}

/// The height of the page's content, so the window can fit it.
struct PageHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

final class SettingsNav: ObservableObject {
    @Published var section: SettingsSection = .overview
    /// How tall the current page's content is; the window grows or shrinks
    /// to it, like a Mac settings window does from tab to tab.
    @Published var pageHeight: CGFloat = 0
    /// The window's title bar row, where the tabs sit. The window measures
    /// it once shown; snapshots keep the default.
    @Published var titleBarHeight: CGFloat = Metrics.titleBar
}

enum AppVersion {
    static var short: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "dev"
    }
}

// MARK: - The window

/// The wordmark and the section tabs, in the window's title bar beside the
/// traffic lights (an NSToolbar item hosts it). The current tab is filled
/// with ink.
struct SettingsTabs: View {
    @ObservedObject var model: AppModel
    @ObservedObject var nav: SettingsNav
    @ObservedObject var hover = HoverState.settings

    var body: some View {
        let accent = model.settings.accent
        HStack(spacing: 22) {
            Text(verbatim: "STILL HERE")
                .font(Typeface.wordmark(18))
                .tracking(0.36)
                .foregroundStyle(PrintInk.color(accent))
                .accessibilityHidden(true)
            HStack(spacing: 4) {
                ForEach(SettingsSection.visible) { s in tab(s, accent: accent) }
            }
        }
        .fixedSize()
        .padding(.leading, 6)
    }

    private func tab(_ s: SettingsSection, accent: AccentColor) -> some View {
        let on = nav.section == s
        let hovered = hover.id == "tab.\(s.rawValue)"
        let ink = PrintInk.color(accent)
        return Button {
            Motion.run(Motion.page) { nav.section = s }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: s.symbol).font(.system(size: 11, weight: .semibold))
                Text(s.title).font(Typeface.printed(12.5)).tracking(1).textCase(.uppercase)
            }
            .foregroundStyle(on ? nav.section.paper : ink)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background(Capsule().fill(on ? ink : (hovered ? ink.opacity(0.1) : Color.clear)))
            .animation(Motion.quick, value: hovered)
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .onHover(perform: hover.track("tab.\(s.rawValue)"))
        .contentShape(.focusEffect, Capsule())
        .accessibilityLabel(s.title)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var nav: SettingsNav

    var body: some View {
        let paper = nav.section.paper
        VStack(spacing: 0) {
            // The title bar row, where the tabs are.
            Color.clear.frame(height: nav.titleBarHeight)
            PaperRule().padding(.horizontal, 20)
            ZStack(alignment: .topLeading) {
                SettingsPageScroll(model: model, nav: nav, section: nav.section)
                    .id(nav.section)
                    .transition(.opacity)
            }
            .motion(Motion.page, value: nav.section)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(paper)
        .ignoresSafeArea()
        .printed(model.settings.accent, on: paper)
        .tint(PrintInk.color(model.settings.accent))
        .frame(minWidth: Metrics.windowMinWidth, minHeight: Metrics.windowMinHeight)
        .onChange(of: nav.section) { _ in
            model.error = nil
            HoverState.settings.id = nil
            FieldFocus.shared.clear()
        }
        .onChange(of: model.needsAccess) { needs in
            if !needs { AccessBeat.shared.celebrate() }
        }
    }
}

struct SettingsPageScroll: View {
    @ObservedObject var model: AppModel
    @ObservedObject var nav: SettingsNav
    var section: SettingsSection

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.sectionGap) {
                if section == .messages, let e = model.error { ErrorBanner(text: e) }
                SettingsPage(model: model, nav: nav, section: section)
            }
            .padding(.horizontal, 36)
            .padding(.top, 26)
            .padding(.bottom, 28)
            .frame(maxWidth: Metrics.pageWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
            .background(GeometryReader { g in Color.clear.preference(key: PageHeightKey.self, value: g.size.height) })
            .motion(Motion.snappy, value: model.error)
        }
        .onPreferenceChange(PageHeightKey.self) { h in
            // Only the page being switched to sets the height: while the old
            // one fades out it would hold the window at its own height, and
            // the window would fit twice.
            guard section == nav.section, h > 0 else { return }
            if abs(nav.pageHeight - h) > 0.5 { nav.pageHeight = h }
        }
        .environment(\.sectionTint, section.tint)
    }
}

struct SettingsPage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var nav: SettingsNav
    var section: SettingsSection

    var body: some View {
        switch section {
        case .overview: OverviewPage(model: model, nav: nav)
        case .schedule: SchedulePage(model: model)
        case .appearance: AppearancePage(model: model)
        case .messages: MessagesPage(model: model, accent: PrintInk.color(model.settings.accent))
        }
    }
}

/// A problem with the page as a whole, above its first group (Messages).
struct ErrorBanner: View {
    var text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.callout)
            .symbolRenderingMode(.multicolor)
            .padding(Metrics.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Metrics.groupRadius, style: .continuous)
                .fill(TileColor.attention.opacity(0.12)))
            .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

// MARK: - Shared pieces

/// One setting on a thin rule: a printed label, a hint, the control on the right.
struct PaperRow<Control: View>: View {
    var label: String
    var symbol: String? = nil
    var hint: String? = nil
    var rule = true
    @ViewBuilder var control: Control

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 16) {
                PrintedLabel(text: label, symbol: symbol)
                    .frame(width: 112, alignment: .leading)
                if let hint {
                    Text(hint)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Paper.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                control
                if hint == nil { Spacer(minLength: 0) }
            }
            .padding(.vertical, 12)
            if rule { PaperRule() }
        }
    }
}

/// The companion's corner of a page, framed in ink.
struct SceneFrame: View {
    var style: IconStyle
    var active: Bool
    var daylight: Double?
    var line: String?
    @Environment(\.ink) private var ink

    var body: some View {
        MascotScene(style: style, active: active, daylight: daylight, mascotSize: 48, mascotX: 0.2, line: line)
            .clipped()
            .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
    }
}

// MARK: - Overview: where things stand

struct OverviewPage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var nav: SettingsNav
    @ObservedObject var beat = AccessBeat.shared

    private var copy: StatusCopy { StatusCopy(status: model.status, settings: model.settings) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if model.needsAccess {
                HStack(alignment: .top, spacing: 40) {
                    FirstLaunch(model: model, nav: nav)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    SceneFrame(style: model.settings.icon, active: copy.active, daylight: copy.workday?.progress,
                               line: "I’ll be here. Technically.")
                        .frame(width: 300, height: 384)
                }
                .transition(.opacity)
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    strip
                    status
                }
                .transition(.opacity)
            }
        }
        .motion(Motion.calm, value: copy.active)
        .motion(Motion.calm, value: model.needsAccess)
        .motion(Motion.calm, value: beat.showing)
    }

    /// The day so far: clocking in, the latest stretches away and the
    /// present, four frames at most (three when the window is narrow).
    private var strip: some View {
        GeometryReader { geo in
            let now = Date(), cal = Calendar.current
            let hours = model.settings.workHours
            let frames = StripPlan.frames(day: model.day,
                                          clockIn: StripPlan.clockIn(day: model.day, workHours: hours, now: now, calendar: cal),
                                          now: now, slots: geo.size.width >= 780 ? 4 : 3,
                                          active: copy.active, onBreak: copy.onBreak,
                                          dayOff: hours.enabled && hours.start(on: now, calendar: cal) == nil,
                                          calendar: cal)
            ComicStrip(frames: frames, style: model.settings.icon, season: .here(now, calendar: cal))
        }
        .frame(height: 332)
    }

    /// The typed status and the one action, under the strip.
    private var status: some View {
        let on = copy.active
        return HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(copy.title)
                    .font(Typeface.typed(22, bold: true))
                    .foregroundStyle(Paper.typed)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(copy.detail)
                    .font(Typeface.typed(14))
                    .foregroundStyle(Paper.secondary)
                    .rollingNumbers()
            }
            .accessibilityElement(children: .combine)
            .motion(Motion.calm, value: copy.title)
            Spacer(minLength: 12)
            if beat.showing {
                HStack(spacing: 8) {
                    PrintedLabel(text: "Access granted", symbol: "checkmark.circle")
                    Text("Ready to nudge.").font(.system(size: 12.5)).foregroundStyle(Paper.typed)
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .overlay(Rectangle().strokeBorder(PrintInk.color(model.settings.accent), lineWidth: 1.5))
                .accessibilityElement(children: .combine)
                .onAppear { A11y.announce("Access granted") }
                .transition(.opacity)
            }
            PrintButton(title: on ? "Stop" : "Start", symbol: on ? "pause.fill" : "play.fill") {
                Motion.run { if on { model.stopJiggleNow() } else { model.startJiggleNow() } }
            }
            .help(on ? "Stop keeping your Mac awake" : "Keep your Mac awake now")
        }
    }
}

/// Quick timers while it's on: presets, a typed time, and the countdown.
struct StopAfterSection: View {
    @ObservedObject var model: AppModel
    @ObservedObject var hover = HoverState.settings
    @ObservedObject var timer = TimerChoice.shared

    static let presets = [1800, 3600, 7200, 14400]

    private var hint: String {
        model.settings.workHours.enabled ? "Then it pauses until your next workday." : "Then it turns off."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PrintedLabel(text: "Stop after", symbol: "timer")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    chips
                    field.padding(.leading, 6)
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) { chips }
                    field
                }
            }
            if let e = model.error { PrintedError(text: e) }
            if let stop = model.status?.stopIn {
                HStack(spacing: 14) {
                    Text("Stops in \(formatLeft(Int(stop)))")
                        .font(Typeface.typed(14, bold: true))
                        .foregroundStyle(Paper.typed)
                        .rollingNumbers()
                    PrintButton(title: "Cancel timer", primary: false) {
                        Motion.run {
                            model.cancelStopTimer()
                            timer.choose(nil)
                        }
                        A11y.announce("Timer cancelled")
                    }
                }
                .transition(.opacity)
            } else {
                Text(hint).font(.system(size: 12.5)).foregroundStyle(Paper.secondary)
            }
        }
        .motion(Motion.calm, value: model.status?.stopIn == nil)
    }

    private var chips: some View {
        ForEach(Self.presets, id: \.self) { secs in chip(secs) }
    }

    private var field: some View {
        TypedField(help: "Stop after a custom time. Type a time, like 45m or 1h30m, then press Return.",
                   placeholder: "45m", text: $model.draftStop, invalid: model.error != nil, onSubmit: setCustomStop)
    }

    private func chip(_ secs: Int) -> some View {
        Pill(title: formatShort(secs), selected: timer.lit(model.status?.stopIn) == secs, hovered: hover.id == "stop.\(secs)",
             spoken: "Stop after \(StatusCopy.spoken(secs))", width: 72) {
            timer.choose(secs)
            model.stopJiggle(after: secs)
            A11y.announce("Stops in \(StatusCopy.spoken(secs))")
        }
        .onHover(perform: hover.track("stop.\(secs)"))
    }

    private func setCustomStop() {
        if let secs = parseDuration(model.draftStop, bare: .minutes), secs > 0 {
            timer.choose(nil)
            model.stopJiggle(after: secs)
            model.draftStop = ""
            model.error = nil
            A11y.announce("Stops in \(StatusCopy.spoken(min(secs, 7 * 86400)))")
        } else {
            model.error = "Couldn’t read that time. Try 45m, 2h or 1h30m."
            A11y.announce(model.error ?? "")
        }
    }
}

// MARK: - First launch

/// Overview while Still Here has no Accessibility access: three numbered
/// steps, the first one the only one that blocks.
struct FirstLaunch: View {
    @ObservedObject var model: AppModel
    @ObservedObject var nav: SettingsNav

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Before you step away")
                .font(Typeface.typed(30, bold: true))
                .foregroundStyle(Paper.typed)
                .fixedSize(horizontal: false, vertical: true)
            Text("Three things, about a minute.")
                .font(Typeface.typed(16))
                .foregroundStyle(Paper.secondary)
                .padding(.top, 7)
            PaperRule().padding(.top, 16)
            step(1, "Allow Accessibility",
                 "Still Here moves the pointer by a pixel while you’re away. It never clicks or types. macOS asks first; then switch Still Here on in the list.") {
                PrintButton(title: "Allow access…", symbol: "hand.raised") { model.openAccessibilitySettings() }
                    .help("Asks macOS for access, then opens Privacy & Security")
            }
            step(2, "Check your hours", ScheduleSummary.text(model.settings.workHours)) {
                PrintButton(title: "Change…", primary: false) { Motion.run(Motion.page) { nav.section = .schedule } }
            }
            step(3, "Pick a companion", "\(model.settings.icon.displayName), for now. Ten more wait in Appearance.") {
                PrintButton(title: "Choose…", primary: false) { Motion.run(Motion.page) { nav.section = .appearance } }
            }
        }
    }

    private func step<Action: View>(_ n: Int, _ title: String, _ detail: String, @ViewBuilder action: () -> Action) -> some View {
        FirstLaunchStep(number: n, title: title, detail: detail, action: action())
    }
}

/// One numbered step of the first launch, on a thin rule.
struct FirstLaunchStep<Action: View>: View {
    var number: Int
    var title: String
    var detail: String
    var action: Action
    @Environment(\.ink) private var ink

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                Text("\(number)")
                    .font(Typeface.typed(22, bold: true))
                    .foregroundStyle(ink)
                    .frame(width: 22, alignment: .leading)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    PrintedLabel(text: title, size: 12)
                    Text(detail)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Paper.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Step \(number): \(title). \(detail)")
                action
            }
            .padding(.vertical, 14)
            PaperRule()
        }
    }
}

/// "Mon–Fri, 9:00–18:00. It starts and stops by itself."
enum ScheduleSummary {
    static func text(_ wh: WorkHours) -> String {
        guard wh.enabled else { return "Work hours are off. Start it from the menu bar whenever you like." }
        let on = (0..<min(7, wh.days.count)).filter { wh.days[$0].on }
        guard !on.isEmpty else { return "No workdays yet. Turn some on in Schedule." }
        let days = runs(on).map { $0.count > 2 ? "\(Weekdays.short[$0.first!])–\(Weekdays.short[$0.last!])" : $0.map { Weekdays.short[$0] }.joined(separator: ", ") }
            .joined(separator: ", ")
        let hours = wh.sameEveryDay
            ? "\(time(wh.days[0].start))–\(time(wh.days[0].end))"
            : "different hours each day"
        return "\(days), \(hours). It starts and stops by itself."
    }

    /// Consecutive day numbers grouped: [0,1,2,4] → [[0,1,2],[4]].
    static func runs(_ days: [Int]) -> [[Int]] {
        var out: [[Int]] = []
        for d in days {
            if let last = out.last?.last, last == d - 1 { out[out.count - 1].append(d) } else { out.append([d]) }
        }
        return out
    }

    /// 9:00, 18:30.
    static func time(_ minutes: Int) -> String { String(format: "%d:%02d", minutes / 60 % 24, minutes % 60) }
}

// MARK: - Schedule: when it works by itself

struct SchedulePage: View {
    @ObservedObject var model: AppModel

    private var hours: WorkHours { model.settings.workHours }

    /// Monday is 0.
    private var today: Int { (Calendar.current.component(.weekday, from: Date()) + 5) % 7 }
    private var now: Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 40) {
                    controls.frame(maxWidth: .infinity, alignment: .leading)
                    week.frame(width: 280)
                }
                VStack(alignment: .leading, spacing: 24) {
                    controls
                    week
                }
            }
            PaperRule().padding(.top, 22)
            NudgeRow(model: model)
            CoffeeBreakRows(model: model)
            PaperRow(label: "Open at login", symbol: "power", hint: "Comes back after a restart.", rule: false) {
                Toggle("Open at login", isOn: $model.settings.launchAtLogin)
                    .toggleStyle(PrintedSwitchStyle())
            }
        }
        .motion(Motion.calm, value: hours.enabled)
        .motion(Motion.calm, value: hours.sameEveryDay)
    }

    private var controls: some View {
                VStack(alignment: .leading, spacing: 0) {
            PaperRow(label: "Work hours", symbol: "calendar", hint: "Starts and stops by itself on these days.") {
                Toggle("Work hours", isOn: $model.settings.workHours.enabled)
                    .toggleStyle(PrintedSwitchStyle())
            }
            if hours.enabled {
                Group {
                    PaperRow(label: "Days", rule: false) {
                        WeekdayPicker(days: $model.settings.workHours.days)
                    }
                    PaperRow(label: "Same hours", symbol: "repeat", hint: "Every day the same") {
                        Toggle("Same hours every day", isOn: $model.settings.workHours.sameEveryDay)
                            .toggleStyle(PrintedSwitchStyle())
                    }
                    if hours.sameEveryDay {
                        PaperRow(label: "Hours") {
                            HoursEditor(start: $model.settings.workHours.days[0].start,
                                        end: $model.settings.workHours.days[0].end)
                        }
                    } else {
                        perDay
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                Text("Outside work hours, start it from the menu bar.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Paper.secondary)
                    .padding(.top, 12)
            }
        }
    }

    private var week: some View {
        VStack(alignment: .leading, spacing: 10) {
            PrintedLabel(text: "This week")
            WeekGrid(hours: hours, today: today, now: now)
        }
    }

    private var onDays: [Int] { (0..<min(7, hours.days.count)).filter { hours.days[$0].on } }

    /// One row of times for each day that is on.
    @ViewBuilder private var perDay: some View {
        if onDays.isEmpty {
            Text("No workdays. Turn on a day above to set its hours.")
                .font(.system(size: 12.5))
                .foregroundStyle(Paper.secondary)
                .padding(.vertical, 12)
        }
        ForEach(onDays, id: \.self) { i in
            let day = hours.days[i]
            VStack(alignment: .leading, spacing: 0) {
                PaperRow(label: Weekdays.short[i], rule: day.start < day.end) {
                    TimeRange(name: Weekdays.names[i], start: $model.settings.workHours.days[i].start,
                              end: $model.settings.workHours.days[i].end)
                }
                if day.start >= day.end {
                    PrintedError(text: "Ends before it starts, so it never runs.")
                        .padding(.leading, 128)
                        .padding(.bottom, 10)
                    PaperRule()
                }
            }
        }
    }
}

/// How often it nudges: presets, a typed interval, and the promise.
struct NudgeRow: View {
    @ObservedObject var model: AppModel
    @ObservedObject var hover = HoverState.settings

    static let presets: [(String, Int)] = [("30 s", 30), ("1 min", 60), ("2 min", 120), ("5 min", 300)]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    choices
                    Spacer(minLength: 12)
                    promise.frame(width: 190, alignment: .leading)
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) { choices }
                    promise.padding(.leading, 128)
                }
            }
            .padding(.vertical, 12)
            if let e = model.error {
                PrintedError(text: e).padding(.bottom, 10)
            }
            PaperRule()
        }
    }

    @ViewBuilder private var choices: some View {
        PrintedLabel(text: "Nudge every", symbol: "cursorarrow")
            .frame(width: 120, alignment: .leading)
        ForEach(Self.presets, id: \.1) { preset in chip(preset.0, preset.1) }
        TypedField(help: "Custom interval. Type an interval, like 90s or 3m, then press Return.",
                   placeholder: "90s", text: $model.draftInterval, invalid: model.error != nil, onSubmit: setCustomInterval)
            .padding(.leading, 6)
    }

    private var promise: some View {
        Text("Only while you’re away. It never clicks or types.")
            .font(.system(size: 12.5))
            .foregroundStyle(Paper.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func chip(_ title: String, _ secs: Int) -> some View {
        Pill(title: title, selected: model.settings.intervalSecs == secs, hovered: hover.id == "interval.\(secs)",
             spoken: "Every \(StatusCopy.spoken(secs))", width: 72) {
            model.settings.intervalSecs = secs
        }
        .onHover(perform: hover.track("interval.\(secs)"))
    }

    private func setCustomInterval() {
        if let secs = parseDuration(model.draftInterval, bare: .seconds) {
            model.settings.intervalSecs = clampInterval(secs)
            model.draftInterval = ""
            model.error = nil
            A11y.announce("Every \(StatusCopy.spoken(model.settings.intervalSecs))")
        } else {
            model.error = "Couldn’t read that interval. Try 90s or 3m."
            A11y.announce(model.error ?? "")
        }
    }
}

// MARK: - Appearance: the companion and the ink

struct AppearancePage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var hover = HoverState.settings
    @Environment(\.ink) private var ink
    @Environment(\.paper) private var paper

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PrintedLabel(text: "Companion")
            HStack(spacing: 0) {
                ForEach(Array(IconStyle.allCases.enumerated()), id: \.element) { i, style in
                    cell(style, last: i == IconStyle.allCases.count - 1)
                }
            }
            .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
            .padding(.top, 10)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 40) {
                    previews
                    inkAndAbout.frame(width: 296)
                }
                VStack(alignment: .leading, spacing: 26) {
                    previews
                    inkAndAbout.frame(maxWidth: 420)
                }
            }
            .padding(.top, 26)
        }
    }

    private var previews: some View {
        HStack(alignment: .top, spacing: 16) {
            preview(active: true, daylight: 0.4, line: "Looking busy on your behalf…", caption: "At work")
            preview(active: false, daylight: nil, line: "Nap privileges granted.", caption: "Off the clock")
        }
    }

    private var inkAndAbout: some View {
                VStack(alignment: .leading, spacing: 0) {
                    PrintedLabel(text: "Ink")
                    HStack(spacing: 0) {
                        ForEach(PrintInk.order, id: \.self) { a in
                            swatch(a)
                            if a != PrintInk.order.last { Spacer(minLength: 8) }
                        }
                    }
                    .padding(.top, 12)
                    Text("One ink prints every label, rule and switch.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Paper.secondary)
                        .padding(.top, 12)
                    PaperRule().padding(.top, 22)
                    about.padding(.top, 16)
                }
    }

    private func cell(_ style: IconStyle, last: Bool) -> some View {
        let selected = model.settings.icon == style
        let hovered = hover.id == "mascot.\(style.rawValue)"
        return Button { Motion.run(Motion.snappy) { model.settings.icon = style } } label: {
            VStack(spacing: 8) {
                MascotView(style: style, active: selected, size: 48, animating: selected || hovered,
                           stillFrame: selected ? 0 : 1)
                Text(style.displayName)
                    .font(Typeface.printed(11))
                    .tracking(0.9)
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(selected ? paper : ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 14)
            .padding(.bottom, 10)
            .background(selected ? ink : (hovered ? ink.opacity(0.1) : Color.clear))
            .overlay(alignment: .trailing) {
                if !last { Rectangle().fill(ink.opacity(0.38)).frame(width: 1) }
            }
            .animation(Motion.quick, value: hovered)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: Metrics.tilePressScale))
        .onHover(perform: hover.track("mascot.\(style.rawValue)"))
        .contentShape(.focusEffect, Rectangle())
        .accessibilityLabel(style.displayName)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func preview(active: Bool, daylight: Double?, line: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SceneFrame(style: model.settings.icon, active: active, daylight: daylight, line: line)
                .frame(width: 228, height: 200)
            PrintedLabel(text: caption)
        }
    }

    private func swatch(_ a: AccentColor) -> some View {
        let selected = model.settings.accent == a
        let color = PrintInk.color(a)
        return Button { Motion.run(Motion.snappy) { model.settings.accent = a } } label: {
            VStack(spacing: 7) {
                Circle()
                    .fill(color)
                    .frame(width: 30, height: 30)
                    .overlay {
                        if selected {
                            Circle().strokeBorder(color, lineWidth: 1.5).padding(-4).transition(.opacity)
                        }
                    }
                    .padding(4)
                Text(a.inkName)
                    .font(Typeface.printed(11, weight: selected ? 800 : 600))
                    .tracking(0.9)
                    .textCase(.uppercase)
                    .foregroundStyle(ink)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .contentShape(.focusEffect, Circle())
        .accessibilityLabel("\(a.inkName) ink")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help("\(a.inkName) ink")
    }

    /// The app and its two outline buttons, on their own line under it so
    /// the name never has to wrap in the narrow column.
    private var about: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                AppIconView(size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "Still Here \(AppVersion.short)")
                        .font(Typeface.typed(14, bold: true))
                        .foregroundStyle(Paper.typed)
                        .lineLimit(1)
                    Text("Status: green. Whereabouts: TBD.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Paper.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                PrintButton(title: "Welcome", primary: false) { (NSApp.delegate as? AppDelegate)?.showWelcome() }
                    .help("Play the first-launch welcome again")
                PrintButton(title: "Quit", primary: false) { NSApp.terminate(nil) }
            }
        }
    }
}
