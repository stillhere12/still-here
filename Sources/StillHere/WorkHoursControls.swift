import AppKit
@preconcurrency import StillHereCore
import SwiftUI

// The Schedule page's own controls: the day boxes, the typed From and To
// times, and the week grid that shows the hours of each day.

enum Weekdays {
    static let letters = ["M", "T", "W", "T", "F", "S", "S"]
    static let short = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    static let names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
}

/// Minutes from midnight: the steps the timeline snaps to and the limits
/// it keeps. A day may not end before it starts.
enum WorkdayMath {
    static let day = 24 * 60
    /// Dragging snaps to 5 minutes.
    static let step = 5
    /// Arrow keys and VoiceOver move a knob to the next quarter hour.
    static let keyStep = 15
    /// The shortest workday the timeline allows.
    static let shortest = 15
    /// The last time a day can end; midnight itself would read as 00:00.
    static let latestEnd = day - step

    static func snap(_ minutes: Double) -> Int {
        Int((minutes / Double(step)).rounded()) * step
    }

    static func clampStart(_ minutes: Int, end: Int) -> Int {
        min(max(minutes, 0), max(0, end - shortest))
    }

    static func clampEnd(_ minutes: Int, start: Int) -> Int {
        max(min(minutes, latestEnd), min(latestEnd, start + shortest))
    }

    /// The next quarter hour up or down from `minutes`.
    static func quarter(from minutes: Int, up: Bool) -> Int {
        up ? (minutes / keyStep + 1) * keyStep : ((minutes + keyStep - 1) / keyStep - 1) * keyStep
    }
}

// MARK: - Day boxes

/// The days of the week as a row of boxes, the way a form asks for them:
/// a day that is on is filled with ink, the others are outlined.
struct WeekdayPicker: View {
    @Binding var days: [DayHours]
    @ObservedObject var hover = HoverState.settings
    @Environment(\.ink) private var ink
    @Environment(\.paper) private var paper

    init(days: Binding<[DayHours]>) {
        _days = days
    }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { i in dayButton(i) }
        }
    }

    private func isOn(_ i: Int) -> Bool { i >= 0 && i < days.count && days[i].on }

    private func dayButton(_ i: Int) -> some View {
        let on = isOn(i)
        let hovered = hover.id == "day.\(i)"
        return Button {
            Motion.run(Motion.snappy) { days[i].on.toggle() }
        } label: {
            Text(Weekdays.short[i])
                .font(Typeface.printed(12))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(on ? paper : ink)
                .frame(width: 44, height: 40)
                .background(Rectangle().fill(on ? ink : (hovered ? ink.opacity(0.1) : Color.clear)))
                .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
                .animation(Motion.quick, value: hovered)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .onHover(perform: hover.track("day.\(i)"))
        .contentShape(.focusEffect, Rectangle())
        .accessibilityLabel(Weekdays.names[i])
        .accessibilityValue(on ? "on" : "off")
        .help(Weekdays.names[i])
    }
}

// MARK: - Typed times

/// Which time chip is being typed into, so its capsule can show the
/// keyboard focus ring (the AppKit field inside draws none of its own).
final class FieldFocus: ObservableObject {
    static let shared = FieldFocus()
    @Published private(set) var id: String?

    /// AppKit reports focus changes while it handles events; the change is
    /// published on the next turn, outside any view update.
    func set(_ id: String, focused: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if focused {
                if self.id != id { self.id = id }
            } else if self.id == id {
                self.id = nil
            }
        }
    }

    func clear() {
        if id != nil { id = nil }
    }
}

/// A time of day typed on a rule, with a printed label in front: "FROM
/// 10:00". Click the hours or the minutes and type, or use the arrow keys;
/// Tab moves on. The rule turns dashed when the day ends before it starts.
struct TimeChip: View {
    var prefix: String
    var label: String
    @Binding var minutes: Int
    var invalid = false
    @ObservedObject var focus = FieldFocus.shared
    @Environment(\.ink) private var ink

    var body: some View {
        HStack(spacing: 6) {
            PrintedLabel(text: prefix, size: 11)
            ClockField(label: label, minutes: $minutes, shown: minutes)
        }
        .padding(.horizontal, 4)
        .frame(height: 28)
        .background(focus.id == label ? ink.opacity(0.08) : Color.clear)
        .overlay(alignment: .bottom) {
            GeometryReader { g in
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 0.75))
                    p.addLine(to: CGPoint(x: g.size.width, y: 0.75))
                }
                .stroke(ink, style: StrokeStyle(lineWidth: focus.id == label ? 2 : 1.5, dash: invalid ? [3, 2] : []))
            }
            .frame(height: 2)
        }
        .help("Click the hours or minutes and type, or use the arrow keys.")
    }
}

/// From and To for one day: "FROM 10:00   TO 18:00".
struct TimeRange: View {
    /// "Workday" or a day's name; VoiceOver hears "Monday starts".
    var name: String
    @Binding var start: Int
    @Binding var end: Int

    var body: some View {
        let invalid = start >= end
        HStack(spacing: 12) {
            TimeChip(prefix: "From", label: "\(name) starts", minutes: $start, invalid: invalid)
            TimeChip(prefix: "To", label: "\(name) ends", minutes: $end, invalid: invalid)
        }
    }
}

/// A borderless AppKit date picker showing hours and minutes, with no
/// stepper and no bezel, in a rounded font with even-width digits.
struct ClockField: NSViewRepresentable {
    var label: String
    @Binding var minutes: Int
    /// What to show: `minutes`, or a preview while a knob is dragged.
    var shown: Int

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> ClockPicker {
        let picker = ClockPicker()
        picker.datePickerStyle = .textField
        picker.datePickerElements = .hourMinute
        picker.datePickerMode = .single
        picker.isBezeled = false
        picker.isBordered = false
        picker.drawsBackground = false
        picker.backgroundColor = .clear
        picker.textColor = Paper.typedNS
        picker.font = Self.font
        picker.focusRingType = .none
        picker.dateValue = Self.date(shown)
        picker.target = context.coordinator
        picker.action = #selector(Coordinator.changed(_:))
        picker.focusName = label
        picker.setAccessibilityLabel(label)
        picker.setContentHuggingPriority(.required, for: .horizontal)
        picker.setContentCompressionResistancePriority(.required, for: .horizontal)
        return picker
    }

    func updateNSView(_ picker: ClockPicker, context: Context) {
        context.coordinator.field = self
        if picker.focusName != label {
            picker.focusName = label
            picker.setAccessibilityLabel(label)
        }
        if Self.minutes(of: picker.dateValue) != shown % WorkdayMath.day {
            picker.dateValue = Self.date(shown)
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView picker: ClockPicker, context: Context) -> CGSize? {
        let size = picker.intrinsicContentSize
        guard size.width > 0, size.height > 0 else { return nil }
        return CGSize(width: ceil(size.width), height: ceil(size.height))
    }

    final class Coordinator: NSObject {
        var field: ClockField

        init(_ field: ClockField) { self.field = field }

        @objc func changed(_ sender: NSDatePicker) {
            let value = ClockField.minutes(of: sender.dateValue)
            if value != field.minutes { field.minutes = value }
        }
    }

    /// Typed, like every value the app fills in.
    static var font: NSFont { Typeface.typedNS(15) }

    /// A fixed winter day, so no daylight saving change shifts the clock.
    static func date(_ minutes: Int) -> Date {
        let m = (minutes % WorkdayMath.day + WorkdayMath.day) % WorkdayMath.day
        let calendar = Calendar.current
        let day = calendar.date(from: DateComponents(year: 2001, month: 1, day: 1)) ?? Date(timeIntervalSinceReferenceDate: 0)
        return calendar.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day) ?? day
    }

    static func minutes(of date: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}

/// Tells `FieldFocus` when it starts and stops taking typing.
final class ClockPicker: NSDatePicker {
    var focusName = ""

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted { FieldFocus.shared.set(focusName, focused: true) }
        return accepted
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned { FieldFocus.shared.set(focusName, focused: false) }
        return resigned
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { FieldFocus.shared.set(focusName, focused: false) }
    }
}

// MARK: - Week grid

/// The week as seven rows on a 24-hour scale, the way a time card shows it:
/// the work hours as ink bars, a day that ends before it starts as a dashed
/// box, "off" on days without work, today's name underlined and now as a
/// hairline across today.
struct WeekGrid: View {
    var hours: WorkHours
    /// Monday is 0.
    var today: Int
    /// Minutes since midnight.
    var now: Int
    @Environment(\.ink) private var ink

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(0..<7, id: \.self) { i in row(i) }
            HStack(spacing: 10) {
                Color.clear.frame(width: 34, height: 1)
                GeometryReader { g in
                    ForEach([0, 6, 12, 18, 24], id: \.self) { t in
                        Text(String(format: "%02d", t))
                            .position(x: g.size.width * CGFloat(t) / 24, y: 7)
                    }
                }
                .frame(height: 14)
            }
            .font(Typeface.typed(11))
            .foregroundStyle(Paper.secondary)
            .padding(.top, 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("This week")
        .accessibilityValue(summary)
    }

    private func day(_ i: Int) -> DayHours? {
        guard hours.enabled, i < hours.days.count else { return nil }
        let d = hours.hours(forDay: i)
        return d.on ? d : nil
    }

    private func row(_ i: Int) -> some View {
        HStack(spacing: 10) {
            Text(Weekdays.short[i])
                .font(Typeface.printed(11))
                .tracking(1.1)
                .textCase(.uppercase)
                .foregroundStyle(ink)
                .underline(i == today)
                .frame(width: 34, alignment: .leading)
            GeometryReader { g in
                let w = g.size.width
                ZStack(alignment: .topLeading) {
                    // An hour line every hour, stronger every six.
                    Path { p in
                        for h in 0...24 {
                            let x = (w * CGFloat(h) / 24).rounded() + 0.5
                            p.move(to: CGPoint(x: x, y: 0))
                            p.addLine(to: CGPoint(x: x, y: g.size.height))
                        }
                    }
                    .stroke(ink.opacity(0.16), lineWidth: 1)
                    if let d = day(i) {
                        if d.end > d.start {
                            Rectangle()
                                .fill(ink)
                                .frame(width: w * CGFloat(d.end - d.start) / 1440, height: g.size.height - 10)
                                .offset(x: w * CGFloat(d.start) / 1440, y: 5)
                        } else {
                            Rectangle()
                                .strokeBorder(ink, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                                .frame(width: max(6, w * CGFloat(d.start - d.end) / 1440), height: g.size.height - 10)
                                .offset(x: w * CGFloat(d.end) / 1440, y: 5)
                        }
                    } else {
                        Text("off")
                            .font(Typeface.typed(11))
                            .foregroundStyle(Paper.secondary)
                            .offset(x: 4, y: 6)
                    }
                    if i == today {
                        Rectangle()
                            .fill(Paper.typed)
                            .frame(width: 1.5, height: g.size.height)
                            .offset(x: w * CGFloat(now) / 1440)
                    }
                }
            }
            .frame(height: 28)
            .overlay(alignment: .bottom) { PaperRule() }
        }
    }

    private var summary: String {
        (0..<7).map { i in
            guard let d = day(i) else { return "\(Weekdays.names[i]) off" }
            return "\(Weekdays.names[i]) \(StatusCopy.clock(d.start)) to \(StatusCopy.clock(d.end))"
        }.joined(separator: ", ")
    }
}

// MARK: - Hours

/// The hours when they're the same every day: From and To on one row.
struct HoursEditor: View {
    @Binding var start: Int
    @Binding var end: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TimeRange(name: "Workday", start: $start, end: $end)
            if start >= end {
                PrintedError(text: "Ends before it starts, so it never runs.")
            }
        }
    }
}
