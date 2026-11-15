import CoreGraphics

public struct InputSample: Equatable, Sendable {
    public var cursor: CGPoint
    public var idleKey: Double
    public var idleClick: Double
    public var idleScroll: Double
    public var locked: Bool

    public init(cursor: CGPoint, idleKey: Double, idleClick: Double, idleScroll: Double, locked: Bool) {
        self.cursor = cursor
        self.idleKey = idleKey
        self.idleClick = idleClick
        self.idleScroll = idleScroll
        self.locked = locked
    }
}

public struct PresenceState: Equatable, Sendable {
    public var away: Bool
    public var idleFor: Double
}

/// "Is the user really at the computer?" from real input only. `now` is a
/// monotonic clock in seconds.
public final class Presence {
    public var awayAfter: Double
    private var lastReal: Double?
    private var cursor: CGPoint?

    public init(awayAfter: Double) { self.awayAfter = awayAfter }

    /// While `now < ignoreCursorUntil`, cursor changes are our own pattern:
    /// they neither count as activity nor move the reference point.
    public func update(_ s: InputSample, now: Double, ignoreCursorUntil: Double? = nil) -> PresenceState {
        let minIdle = max(0, min(s.idleKey, s.idleClick, s.idleScroll))
        var last = max(lastReal ?? -Double.infinity, now - minIdle)
        let ownWindow = ignoreCursorUntil.map { now < $0 } ?? false
        if !ownWindow {
            if let prev = cursor, prev != s.cursor { last = now }
            cursor = s.cursor
        }
        lastReal = last
        let idleFor = max(0, now - last)
        return PresenceState(away: s.locked || idleFor >= awayAfter, idleFor: idleFor)
    }
}
