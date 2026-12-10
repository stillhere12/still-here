import Foundation

/// One stretch away from the Mac while Still Here kept it awake: from the
/// last real input to the moment input came back, with every nudge in it.
public struct AwayStretch: Codable, Equatable, Sendable {
    /// The last real input before it.
    public var start: Date
    /// The newest nudge in it.
    public var lastNudge: Date
    /// When real input came back; nil while you are still away.
    public var end: Date?
    public var nudges: Int

    public init(start: Date, lastNudge: Date, end: Date? = nil, nudges: Int) {
        self.start = start
        self.lastNudge = lastNudge
        self.end = end
        self.nudges = nudges
    }

    public var isOpen: Bool { end == nil }
}

/// Today's stretches away and the nudges in them; the Overview draws the day
/// from it. It keeps one day and starts afresh on the next.
public struct DayLog: Codable, Equatable, Sendable {
    /// The start of the day it covers.
    public private(set) var day: Date?
    /// The first moment Still Here saw the day.
    public private(set) var firstSeen: Date?
    public private(set) var stretches: [AwayStretch] = []
    /// When today's coffee breaks began. A break pauses the nudges, so it
    /// leaves no strokes; a stretch away that took one in says so.
    public private(set) var breaks: [Date] = []

    /// Two nudges belong to one stretch when they measure the same last
    /// input, give or take this many seconds.
    static let sameStretch: TimeInterval = 30

    public init() {}

    /// A ready-made day, for samples and tests.
    public init(day: Date, firstSeen: Date, stretches: [AwayStretch], breaks: [Date] = []) {
        self.day = day
        self.firstSeen = firstSeen
        self.stretches = stretches
        self.breaks = breaks
    }

    private enum CodingKeys: String, CodingKey { case day, firstSeen, stretches, breaks }

    /// Reads logs saved before coffee breaks were kept, too.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        day = try c.decodeIfPresent(Date.self, forKey: .day)
        firstSeen = try c.decodeIfPresent(Date.self, forKey: .firstSeen)
        stretches = try c.decodeIfPresent([AwayStretch].self, forKey: .stretches) ?? []
        breaks = try c.decodeIfPresent([Date].self, forKey: .breaks) ?? []
    }

    /// Every nudge today.
    public var total: Int { stretches.reduce(0) { $0 + $1.nudges } }

    /// The stretch you are away in right now.
    public var current: AwayStretch? { stretches.last.flatMap { $0.isOpen ? $0 : nil } }

    /// Moves to `wall`'s day; a new day starts an empty log.
    public mutating func roll(to wall: Date, calendar: Calendar) {
        let today = calendar.startOfDay(for: wall)
        guard day != today else { return }
        day = today
        firstSeen = wall
        stretches = []
        breaks = []
    }

    /// A nudge at `wall`, `idleFor` seconds after the last real input.
    public mutating func nudged(at wall: Date, idleFor: Double, calendar: Calendar) {
        roll(to: wall, calendar: calendar)
        let start = wall.addingTimeInterval(-max(0, idleFor))
        if var open = stretches.last, open.isOpen {
            if abs(open.start.timeIntervalSince(start)) <= Self.sameStretch {
                open.nudges += 1
                open.lastNudge = wall
                stretches[stretches.count - 1] = open
                return
            }
            // Input came and went between two looks: that stretch ended
            // before this one began.
            open.end = max(open.lastNudge, min(start, wall))
            stretches[stretches.count - 1] = open
        }
        let from = max(start, day ?? start)
        stretches.append(AwayStretch(start: from, lastNudge: wall, nudges: 1))
    }

    /// A coffee break began at `wall`.
    public mutating func breakBegan(at wall: Date) {
        breaks.append(wall)
    }

    /// The stretch took in the start of a coffee break.
    public func hadBreak(_ s: AwayStretch) -> Bool {
        breaks.contains { $0 >= s.start && $0 <= (s.end ?? s.lastNudge) }
    }

    /// Real input came back at `wall`: the open stretch ends there.
    public mutating func cameBack(at wall: Date) {
        guard var open = stretches.last, open.isOpen else { return }
        open.end = max(open.lastNudge, wall)
        stretches[stretches.count - 1] = open
    }
}

extension WorkHours {
    /// When work starts on `date`'s day; nil on a day off or with no schedule.
    public func start(on date: Date, calendar: Calendar = .current) -> Date? {
        guard enabled else { return nil }
        let h = hours(forDay: Self.dayIndex(date, calendar))
        guard h.on, h.start < h.end else { return nil }
        return calendar.date(byAdding: .minute, value: h.start, to: calendar.startOfDay(for: date))
    }
}

/// One frame of the Overview's strip: the same wall, a different moment.
public struct StripFrame: Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case clockIn, away, now }

    public var kind: Kind
    /// The time box: "09:00", "15:31–now" while you are away, or the time
    /// now in the frame that ends the strip while you are at the Mac.
    public var time: String
    /// What the companion says.
    public var line: String?
    /// The typed line on the floor.
    public var caption: String?
    /// This frame is happening now: it moves, and its time box is inked.
    public var live: Bool
    /// Tally strokes already on the wall from earlier frames.
    public var marksBefore: Int
    /// Tally strokes on the wall in this frame.
    public var marks: Int
    /// When the frame happens, for the light on the paper.
    public var at: Date?

    public init(kind: Kind, time: String, line: String?, caption: String?, live: Bool,
                marksBefore: Int, marks: Int, at: Date?) {
        self.kind = kind
        self.time = time
        self.line = line
        self.caption = caption
        self.live = live
        self.marksBefore = marksBefore
        self.marks = marks
        self.at = at
    }
}

/// Lays out the day as frames: clocking in, the latest stretches away with
/// the tally of nudges growing from frame to frame, and the present. While
/// you are away the open stretch is the present; at the Mac a last frame
/// shows the whole wall so far. No empty frames: a short day has fewer.
public enum StripPlan {
    /// When the day began: the schedule's start, else the first moment
    /// Still Here saw the day, else now.
    public static func clockIn(day: DayLog, workHours: WorkHours, now: Date, calendar: Calendar) -> Date {
        if let start = workHours.start(on: now, calendar: calendar), start <= now { return start }
        return day.firstSeen ?? now
    }

    public static func frames(day: DayLog, clockIn: Date, now: Date, slots: Int, active: Bool, onBreak: Bool = false,
                              dayOff: Bool = false, calendar: Calendar) -> [StripFrame] {
        guard slots > 0 else { return [] }
        var out = [StripFrame(kind: .clockIn, time: clock(clockIn, calendar), line: dayOff ? "Day off." : "Clocked in.",
                              caption: "No nudges yet", live: false, marksBefore: 0, marks: 0, at: clockIn)]
        let all = day.stretches
        let endsAtTheMac = day.current == nil && slots > 1
        let shown = max(0, min(all.count, slots - 1 - (endsAtTheMac ? 1 : 0)))
        let first = all.count - shown
        var before = all.prefix(first).reduce(0) { $0 + $1.nudges }
        for (offset, s) in all.suffix(shown).enumerated() {
            let index = first + offset
            let start = clock(s.start, calendar)
            let caption = s.isOpen ? "+\(s.nudges) so far, \(day.total) today"
                                   : "+\(s.nudges) \(s.nudges == 1 ? "nudge" : "nudges")"
            out.append(StripFrame(kind: .away, time: s.isOpen ? "\(start)–now" : start,
                                  line: line(for: s, index: index, coffee: day.hadBreak(s), calendar: calendar), caption: caption,
                                  live: s.isOpen, marksBefore: before, marks: before + s.nudges, at: s.start))
            before += s.nudges
        }
        if endsAtTheMac {
            let total = day.total
            let line = onBreak ? "Coffee break." : !active ? "Off the clock." : all.isEmpty ? "All quiet so far." : "Welcome back."
            let caption = total == 0 ? "No nudges today" : "\(total) \(total == 1 ? "nudge" : "nudges") today"
            out.append(StripFrame(kind: .now, time: clock(now, calendar), line: line, caption: caption, live: true,
                                  marksBefore: total, marks: total, at: now))
        }
        return out
    }

    /// The companion's line for a stretch: a coffee break, a long lunch,
    /// the first time out, the one under way, or one of a few asides.
    static func line(for s: AwayStretch, index: Int, coffee: Bool = false, calendar: Calendar) -> String {
        if coffee { return "Coffee, I hope." }
        let c = calendar.dateComponents([.hour, .minute], from: s.start)
        let minute = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        let length = (s.end ?? s.lastNudge).timeIntervalSince(s.start)
        if (11 * 60 + 30)...(14 * 60) ~= minute, length >= 40 * 60 { return "Long lunch." }
        if index == 0 { return "Out? I’ll keep count." }
        if s.isOpen { return "Here we go again." }
        return ["Back soon, surely.", "Another one.", "Still counting."][index % 3]
    }

    static func clock(_ d: Date, _ cal: Calendar) -> String {
        let c = cal.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}

/// The season the strip dresses for.
public enum Season: String, CaseIterable, Sendable {
    case winter, spring, summer, autumn

    /// By month, turned around south of the equator.
    public static func at(_ date: Date, calendar: Calendar, southern: Bool = false) -> Season {
        let month = calendar.component(.month, from: date)
        let north: Season
        switch month {
        case 3...5: north = .spring
        case 6...8: north = .summer
        case 9...11: north = .autumn
        default: north = .winter
        }
        guard southern else { return north }
        switch north {
        case .winter: return .summer
        case .spring: return .autumn
        case .summer: return .winter
        case .autumn: return .spring
        }
    }
}
