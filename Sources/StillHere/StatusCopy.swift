import Foundation
@preconcurrency import StillHereCore

/// Words for the current state, shared by the menu bar panel and Settings.
struct StatusCopy {
    var status: StatusInfo?
    var settings: Settings

    var active: Bool { status?.jiggle ?? false }
    /// A coffee break is under way.
    var onBreak: Bool { status?.breakEndsIn != nil }

    var title: String {
        guard let s = status else { return "Starting…" }
        if s.breakEndsIn != nil { return "On a coffee break" }
        if s.jiggle { return "Keeping your Mac awake" }
        if settings.jiggle, let next = s.nextStartText { return "Paused until \(Self.dayTime(next))" }
        return "Your Mac can sleep"
    }

    /// Two or three words for small places, like the sidebar.
    var short: String {
        guard let s = status else { return "Starting…" }
        if s.breakEndsIn != nil { return "On a break" }
        if s.jiggle { return "On duty" }
        if settings.jiggle, s.nextStartText != nil { return "Out of office" }
        return "Off duty"
    }

    /// A rotating aside for small print, like a loading-screen message (see
    /// Quips). It changes every two minutes, and `offset` moves it along,
    /// for example once per opening of the panel.
    func quip(at date: Date = Date(), offset: Int = 0) -> String? {
        Quips.line(for: status, settings: settings,
                   weekday: Calendar.current.component(.weekday, from: date),
                   seed: Int(date.timeIntervalSince1970 / 120) + offset)
    }

    var detail: String {
        guard let s = status else { return "" }
        if let left = s.breakEndsIn { return "Resumes at \(Self.clock(at: left))" }
        if s.jiggle, let stop = s.stopIn, stop < (s.workEndsIn ?? .infinity) { return "Stops in \(formatLeft(Int(stop)))" }
        if s.jiggle, let end = s.workEndsIn { return "Work ends in \(formatLeft(Int(end)))" }
        if s.jiggle { return "Until you turn it off" }
        if settings.jiggle, s.nextStartText != nil { return "Resumes when your workday starts" }
        return "Start whenever duty calls"
    }

    var presence: String {
        guard let s = status else { return "…" }
        return s.away ? "Away for \(formatLeft(Int(s.idleFor)))" : "At your desk"
    }

    var presenceSymbol: String {
        status?.away == true ? "figure.walk" : "person.fill"
    }

    var symbol: String { active ? "bolt.fill" : "moon.zzz.fill" }

    /// Share of today's work hours already behind us, with the day's bounds.
    var workday: (progress: Double, start: String, end: String)? {
        let wh = settings.workHours
        guard wh.enabled, let left = status?.workEndsIn else { return nil }
        let today = wh.hours(forDay: (Calendar.current.component(.weekday, from: Date()) + 5) % 7)
        let total = Double((today.end - today.start) * 60)
        guard total > 0 else { return nil }
        return (min(1, max(0, 1 - left / total)), Self.clock(today.start), Self.clock(today.end))
    }

    /// "mon 10:00" → "Mon 10:00".
    static func dayTime(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

    static func clock(_ minutes: Int) -> String { String(format: "%02d:%02d", minutes / 60 % 24, minutes % 60) }

    /// The time on the clock `seconds` from `now`, like "11:15".
    static func clock(at seconds: Double, from now: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: now.addingTimeInterval(seconds))
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    /// "1 hour, 30 minutes": a duration spelled out for VoiceOver, where
    /// the screen shows "1 h 30 min".
    static func spoken(_ secs: Int) -> String {
        let f = DateComponentsFormatter()
        f.unitsStyle = .full
        f.zeroFormattingBehavior = .dropAll
        let units: NSCalendar.Unit = secs >= 3600 ? [.hour, .minute] : (secs >= 60 ? [.minute, .second] : [.second])
        f.allowedUnits = units
        return f.string(from: TimeInterval(secs)) ?? formatShort(secs)
    }
}
