import AppKit
@preconcurrency import StillHereCore
import SwiftUI

/// What opens from the menu bar: a sheet of the panel's pink paper. The
/// wordmark and the switch on top, a thin rule, the status typed in bold
/// with its detail, the last nudge, today's rule, the companion saying the
/// aside in a bubble, the Stop after pills while it works, and the menu rows.
struct MenuPanel: View {
    @ObservedObject var model: AppModel
    /// Which row is under the pointer (there is no @State here).
    @ObservedObject var hover = HoverState.panel
    @ObservedObject var timer = TimerChoice.shared
    @ObservedObject var beat = AccessBeat.shared
    /// Moves the aside along; the panel passes how often it has opened.
    var quipOffset = 0
    /// When the panel opened: the status types in from then, once.
    var openedAt = Date.distantPast
    var openSettings: (SettingsSection) -> Void

    init(model: AppModel, quipOffset: Int = 0, openedAt: Date = .distantPast,
         openSettings: @escaping (SettingsSection) -> Void) {
        _model = ObservedObject(wrappedValue: model)
        self.quipOffset = quipOffset
        self.openedAt = openedAt
        self.openSettings = openSettings
    }

    private var accent: AccentColor { model.settings.accent }
    private var ink: Color { PrintInk.color(accent) }
    private var copy: StatusCopy { StatusCopy(status: model.status, settings: model.settings) }
    private var quip: String? { copy.quip(offset: quipOffset) }

    static let presets = [1800, 3600, 7200, 14400]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            slip
            if copy.active && !copy.onBreak && !model.needsAccess {
                stopAfter.transition(.opacity)
            }
            PaperRule()
                .padding(.horizontal, Metrics.menuEdge)
                .padding(.top, 10)
                .padding(.bottom, 4)
            footer
        }
        .padding(.vertical, 6)
        .frame(width: Metrics.panelWidth)
        .background(Paper.panel)
        .clipShape(RoundedRectangle(cornerRadius: PanelChrome.radius, style: .continuous))
        .printed(accent, on: Paper.panel)
        .tint(ink)
        .background { shortcuts }
        .motion(Motion.calm, value: copy.active)
        .motion(Motion.calm, value: copy.onBreak)
        .motion(Motion.calm, value: model.needsAccess)
        .motion(Motion.calm, value: beat.showing)
        .onChange(of: model.needsAccess) { needs in
            if !needs { AccessBeat.shared.celebrate() }
        }
        .onDisappear { hover.id = nil }
    }

    // MARK: wordmark and switch

    private var header: some View {
        HStack(spacing: Metrics.xs) {
            Text(verbatim: "STILL HERE")
                .font(Typeface.wordmark(17))
                .tracking(0.34)
                .foregroundStyle(ink)
                .accessibilityHidden(true)
            Spacer(minLength: Metrics.xs)
            Toggle("Keep your Mac awake", isOn: Binding(
                get: { copy.active },
                set: { on in Motion.run { if on { model.startJiggleNow() } else { model.stopJiggleNow() } } }))
                .toggleStyle(PrintedSwitchStyle())
                .accessibilityValue(copy.active ? "On. \(copy.detail)" : "Off. \(copy.title)")
                .help(copy.active ? "Stop keeping your Mac awake (⌘J)" : "Keep your Mac awake now (⌘J)")
        }
        .padding(.horizontal, Metrics.menuEdge)
        .frame(height: 40)
    }

    /// ⌘J works while the panel is open, as it did with the system switch.
    private var shortcuts: some View {
        Button("") { Motion.run { if copy.active { model.stopJiggleNow() } else { model.startJiggleNow() } } }
            .keyboardShortcut("j", modifiers: .command)
            .opacity(0)
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
    }

    // MARK: status

    private var slip: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                TypedIn(text: copy.title, since: openedAt)
                    .font(Typeface.typed(16, bold: true))
                    .foregroundStyle(Paper.typed)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                // The detail types on where the title ends, like the next line
                // on a typewriter.
                TypedIn(text: copy.detail,
                        since: openedAt.addingTimeInterval(Double(copy.title.count) * TypedIn.perCharacter))
                    .font(Typeface.typed(13))
                    .foregroundStyle(Paper.secondary)
                    .lineLimit(1)
                    .rollingNumbers()
            }
            .accessibilityElement(children: .combine)
            .padding(.top, 2)
            access
            FactRow(label: "Last nudge", symbol: "cursorarrow") { lastNudge }
                .padding(.top, 8)
            if let day = copy.workday {
                WorkdayRule(progress: day.progress, start: day.start, end: day.end)
                    .padding(.top, 11)
            }
            CompanionSays(style: model.settings.icon, active: copy.active, line: quip)
                .padding(.top, 12)
        }
        .padding(.top, 10)
        .padding(.horizontal, 6)
        .padding(.bottom, 8)
        .overlay(alignment: .top) { PaperRule() }
        .padding(.horizontal, 8)
    }

    private var lastNudge: Text {
        if let last = model.lastJiggle { return Text("\(Text(last, style: .relative)) ago") }
        return Text("Nothing to report")
    }

    // MARK: Accessibility access

    @ViewBuilder private var access: some View {
        if model.needsAccess {
            VStack(alignment: .leading, spacing: 7) {
                PrintedLabel(text: "Action needed", symbol: "exclamationmark.circle")
                Text("Still Here needs Accessibility access to nudge the pointer.")
                    .font(.system(size: 12))
                    .foregroundStyle(Paper.typed)
                    .fixedSize(horizontal: false, vertical: true)
                Pill(title: "Allow access…", selected: true, height: 28) { model.openAccessibilitySettings() }
            }
            .padding(.horizontal, 10)
            .padding(.top, 9)
            .padding(.bottom, 10)
            .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
            .padding(.top, 10)
            .transition(.opacity)
        } else if beat.showing {
            HStack(spacing: 8) {
                PrintedLabel(text: "Access granted", symbol: "checkmark.circle")
                Spacer(minLength: 8)
                Text("Ready to nudge.").font(.system(size: 12)).foregroundStyle(Paper.typed)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
            .padding(.top, 10)
            .accessibilityElement(children: .combine)
            .transition(.opacity)
        }
    }

    // MARK: timers

    private var stopAfter: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: Metrics.xs) {
                PrintedLabel(text: "Stop after")
                Spacer(minLength: 0)
                if model.status?.stopIn != nil {
                    Button {
                        Motion.run {
                            model.cancelStopTimer()
                            timer.choose(nil)
                        }
                        A11y.announce("Timer cancelled")
                    } label: {
                        Text("Cancel timer").underline().font(.system(size: 12)).foregroundStyle(ink)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(height: 14)
            HStack(spacing: 6) {
                ForEach(Self.presets, id: \.self) { secs in pill(secs) }
            }
        }
        .padding(.top, 8)
        .padding(.horizontal, 6)
        .padding(.bottom, 2)
        .overlay(alignment: .top) { PaperRule() }
        .padding(.horizontal, 8)
    }

    private func pill(_ secs: Int) -> some View {
        Pill(title: formatShort(secs), selected: timer.lit(model.status?.stopIn) == secs, hovered: hover.id == "chip.\(secs)",
             spoken: "Stop after \(StatusCopy.spoken(secs))") {
            timer.choose(secs)
            model.stopJiggle(after: secs)
            A11y.announce("Stops in \(StatusCopy.spoken(secs))")
        }
        .onHover(perform: hover.track("chip.\(secs)"))
    }

    // MARK: menu rows

    private var footer: some View {
        VStack(spacing: 0) {
            // A break pauses Still Here, so it's offered only while it runs.
            if copy.active || copy.onBreak {
                PaperMenuRow(title: copy.onBreak ? "End coffee break" : "Coffee break (\(model.settings.coffeeBreak.minutes) min)",
                             shortcut: "⌘B", hovered: hover.id == "coffee") {
                    hover.id = nil
                    Motion.run { if copy.onBreak { model.endCoffeeBreak() } else { model.startCoffeeBreak() } }
                    A11y.announce(copy.onBreak ? "Break over" : "Coffee break. The pointer stays put.")
                }
                .onHover(perform: hover.track("coffee"))
                .keyboardShortcut("b", modifiers: .command)
            }
            PaperMenuRow(title: "Settings…", shortcut: "⌘,", hovered: hover.id == "settings") {
                hover.id = nil
                openSettings(.overview)
            }
            .onHover(perform: hover.track("settings"))
            .keyboardShortcut(",", modifiers: .command)
            PaperMenuRow(title: "Quit Still Here", shortcut: "⌘Q", hovered: hover.id == "quit") {
                NSApp.terminate(nil)
            }
            .onHover(perform: hover.track("quit"))
            .keyboardShortcut("q", modifiers: .command)
        }
        .padding(.horizontal, Metrics.menuInset)
    }
}
