import AppKit
@preconcurrency import StillHereCore
import SwiftUI

// MARK: - The flow

/// Where the first-launch welcome stands: the step, which way the last move
/// went, and when things happened, so every animation knows where it is.
/// (No @State in this build: view state lives in objects like this one.)
final class WelcomeFlow: ObservableObject {
    enum Step: Int, CaseIterable {
        case hello, access, hours, coffee, companion, done
    }

    @Published var step: Step = .hello
    /// The last move went forward: pages leave to the left.
    @Published var forward = true
    /// The step's rows have risen into place.
    @Published var settled = false
    /// The wordmark and the plies have printed in.
    @Published var introduced = false
    /// When the current step came in; its headline types from then.
    @Published var shownAt = Date().addingTimeInterval(0.5)
    /// When a companion was last picked, so it hops.
    @Published var hopAt = Date.distantPast
    /// When the window opened; the companion walks in from then.
    var openedAt = Date()
    var finish: () -> Void = {}

    func start() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            self.introduced = true
            self.settled = true
        }
    }

    /// Everything at rest on `step`, for snapshots.
    func rest(at step: Step) {
        self.step = step
        introduced = true
        settled = true
        shownAt = .distantPast
        openedAt = .distantPast
    }

    func go(_ to: Step) {
        guard to != step else { return }
        forward = to.rawValue > step.rawValue
        settled = false
        // A beat later, so the page that leaves already knows its direction.
        DispatchQueue.main.async {
            Motion.run(Motion.calm) { self.step = to }
            self.shownAt = Date().addingTimeInterval(Motion.reduced ? 0 : 0.22)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.settled = true }
        }
    }

    func next() {
        if let n = Step(rawValue: step.rawValue + 1) { go(n) } else { finish() }
    }

    func back() {
        if let p = Step(rawValue: step.rawValue - 1) { go(p) }
    }
}

// MARK: - The window's content

/// The first launch: six sheets that set Still Here up before the tabs
/// open. Each sheet types its headline, raises its rows one by one and has
/// its own little scene on the right; pages slide like paper being fed.
struct WelcomeView: View {
    /// The whole window, title bar included.
    static let size = NSSize(width: 880, height: 560)
    /// What to ask the window for: AppKit adds the title bar on top.
    static var contentSize: NSSize { NSSize(width: size.width, height: size.height - Metrics.titleBar) }

    @ObservedObject var model: AppModel
    @ObservedObject var flow: WelcomeFlow

    private var accent: AccentColor { model.settings.accent }
    private var ink: Color { PrintInk.color(accent) }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: Metrics.titleBar)
            PaperRule().padding(.horizontal, 20)
            ZStack(alignment: .topLeading) {
                WelcomePage(model: model, flow: flow, step: flow.step)
                    .id(flow.step)
                    .transition(slide)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .clipped()
            PaperRule().padding(.horizontal, 20)
            bottomBar
            WelcomePlies(shown: flow.introduced)
        }
        .frame(width: Self.size.width)
        .frame(maxHeight: .infinity)
        .background(Paper.overview)
        .ignoresSafeArea()
        .printed(accent, on: Paper.overview)
        .tint(ink)
        .onAppear { flow.start() }
    }

    private var slide: AnyTransition {
        guard !Motion.reduced else { return .opacity }
        let lead = AnyTransition.offset(x: -70).combined(with: .opacity)
        let trail = AnyTransition.offset(x: 70).combined(with: .opacity)
        return flow.forward ? .asymmetric(insertion: trail, removal: lead) : .asymmetric(insertion: lead, removal: trail)
    }

    private var bottomBar: some View {
        HStack(spacing: 14) {
            if flow.step == .hello {
                Button { flow.finish() } label: {
                    Text("Skip setup").underline().font(.system(size: 12.5)).foregroundStyle(ink)
                }
                .buttonStyle(.plain)
                .help("Close the welcome; everything here is in Settings too")
            } else {
                PrintButton(title: "Back", symbol: "chevron.left", primary: false) { flow.back() }
                    .keyboardShortcut("[", modifiers: .command)
            }
            Spacer(minLength: 12)
            PrintButton(title: continueTitle, symbol: flow.step == .done ? "menubar.arrow.up.rectangle" : nil) { flow.next() }
                .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 36)
        .frame(height: 68)
    }

    private var continueTitle: String {
        switch flow.step {
        case .hello: return "Get started"
        case .done: return "Open Still Here"
        default: return "Continue"
        }
    }
}

/// The wordmark and where you are, in the window's title bar beside the
/// traffic lights (the same toolbar slot the Settings tabs use).
struct WelcomeHeader: View {
    @ObservedObject var model: AppModel
    @ObservedObject var flow: WelcomeFlow

    var body: some View {
        HStack(spacing: 0) {
            PressedWordmark(pressed: flow.introduced)
            Spacer(minLength: 16)
            StepMarks(current: flow.step.rawValue, count: WelcomeFlow.Step.allCases.count)
        }
        .frame(width: 720, height: 30)
        .printed(model.settings.accent, on: Paper.overview)
    }
}

/// "STILL HERE" printed letter by letter, each coming down like a press.
struct PressedWordmark: View {
    var pressed: Bool
    var size: CGFloat = 18
    @Environment(\.ink) private var ink
    @Environment(\.accessibilityReduceMotion) private var reduce
    private let letters = Array("STILL HERE")

    var body: some View {
        HStack(spacing: 0.4) {
            ForEach(Array(letters.enumerated()), id: \.offset) { i, ch in
                Text(String(ch))
                    .font(Typeface.wordmark(size))
                    .foregroundStyle(ink)
                    .scaleEffect(pressed || reduce ? 1 : 1.7, anchor: .bottom)
                    .opacity(pressed ? 1 : 0)
                    .blur(radius: pressed || reduce ? 0 : 3)
                    .animation(reduce ? .easeOut(duration: 0.2) : Motion.snappy.delay(0.15 + 0.045 * Double(i)), value: pressed)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Still Here")
    }
}

/// Six marks: the steps behind filled, this one a longer capsule, the rest
/// outlined.
struct StepMarks: View {
    var current: Int
    var count: Int
    @Environment(\.ink) private var ink

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i <= current ? ink : Color.clear)
                    .overlay(Capsule().strokeBorder(ink, lineWidth: 1.5))
                    .frame(width: i == current ? 28 : 9, height: 9)
            }
        }
        .motion(Motion.snappy, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(current + 1) of \(count)")
    }
}

/// The edges of the form set under the white sheet: the pink and canary
/// plies, sliding in once when the window opens.
struct WelcomePlies: View {
    var shown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        VStack(spacing: 0) {
            strip(Paper.pink, delay: 0.55)
            strip(Paper.canary, delay: 0.7)
        }
        .accessibilityHidden(true)
    }

    private func strip(_ color: Color, delay: Double) -> some View {
        GeometryReader { g in
            color.offset(x: shown || reduce ? 0 : -g.size.width)
                .animation(reduce ? nil : Motion.calm.delay(delay), value: shown)
        }
        .frame(height: 4)
        .clipped()
    }
}

// MARK: - One step

struct WelcomePage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var flow: WelcomeFlow
    var step: WelcomeFlow.Step

    var body: some View {
        HStack(alignment: .top, spacing: 40) {
            VStack(alignment: .leading, spacing: 0) {
                TypedIn(text: headline, since: flow.shownAt)
                    .font(Typeface.typed(30, bold: true))
                    .foregroundStyle(Paper.typed)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(detail)
                    .font(Typeface.typed(15))
                    .lineSpacing(2)
                    .foregroundStyle(Paper.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
                    .rise(0, flow.settled)
                controls.padding(.top, 18)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            WelcomeStage(model: model, flow: flow, step: step)
                .frame(width: 300, height: 380)
                .rise(1, flow.settled)
        }
        .padding(.horizontal, 36)
        .padding(.top, 26)
    }

    private var headline: String {
        switch step {
        case .hello: return "Stay green while you step away"
        case .access: return "Let it move the pointer"
        case .hours: return "When do you work?"
        case .coffee: return "Plan a coffee break"
        case .companion: return "Pick a companion"
        case .done: return "All set"
        }
    }

    private var detail: String {
        switch step {
        case .hello:
            return "Still Here keeps your Mac awake during your work hours, and only while you’re away."
        case .access:
            return "It moves the pointer by a pixel and back. It never clicks or types. macOS asks you first."
        case .hours:
            return "It starts and stops by itself on these days."
        case .coffee:
            return "At these times it sends you off and pauses for the break. The pointer stays put."
        case .companion:
            return "It lives in your menu bar, looks busy while Still Here works and naps the rest of the time."
        case .done:
            return "Still Here lives in the menu bar, by the clock. Click your companion there for the switch, timers and coffee breaks."
        }
    }

    @ViewBuilder private var controls: some View {
        switch step {
        case .hello: HelloFacts(model: model, settled: flow.settled)
        case .access: AccessStep(model: model, settled: flow.settled)
        case .hours: HoursStep(model: model, settled: flow.settled)
        case .coffee: CoffeeBreakRows(model: model, keepRows: true).rise(1, flow.settled)
        case .companion: CompanionStep(model: model, flow: flow)
        case .done: DoneSummary(model: model, settled: flow.settled)
        }
    }
}

/// Rows rise a few points and fade in, one after another.
struct Rise: ViewModifier {
    var index: Int
    var settled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce

    func body(content: Content) -> some View {
        content
            .opacity(settled ? 1 : 0)
            .offset(y: settled || reduce ? 0 : 12)
            .animation(reduce ? .easeOut(duration: 0.2) : Motion.calm.delay(0.08 + Double(index) * 0.07), value: settled)
    }
}

extension View {
    func rise(_ index: Int, _ settled: Bool) -> some View { modifier(Rise(index: index, settled: settled)) }
}

// MARK: - The steps' controls

/// What Still Here does, as three printed facts.
struct HelloFacts: View {
    @ObservedObject var model: AppModel
    var settled: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PaperRule()
            fact(0, "calendar", "On your schedule", ScheduleSummary.days(model.settings.workHours))
            fact(1, "cursorarrow", "Only while you’re away", "Never a click or a key")
            fact(2, "menubar.rectangle", "In the menu bar", "Up by the clock")
        }
    }

    private func fact(_ i: Int, _ symbol: String, _ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                PrintedLabel(text: label, symbol: symbol)
                Spacer(minLength: 8)
                Text(value).font(Typeface.typed(13)).foregroundStyle(Paper.typed).lineLimit(1)
            }
            .padding(.vertical, 11)
            PaperRule()
        }
        .accessibilityElement(children: .combine)
        .rise(i + 1, settled)
    }
}

struct AccessStep: View {
    @ObservedObject var model: AppModel
    var settled: Bool
    @Environment(\.ink) private var ink

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: .leading) {
                if model.needsAccess {
                    HStack(spacing: 14) {
                        PrintButton(title: "Allow access…", symbol: "hand.raised") { model.openAccessibilitySettings() }
                            .help("Asks macOS for access, then opens Privacy & Security")
                        Text("Then switch Still Here on in the list.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(Paper.secondary)
                    }
                    .transition(.opacity)
                } else {
                    HStack(spacing: 10) {
                        PrintedLabel(text: "Access granted", symbol: "checkmark.circle", size: 12)
                        Text("Ready to nudge.").font(Typeface.typed(13)).foregroundStyle(Paper.typed)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
                    .transition(.asymmetric(insertion: .scale(scale: 0.9, anchor: .leading).combined(with: .opacity),
                                            removal: .opacity))
                }
            }
            .motion(Motion.snappy, value: model.needsAccess)
            .rise(1, settled)
            Text("Skip it for now if you like; the menu bar will remind you.")
                .font(.system(size: 12.5))
                .foregroundStyle(Paper.secondary)
                .rise(2, settled)
        }
    }
}

struct HoursStep: View {
    @ObservedObject var model: AppModel
    var settled: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PaperRule()
            labelled("Days") { WeekdayPicker(days: $model.settings.workHours.days) }
                .rise(1, settled)
            labelled("Hours") {
                HoursEditor(start: $model.settings.workHours.days[0].start, end: $model.settings.workHours.days[0].end)
            }
            .rise(2, settled)
            if !model.settings.workHours.sameEveryDay {
                Text("Different hours on some days? Fine-tune them in Schedule.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Paper.secondary)
                    .padding(.top, 12)
                    .rise(3, settled)
            }
        }
    }

    /// A printed label over its control, on a thin rule: the welcome's
    /// column is too narrow for Schedule's label column.
    private func labelled<Control: View>(_ label: String, @ViewBuilder control: () -> Control) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                PrintedLabel(text: label)
                control()
            }
            .padding(.vertical, 12)
            PaperRule()
        }
    }
}

struct CompanionStep: View {
    @ObservedObject var model: AppModel
    @ObservedObject var flow: WelcomeFlow
    @ObservedObject var hover = HoverState.settings
    @Environment(\.ink) private var ink
    @Environment(\.paper) private var paper

    private let rows: [[IconStyle]] = {
        let all = IconStyle.allCases
        return [Array(all.prefix(6)), Array(all.dropFirst(6))]
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(spacing: 0) {
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: 0) {
                        ForEach(Array(rows[r].enumerated()), id: \.element) { i, style in
                            cell(style, last: i == 5)
                        }
                        if rows[r].count < 6 { Color.clear.frame(maxWidth: .infinity).frame(height: 1) }
                    }
                    .overlay(alignment: .bottom) {
                        if r == 0 { Rectangle().fill(ink.opacity(0.38)).frame(height: 1) }
                    }
                }
            }
            .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
            .rise(1, flow.settled)
            HStack(spacing: 18) {
                PrintedLabel(text: "Ink")
                ForEach(PrintInk.order, id: \.self) { a in swatch(a) }
            }
            .rise(2, flow.settled)
        }
    }

    private func cell(_ style: IconStyle, last: Bool) -> some View {
        let selected = model.settings.icon == style
        let hovered = hover.id == "welcome.\(style.rawValue)"
        return Button {
            Motion.run(Motion.snappy) { model.settings.icon = style }
            flow.hopAt = Date()
        } label: {
            VStack(spacing: 5) {
                MascotView(style: style, active: selected, size: 48, animating: selected || hovered, stillFrame: selected ? 0 : 1)
                Text(style.displayName)
                    .font(Typeface.printed(10))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(selected ? paper : ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(selected ? ink : (hovered ? ink.opacity(0.1) : Color.clear))
            .overlay(alignment: .trailing) {
                if !last { Rectangle().fill(ink.opacity(0.38)).frame(width: 1) }
            }
            .animation(Motion.quick, value: hovered)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: Metrics.tilePressScale))
        .onHover(perform: hover.track("welcome.\(style.rawValue)"))
        .accessibilityLabel(style.displayName)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func swatch(_ a: AccentColor) -> some View {
        let on = model.settings.accent == a
        let color = PrintInk.color(a)
        return Button { Motion.run(Motion.snappy) { model.settings.accent = a } } label: {
            Circle()
                .fill(color)
                .frame(width: 22, height: 22)
                .padding(3)
                .overlay(Circle().strokeBorder(on ? color : Color.clear, lineWidth: 1.5))
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .help(a.inkName)
        .accessibilityLabel("\(a.inkName) ink")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// What was set, as typed facts, so the last sheet reads like a receipt.
struct DoneSummary: View {
    @ObservedObject var model: AppModel
    var settled: Bool

    private var coffee: String {
        let cb = model.settings.coffeeBreak
        guard cb.scheduled, !cb.times.isEmpty else { return "From the menu bar, any time" }
        let times = CoffeeBreak.tidy(cb.times).map { ScheduleSummary.time($0) }
        let list = times.count > 1 ? times.dropLast().joined(separator: ", ") + " and " + times.last! : times[0]
        return "\(list), \(cb.minutes) min"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PaperRule()
            row(0, "calendar", "Work hours", ScheduleSummary.days(model.settings.workHours))
            row(1, "cup.and.saucer", "Coffee break", coffee)
            row(2, "pawprint", "Companion", "\(model.settings.icon.displayName), \(model.settings.accent.inkName.lowercased()) ink")
            row(3, "hand.raised", "Accessibility", model.needsAccess ? "Not yet; the menu bar will ask" : "Allowed")
        }
    }

    private func row(_ i: Int, _ symbol: String, _ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                PrintedLabel(text: label, symbol: symbol)
                Spacer(minLength: 8)
                Text(value).font(Typeface.typed(13)).foregroundStyle(Paper.typed).lineLimit(1).truncationMode(.tail)
            }
            .padding(.vertical, 10)
            PaperRule()
        }
        .accessibilityElement(children: .combine)
        .rise(i + 1, settled)
    }
}

extension ScheduleSummary {
    /// "Mon–Fri, 9:00–18:00", the first sentence of `text`.
    static func days(_ wh: WorkHours) -> String {
        guard wh.enabled else { return "Whenever you switch it on" }
        return text(wh).components(separatedBy: ". ").first ?? text(wh)
    }
}

// MARK: - The scenes on the right

/// The canary print beside each step, framed in ink.
struct WelcomeStage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var flow: WelcomeFlow
    var step: WelcomeFlow.Step
    @Environment(\.ink) private var ink

    private var style: IconStyle { model.settings.icon }

    var body: some View {
        content
            .clipped()
            .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
            .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .hello:
            WalkIn(style: style, since: flow.openedAt)
        case .access:
            MascotScene(style: style, active: true, daylight: 0.42, mascotSize: 48, mascotX: 0.2,
                        line: model.needsAccess ? "Just the pointer. Promise." : "Pointer duty accepted.")
                .overlay(alignment: .topLeading) { PointerDemo().offset(x: 176, y: 92) }
        case .hours:
            DaySweep(style: style, start: model.settings.workHours.days[0].start, end: model.settings.workHours.days[0].end)
        case .coffee:
            MascotScene(style: style, active: true, daylight: 0.36, mascotSize: 48, mascotX: 0.2,
                        line: model.settings.coffeeBreak.scheduled ? "Coffee? I’ll wait here." : "Even a quick one helps.")
                .overlay(alignment: .topLeading) { SteamingCup().offset(x: 186, y: 96) }
        case .companion:
            Hop(style: style, hopAt: flow.hopAt, line: "\(style.displayName), reporting for duty.")
        case .done:
            MascotScene(style: style, active: true, daylight: 0.72, mascotSize: 48, mascotX: 0.2, line: "See you up there.")
                .overlay(alignment: .top) { MiniMenuBar(style: style, shown: flow.settled) }
        }
    }
}

/// Frames for an animation that runs once: `fps` a second from `since`
/// for `duration`, then one last frame.
enum OnceFrames {
    static func dates(from since: Date, duration: TimeInterval, fps: Double = 30) -> [Date] {
        stride(from: 0.0, through: duration, by: 1 / fps).map { since.addingTimeInterval($0) } + [since.addingTimeInterval(duration + 0.05)]
    }
}

/// The companion walks in from the right as the sun comes up, stops, and
/// says hello.
struct WalkIn: View {
    var style: IconStyle
    var since: Date
    @Environment(\.accessibilityReduceMotion) private var reduce
    static let delay: TimeInterval = 0.6
    static let walk: TimeInterval = 1.7
    static let hello = "Hi. I’ll hold the fort."

    var body: some View {
        let end = since.addingTimeInterval(Self.delay + Self.walk)
        if reduce || Date() >= end {
            scene(1)
        } else {
            TimelineView(.explicit(OnceFrames.dates(from: since, duration: Self.delay + Self.walk))) { ctx in
                let t = (max(ctx.date, Date()).timeIntervalSince(since) - Self.delay) / Self.walk
                scene(min(1, max(0, t)))
            }
        }
    }

    private func scene(_ t: Double) -> some View {
        let eased = 1 - pow(1 - t, 3)
        return MascotScene(style: style, active: true, daylight: 0.05 + 0.3 * eased, mascotSize: 48,
                           mascotX: 0.92 - 0.72 * eased, line: t >= 1 ? Self.hello : nil)
    }
}

/// The pointer being nudged: it traces a small square and comes back to
/// the same pixel, leaving a fading trail, every couple of seconds.
struct PointerDemo: View {
    var cell: CGFloat = 3
    @Environment(\.ink) private var ink
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.ambientMotion) private var ambient

    private static let arrow = [
        "X......", "XX.....", "XXX....", "XXXX...", "XXXXX..", "XXXXXX.",
        "XXXXXXX", "XXXX...", "XX.XX..", "X...XX.", "....XX.",
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduce || !ambient)) { ctx in
            let phase = reduce ? 0.8 : ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.6) / 2.6
            let p = Self.spot(phase)
            ZStack(alignment: .topLeading) {
                ForEach(1...6, id: \.self) { k in
                    let back = phase - Double(k) * 0.022
                    if back > 0, back < Self.moving {
                        let q = Self.spot(back)
                        Rectangle()
                            .fill(ink.opacity(0.55 - Double(k) * 0.08))
                            .frame(width: cell, height: cell)
                            .offset(x: q.x * cell, y: q.y * cell)
                    }
                }
                arrowShape.offset(x: p.x * cell, y: p.y * cell)
            }
            .frame(width: cell * 16, height: cell * 18, alignment: .topLeading)
        }
    }

    private var arrowShape: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(Self.arrow.enumerated()), id: \.offset) { r, row in
                ForEach(Array(row.enumerated()), id: \.offset) { c, ch in
                    if ch == "X" {
                        Rectangle().fill(ink).frame(width: cell, height: cell)
                            .offset(x: CGFloat(c) * cell, y: CGFloat(r) * cell)
                    }
                }
            }
        }
    }

    /// The share of each cycle spent moving.
    static let moving = 0.42

    /// Where the tip is, in cells: round a 5-cell square, then home.
    static func spot(_ phase: Double) -> CGPoint {
        guard phase > 0, phase < moving else { return .zero }
        let s = phase / moving * 4
        let side = Int(s), f = s - Double(side)
        let step = (f * 5).rounded(.down)
        switch side {
        case 0: return CGPoint(x: step, y: 0)
        case 1: return CGPoint(x: 5, y: step)
        case 2: return CGPoint(x: 5 - step, y: 5)
        default: return CGPoint(x: 0, y: 5 - step)
        }
    }
}

/// The workday going by: the sun crosses the sky again and again, the day's
/// first and last hour typed under the ground.
struct DaySweep: View {
    var style: IconStyle
    var start: Int
    var end: Int
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.ambientMotion) private var ambient

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 12, paused: reduce || !ambient)) { ctx in
            let d = reduce ? 0.5 : ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6) / 6
            MascotScene(style: style, active: true, daylight: d, mascotSize: 48, mascotX: 0.2,
                        line: "\(ScheduleSummary.time(start)) to \(ScheduleSummary.time(end)). Noted.")
        }
        .overlay(alignment: .bottom) {
            HStack {
                Text(ScheduleSummary.time(start))
                Spacer()
                Text(ScheduleSummary.time(end))
            }
            .font(Typeface.typed(11))
            .foregroundStyle(Paper.typed)
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
    }
}

/// A cup on a little table, printed in ink, with steam rising off it.
struct SteamingCup: View {
    var cell: CGFloat = 3
    @Environment(\.ink) private var ink
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.ambientMotion) private var ambient

    private static let cup = [
        "XXXXXXX..",
        "XXXXXXXXX",
        "XXXXXXX.X",
        "XXXXXXXXX",
        ".XXXXX...",
        "XXXXXXX..",
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: reduce || !ambient)) { ctx in
            let t = reduce ? 0.3 : ctx.date.timeIntervalSinceReferenceDate
            ZStack(alignment: .topLeading) {
                ForEach(0..<3, id: \.self) { w in
                    ForEach(0..<4, id: \.self) { k in
                        let rise = (t * 0.6 + Double(k) * 0.25 + Double(w) * 0.37).truncatingRemainder(dividingBy: 1)
                        let y = 36 - rise * 33
                        let x = 6 + Double(w) * 6 + sin(rise * 6.3 + Double(w)) * 2
                        Rectangle()
                            .fill(ink.opacity(0.75 * (1 - rise)))
                            .frame(width: cell, height: cell)
                            .offset(x: snap(x), y: snap(y))
                    }
                }
                ForEach(Array(Self.cup.enumerated()), id: \.offset) { r, row in
                    ForEach(Array(row.enumerated()), id: \.offset) { c, ch in
                        if ch == "X" {
                            Rectangle().fill(ink).frame(width: cell, height: cell)
                                .offset(x: CGFloat(c) * cell, y: 42 + CGFloat(r) * cell)
                        }
                    }
                }
                Rectangle().fill(ink).frame(width: 66, height: 1.5).offset(x: -18, y: 60)
            }
            .frame(width: 60, height: 64, alignment: .topLeading)
        }
    }

    private func snap(_ v: Double) -> CGFloat { (CGFloat(v) / cell).rounded() * cell }
}

/// The chosen companion on its own: it hops when picked and introduces
/// itself.
struct Hop: View {
    var style: IconStyle
    var hopAt: Date
    var line: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    static let duration: TimeInterval = 0.42

    var body: some View {
        if reduce || Date() >= hopAt.addingTimeInterval(Self.duration) {
            scene(0)
        } else {
            TimelineView(.explicit(OnceFrames.dates(from: hopAt, duration: Self.duration, fps: 40))) { ctx in
                let t = min(1, max(0, max(ctx.date, Date()).timeIntervalSince(hopAt) / Self.duration))
                scene(t)
            }
        }
    }

    private func scene(_ t: Double) -> some View {
        let lift = t > 0 && t < 1 ? (CGFloat(sin(t * .pi)) * 18 / 3).rounded() * 3 : 0
        return MascotScene(style: style, active: true, daylight: 0.55, mascotSize: 48, mascotX: 0.2,
                           line: t == 0 || t >= 1 ? line : nil, lift: lift)
    }
}

/// A sliver of menu bar along the top of the scene: the clock, and the
/// companion's icon as it will look up there, with a ring calling it out.
struct MiniMenuBar: View {
    var style: IconStyle
    var shown: Bool
    @Environment(\.ink) private var ink
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.ambientMotion) private var ambient

    var body: some View {
        HStack(spacing: 14) {
            Spacer(minLength: 0)
            ZStack {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduce || !ambient)) { ctx in
                    let p = reduce ? 0.4 : ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.8) / 1.8
                    Circle()
                        .strokeBorder(Paper.canary, lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                        .scaleEffect(1 + p * 0.9)
                        .opacity(1 - p)
                }
                Image(nsImage: PixelArt.templateImage(style.sprite(active: true), frame: 0, points: 16))
                    .renderingMode(.template)
                    .interpolation(.none)
                    .foregroundStyle(Paper.canary)
            }
            .frame(width: 22, height: 22)
            Image(systemName: "wifi").font(.system(size: 11, weight: .semibold)).foregroundStyle(Paper.canary)
            Text("Wed 15:45")
                .font(Typeface.typed(12, bold: true))
                .foregroundStyle(Paper.canary)
        }
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(ink)
        .offset(y: shown || reduce ? 0 : -30)
        .animation(reduce ? nil : Motion.calm.delay(0.35), value: shown)
    }
}
