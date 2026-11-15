import Foundation

public enum CursorPattern: String, Codable, CaseIterable, Sendable {
    case nudge, circle, star
}

/// When new Teams messages go to Telegram.
public enum NotifyWhen: String, Codable, CaseIterable, Sendable {
    case away
    case notInTeams = "not_in_teams"
    case always
}

public enum IconStyle: String, Codable, CaseIterable, Sendable {
    case cat, ghost, frog, bunny, owl, sprout, dot
}

public enum AccentColor: String, Codable, CaseIterable, Sendable {
    case blue, lilac, sage, peach

    /// sRGB components.
    public var rgb: (Double, Double, Double) {
        switch self {
        case .blue: return (0.486, 0.576, 0.890)
        case .lilac: return (0.604, 0.561, 0.878)
        case .sage: return (0.498, 0.702, 0.651)
        case .peach: return (0.910, 0.604, 0.490)
        }
    }
}

/// Hours of one weekday, minutes from midnight; `end` is exclusive.
public struct DayHours: Codable, Equatable, Sendable {
    public var on: Bool
    public var start: Int
    public var end: Int

    public init(on: Bool, start: Int, end: Int) {
        self.on = on
        self.start = start
        self.end = end
    }
}

public struct WorkHours: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var sameEveryDay: Bool
    /// Monday first, seven entries.
    public var days: [DayHours]

    public static let weekdayNames = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]

    public init(enabled: Bool = true, sameEveryDay: Bool = true, days: [DayHours]? = nil) {
        self.enabled = enabled
        self.sameEveryDay = sameEveryDay
        self.days = days ?? (0..<7).map { DayHours(on: $0 < 5, start: 9 * 60, end: 18 * 60) }
    }

    enum CodingKeys: String, CodingKey { case enabled, sameEveryDay, days }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = WorkHours()
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? d.enabled
        sameEveryDay = try c.decodeIfPresent(Bool.self, forKey: .sameEveryDay) ?? d.sameEveryDay
        let decoded = try c.decodeIfPresent([DayHours].self, forKey: .days)
        days = decoded?.count == 7 ? decoded! : d.days
    }
}

public struct Settings: Codable, Equatable, Sendable {
    public var jiggle = true
    public var intervalSecs = 60
    public var moveCursor = false
    public var pattern = CursorPattern.nudge
    public var notify = true
    public var notifyWhen = NotifyWhen.notInTeams
    public var awayMinutes = 3
    public var showText = true
    public var onlyDuringWork = true
    public var workHours = WorkHours()
    public var icon = IconStyle.cat
    public var accent = AccentColor.blue
    public var launchAtLogin = true

    public init() {}

    enum CodingKeys: String, CodingKey {
        case jiggle, intervalSecs, moveCursor, pattern, notify, notifyWhen, awayMinutes, showText, onlyDuringWork, workHours, icon, accent, launchAtLogin
    }

    /// Missing or unknown values fall back to the defaults.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ fallback: T) -> T { ((try? c.decodeIfPresent(T.self, forKey: k)) ?? nil) ?? fallback }
        let d = Settings()
        jiggle = v(.jiggle, d.jiggle)
        intervalSecs = v(.intervalSecs, d.intervalSecs)
        moveCursor = v(.moveCursor, d.moveCursor)
        pattern = v(.pattern, d.pattern)
        notify = v(.notify, d.notify)
        notifyWhen = v(.notifyWhen, d.notifyWhen)
        awayMinutes = v(.awayMinutes, d.awayMinutes)
        showText = v(.showText, d.showText)
        onlyDuringWork = v(.onlyDuringWork, d.onlyDuringWork)
        workHours = v(.workHours, d.workHours)
        icon = v(.icon, d.icon)
        accent = v(.accent, d.accent)
        launchAtLogin = v(.launchAtLogin, d.launchAtLogin)
    }

    public static func load(from url: URL) -> Settings {
        guard let data = try? Data(contentsOf: url) else { return Settings() }
        let dec = JSONDecoder()
        dec.keyDecodingStrategy = .convertFromSnakeCase
        return (try? dec.decode(Settings.self, from: data)) ?? Settings()
    }

    /// Atomic write.
    public func save(to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.keyEncodingStrategy = .convertToSnakeCase
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(self).write(to: url, options: .atomic)
    }
}

/// `~/Library/Application Support/Still Here`.
public func appSupportDir() -> URL {
    FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Still Here")
}
