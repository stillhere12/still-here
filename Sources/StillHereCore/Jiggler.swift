import Foundation

public struct JiggleConfig: Equatable, Sendable {
    public var enabled: Bool
    public var interval: Double
    public var moveCursor: Bool

    public init(enabled: Bool, interval: Double, moveCursor: Bool) {
        self.enabled = enabled
        self.interval = interval
        self.moveCursor = moveCursor
    }
}

public enum JiggleAction: Equatable, Sendable {
    case none, post, postAndMove
    /// The stop timer ran out: the caller turns jiggling off.
    case stopTimerFired
}

/// When to jiggle, and the one-off stop timer (wall clock, survives sleep).
public final class Jiggler {
    public var stopAt: Date?
    private var last: Double?

    public init() {}

    public func decide(_ cfg: JiggleConfig, wall: Date, now: Double, realIdle: Double, locked: Bool) -> JiggleAction {
        if let stopAt, wall >= stopAt {
            self.stopAt = nil
            return .stopTimerFired
        }
        guard cfg.enabled, !locked, realIdle >= cfg.interval else { return .none }
        if let last, now - last < cfg.interval { return .none }
        last = now
        return cfg.moveCursor ? .postAndMove : .post
    }
}
