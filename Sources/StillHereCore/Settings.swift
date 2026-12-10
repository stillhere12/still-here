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

/// The menu bar mascot. Saved by raw value, so new cases can join anywhere;
/// UI code lists `allCases` and never switches over them exhaustively.
public enum IconStyle: String, Codable, CaseIterable, Sendable {
    case cat, ghost, frog, bunny, owl, duck, hamster, sprout, palm, mug, dot

    /// The name people see, such as "Cat" or "Palm".
    public var title: String {
        switch self {
        case .cat: return "Cat"
        case .ghost: return "Ghost"
        case .frog: return "Frog"
        case .bunny: return "Bunny"
        case .owl: return "Owl"
        case .duck: return "Duck"
        case .hamster: return "Hamster"
        case .sprout: return "Sprout"
        case .palm: return "Palm"
        case .mug: return "Mug"
        case .dot: return "Dot"
        }
    }
}

/// The ink every label, rule, pill and switch is printed in. The raw values
/// are the old accent names, so saved settings still load: `peach` is now
/// the red ink, `lilac` violet, `sage` green and `graphite` black.
public enum AccentColor: String, Codable, CaseIterable, Sendable {
    case blue, lilac, sage, peach, graphite

    /// sRGB components of the print ink. Each keeps 5.6:1 or more on the
    /// pink paper, the lightest-contrast of the three.
    public var rgb: (Double, Double, Double) {
        switch self {
        case .peach: return (138 / 255.0, 28 / 255.0, 50 / 255.0)     // #8A1C32 red
        case .blue: return (31 / 255.0, 69 / 255.0, 168 / 255.0)      // #1F45A8 blue
        case .lilac: return (88 / 255.0, 59 / 255.0, 160 / 255.0)     // #583BA0 violet
        case .sage: return (20 / 255.0, 87 / 255.0, 63 / 255.0)       // #14573F green
        case .graphite: return (38 / 255.0, 38 / 255.0, 43 / 255.0)   // #26262B black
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
    public var accent = AccentColor.peach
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
