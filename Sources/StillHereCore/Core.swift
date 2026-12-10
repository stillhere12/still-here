import Foundation

public enum TeamsStatus: Equatable, Sendable {
    case readable, noAccess, notRunning
}

/// What the user is doing right now.
public struct Ctx: Equatable, Sendable {
    public var away: Bool
    public var teamsFront: Bool
    public var working: Bool

    public init(away: Bool, teamsFront: Bool, working: Bool) {
        self.away = away
        self.teamsFront = teamsFront
        self.working = working
    }
}

public struct NotifyConfig: Equatable, Sendable {
    public var notify: Bool
    public var when: NotifyWhen
    public var paused: Bool
    public var showText: Bool
    public var onlyDuringWork: Bool

    public init(notify: Bool, when: NotifyWhen, paused: Bool, showText: Bool, onlyDuringWork: Bool) {
        self.notify = notify
        self.when = when
        self.paused = paused
        self.showText = showText
        self.onlyDuringWork = onlyDuringWork
    }

    func canSend(_ ctx: Ctx) -> Bool {
        notify && !paused && (!onlyDuringWork || ctx.working)
    }

    func allowsMessage(_ ctx: Ctx) -> Bool {
        guard canSend(ctx) else { return false }
        switch when {
        case .away: return ctx.away
        case .notInTeams: return ctx.away || !ctx.teamsFront
        case .always: return true
        }
    }
}

/// Notification gating and Teams availability notices.
public final class Core {
    private let tracker: Tracker
    private var status: TeamsStatus?
    private var noAccessSince: Double?
    private var noticeSent = false
    static let noAccessGrace: Double = 30

    public init(meName: String?) { tracker = Tracker(meName: meName) }

    public var teamsStatus: TeamsStatus { status ?? .notRunning }

    /// Ready-to-send texts. Messages that `cfg` holds back are still recorded
    /// and never sent later.
    public func onScan(_ scan: TeamsScan, ctx: Ctx, cfg: NotifyConfig, now: Double) -> [String] {
        switch scan {
        case .rows(let rows):
            if status != .readable { tracker.rebaseline() }
            status = .readable
            noAccessSince = nil
            noticeSent = false
            let new = tracker.observe(rows)
            return cfg.allowsMessage(ctx) ? new.map { format($0, showText: cfg.showText) } : []
        case .notRunning:
            status = .notRunning
            noAccessSince = nil
            return notice(Copy.teamsNotRunning, cfg.canSend(ctx))
        case .noAccess:
            if status != .noAccess {
                noAccessSince = now
                if status == .notRunning { noticeSent = false }
            }
            status = .noAccess
            guard now - (noAccessSince ?? now) >= Self.noAccessGrace else { return [] }
            return notice(Copy.teamsNoAccess, cfg.canSend(ctx))
        }
    }

    private func notice(_ text: String, _ canSend: Bool) -> [String] {
        guard !noticeSent else { return [] }
        noticeSent = true
        return canSend ? [text] : []
    }
}

/// Bounded FIFO waiting to reach Telegram.
public final class Outbox<Item> {
    private let capacity: Int
    private var queue: [Item] = []

    public init(capacity: Int) { self.capacity = capacity }

    public var count: Int { queue.count }

    public func push(_ items: [Item]) {
        queue.append(contentsOf: items)
        if queue.count > capacity { queue.removeFirst(queue.count - capacity) }
    }

    /// Sends in order; stops at the first error and keeps the rest.
    public func flush(_ send: (Item) async throws -> Void) async -> Int {
        var sent = 0
        while let first = queue.first {
            do { try await send(first) } catch { break }
            queue.removeFirst()
            sent += 1
        }
        return sent
    }
}

public struct StatusInfo: Equatable, Sendable {
    public var away: Bool
    public var idleFor: Double
    public var teams: TeamsStatus
    public var jiggle: Bool
    public var stopIn: Double?
    public var workEndsIn: Double?
    public var nextStartText: String?
    public var notify: Bool
    public var paused: Bool
    /// Seconds left of a coffee break; nil when none is under way.
    public var breakEndsIn: Double?

    public init(away: Bool, idleFor: Double, teams: TeamsStatus, jiggle: Bool, stopIn: Double?, workEndsIn: Double?, nextStartText: String?, notify: Bool, paused: Bool, breakEndsIn: Double? = nil) {
        self.away = away
        self.idleFor = idleFor
        self.teams = teams
        self.jiggle = jiggle
        self.stopIn = stopIn
        self.workEndsIn = workEndsIn
        self.nextStartText = nextStartText
        self.notify = notify
        self.paused = paused
        self.breakEndsIn = breakEndsIn
    }
}

public func presenceText(away: Bool, idleFor: Double) -> String {
    away ? "away \(formatLeft(Int(idleFor)))" : "at your desk"
}

public func teamsText(_ t: TeamsStatus) -> String {
    switch t {
    case .readable: return "readable"
    case .noAccess: return "no access"
    case .notRunning: return "not running"
    }
}

public func statusText(_ s: StatusInfo) -> String {
    var lines = ["▚ " + presenceText(away: s.away, idleFor: s.idleFor), "teams: \(teamsText(s.teams))"]
    var jiggle = s.jiggle ? "jiggle: on" : "jiggle: off"
    if s.jiggle, let stop = s.stopIn { jiggle += ", stops in \(formatLeft(Int(stop)))" }
    lines.append(jiggle)
    if let end = s.workEndsIn {
        lines.append("work ends in \(formatLeft(Int(end)))")
    } else if let next = s.nextStartText {
        lines.append("outside work hours, next start \(next)")
    }
    lines.append("notifications: " + (!s.notify ? "off" : s.paused ? "paused" : "on"))
    return lines.joined(separator: "\n")
}
