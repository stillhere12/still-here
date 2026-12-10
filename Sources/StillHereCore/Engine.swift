import CoreGraphics
import Foundation

/// Everything the engine needs from the Mac; tests pass a fake.
public protocol SystemPort: AnyObject {
    func sample() -> InputSample
    func postMouseMoved()
    func trace(_ points: [CGPoint])
    func teamsFront() -> Bool
    func scanTeams() -> TeamsScan
    /// Monotonic seconds.
    var now: Double { get }
    var wall: Date { get }
    var calendar: Calendar { get }
}

/// What goes to Telegram.
public enum Outgoing: Equatable, Sendable {
    case text(String)
    case animation(gif: Data, caption: String)
}

public struct RecentItem: Equatable, Sendable {
    public var time: String
    public var head: String
    public var text: String

    public init(time: String, head: String, text: String) {
        self.time = time
        self.head = head
        self.text = text
    }
}

/// One step of the app: presence, work hours, jiggle, Teams, notifications.
public final class Engine {
    public let runtime: Runtime
    public private(set) var presence = PresenceState(away: false, idleFor: 0)
    public private(set) var locked = false
    public private(set) var working = true
    public private(set) var recent: [RecentItem] = []
    public private(set) var lastJiggle: Date?
    /// Today's stretches away and the nudges in them, for the Overview.
    public private(set) var day = DayLog()
    /// The idle time at the last tick, to notice input coming back.
    private var lastIdle: Double = 0
    /// Jiggling is held (stop timer fired) until this moment.
    public private(set) var heldUntil: Date?
    /// Started by hand outside work hours: jiggle until this moment.
    public private(set) var overrideUntil: Date?
    /// A coffee break: Still Here pauses until this moment, so the pointer
    /// stays put, then picks up again on its own.
    public private(set) var breakUntil: Date?
    /// How many scheduled breaks have begun, so the app can announce each.
    public private(set) var breaksBegun = 0
    /// The scheduled break that last began, so each begins once, and one
    /// ended early stays ended.
    private var lastBreakStart: Date?

    let core: Core
    /// Teams reading and Telegram texts; see `Features.messaging`.
    public let messaging: Bool
    let detector = Presence(awayAfter: 180)
    private var wasWorking: Bool?
    private var ignoreCursorUntil: Double?
    static let patternRadius: CGFloat = 10
    static let recentLimit = 5

    public init(settings: Settings, meName: String?, messaging: Bool = true) {
        runtime = Runtime(settings: settings)
        core = Core(meName: meName)
        self.messaging = messaging
    }

    public var settings: Settings { runtime.settings }
    public var teamsStatus: TeamsStatus { core.teamsStatus }

    /// Jiggling right now: master switch, work hours and stop-timer hold,
    /// and never during a coffee break.
    public func jiggleActive(at wall: Date, calendar: Calendar) -> Bool {
        if onBreak(at: wall) { return false }
        let s = runtime.settings
        let inHours = !s.workHours.enabled || s.workHours.isWorking(at: wall, calendar: calendar)
        let held = heldUntil.map { wall < $0 } ?? false
        let forced = overrideUntil.map { wall < $0 } ?? false
        return s.jiggle && (inHours || forced) && !held
    }

    /// "start jiggle" from the menu: works right now, whatever the schedule.
    public func startJiggle(wall: Date, calendar: Calendar) {
        let wh = runtime.settings.workHours
        runtime.settings.jiggle = true
        heldUntil = nil
        breakUntil = nil
        overrideUntil = wh.enabled && !wh.isWorking(at: wall, calendar: calendar) ? wh.nextStart(after: wall, calendar: calendar) : nil
    }

    /// A coffee break is under way.
    public func onBreak(at wall: Date) -> Bool { breakUntil.map { wall < $0 } ?? false }

    /// "Coffee break" from the menu: a pause for the break's length from
    /// now; the pointer stays put until it ends.
    public func startCoffeeBreak(wall: Date) {
        breakUntil = wall.addingTimeInterval(Double(runtime.settings.coffeeBreak.minutes * 60))
        day.breakBegan(at: wall)
    }

    /// Back early.
    public func endCoffeeBreak() { breakUntil = nil }

    /// The start of the scheduled break `wall` falls in, if that break
    /// should run: breaks on schedule, Still Here on and not stopped for
    /// the day, and the break starting inside the work hours.
    func dueBreak(at wall: Date, calendar: Calendar) -> Date? {
        let s = runtime.settings, cb = s.coffeeBreak
        guard cb.scheduled, s.jiggle, heldUntil == nil else { return nil }
        let day = calendar.startOfDay(for: wall)
        for t in CoffeeBreak.tidy(cb.times) {
            guard let start = calendar.date(byAdding: .minute, value: t, to: day) else { continue }
            let end = start.addingTimeInterval(Double(cb.minutes * 60))
            if start <= wall, wall < end, s.workHours.isWorking(at: start, calendar: calendar) { return start }
        }
        return nil
    }

    /// "stop jiggle" from the menu: rests until the next work start, and
    /// ends a coffee break.
    public func stopJiggle(wall: Date, calendar: Calendar) {
        let wh = runtime.settings.workHours
        overrideUntil = nil
        breakUntil = nil
        runtime.jiggler.stopAt = nil
        if wh.enabled, let next = wh.nextStart(after: wall, calendar: calendar) {
            heldUntil = next
        } else {
            runtime.settings.jiggle = false
        }
    }

    public func tick(_ sys: SystemPort) -> [Outgoing] {
        var out: [Outgoing] = []
        let s = runtime.settings
        let wall = sys.wall, now = sys.now, cal = sys.calendar

        let sample = sys.sample()
        detector.awayAfter = Double(s.awayMinutes * 60)
        presence = detector.update(sample, now: now, ignoreCursorUntil: ignoreCursorUntil)
        locked = sample.locked
        day.roll(to: wall, calendar: cal)
        if presence.idleFor + 1 < lastIdle { day.cameBack(at: wall.addingTimeInterval(-presence.idleFor)) }
        lastIdle = presence.idleFor

        working = s.workHours.isWorking(at: wall, calendar: cal)
        if s.workHours.enabled, wasWorking == true, !working, s.notify {
            out.append(GIF.make(s.icon.sprite(active: false)).map { .animation(gif: $0, caption: Copy.endOfDay) } ?? .text(Copy.endOfDay))
        }
        wasWorking = working
        if let h = heldUntil, wall >= h { heldUntil = nil }
        if let o = overrideUntil, wall >= o { overrideUntil = nil }
        if let b = breakUntil, wall >= b { breakUntil = nil }
        if breakUntil == nil, let start = dueBreak(at: wall, calendar: cal), start != lastBreakStart {
            lastBreakStart = start
            breakUntil = start.addingTimeInterval(Double(s.coffeeBreak.minutes * 60))
            breaksBegun += 1
            day.breakBegan(at: start)
        }

        let cfg = JiggleConfig(enabled: jiggleActive(at: wall, calendar: cal), interval: Double(s.intervalSecs), moveCursor: s.moveCursor)
        switch runtime.jiggler.decide(cfg, wall: wall, now: now, realIdle: presence.idleFor, locked: locked) {
        case .post:
            sys.postMouseMoved()
            lastJiggle = wall
            day.nudged(at: wall, idleFor: presence.idleFor, calendar: cal)
        case .postAndMove:
            let pts = cursorPath(s.pattern, from: sample.cursor, radius: Self.patternRadius)
            ignoreCursorUntil = now + Double(pts.count) * patternStepInterval + 1
            sys.trace(pts)
            lastJiggle = wall
            day.nudged(at: wall, idleFor: presence.idleFor, calendar: cal)
        case .stopTimerFired:
            if s.workHours.enabled, let next = s.workHours.nextStart(after: wall, calendar: cal) {
                heldUntil = next
            } else {
                runtime.settings.jiggle = false
            }
            out.append(.text(Copy.stopTimerFired))
        case .none:
            break
        }

        guard messaging else { return [] }
        let ctx = Ctx(away: presence.away, teamsFront: sys.teamsFront(), working: !s.workHours.enabled || working)
        let ncfg = NotifyConfig(notify: s.notify, when: s.notifyWhen, paused: runtime.paused, showText: s.showText, onlyDuringWork: s.onlyDuringWork)
        let texts = core.onScan(sys.scanTeams(), ctx: ctx, cfg: ncfg, now: now)
        let time = Self.clock(wall, cal)
        for t in texts where t.hasPrefix("▚ ") {
            let body = t.dropFirst(2)
            let (head, text): (Substring, Substring)
            if let nl = body.firstIndex(of: "\n") {
                (head, text) = (body[..<nl], body[body.index(after: nl)...])
            } else if let r = body.range(of: ": ") {
                (head, text) = (body[..<r.lowerBound], body[r.upperBound...])
            } else {
                (head, text) = (body, "")
            }
            recent.insert(RecentItem(time: time, head: String(head).trimmingCharacters(in: CharacterSet(charactersIn: ":")), text: String(text)), at: 0)
        }
        if recent.count > Self.recentLimit { recent.removeLast(recent.count - Self.recentLimit) }
        out += texts.map { .text($0) }
        return out
    }

    /// Picks up today's log, saved before a relaunch.
    public func restoreDay(_ log: DayLog) { day = log }

    static func clock(_ d: Date, _ cal: Calendar) -> String {
        let c = cal.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    /// Status for the menu and `/status`.
    public func status(wall: Date, calendar: Calendar) -> StatusInfo {
        let s = runtime.settings
        let stopIn = runtime.jiggler.stopAt.map { max(0, $0.timeIntervalSince(wall)) }
        let workEnds = s.workHours.endOfWork(after: wall, calendar: calendar).map { $0.timeIntervalSince(wall) }
        var nextText: String?
        if workEnds == nil, let next = s.workHours.nextStart(after: wall, calendar: calendar) {
            let day = WorkHours.weekdayNames[WorkHours.dayIndex(next, calendar)]
            nextText = "\(day) \(Self.clock(next, calendar))"
        }
        return StatusInfo(away: presence.away, idleFor: presence.idleFor, teams: core.teamsStatus,
                          jiggle: jiggleActive(at: wall, calendar: calendar), stopIn: stopIn,
                          workEndsIn: workEnds, nextStartText: nextText, notify: s.notify, paused: runtime.paused,
                          breakEndsIn: breakUntil.flatMap { $0 > wall ? $0.timeIntervalSince(wall) : nil })
    }
}
