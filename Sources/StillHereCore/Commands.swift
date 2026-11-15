import Foundation

/// Mutable state that Telegram commands and the Settings window change.
public final class Runtime {
    public var settings: Settings
    public let jiggler = Jiggler()
    public var paused = false

    public init(settings: Settings) { self.settings = settings }
}

/// Applies `cmd` and returns the reply text.
public func apply(_ cmd: Command, to rt: Runtime, wall: Date, status: StatusInfo) -> String {
    switch cmd {
    case .pause:
        rt.paused = true
        return Copy.paused
    case .resume:
        rt.paused = false
        return Copy.resumed
    case .jiggleOn:
        rt.settings.jiggle = true
        return Copy.jiggleOn
    case .jiggleOff:
        rt.settings.jiggle = false
        return Copy.jiggleOff
    case .stopIn(minutes: 0):
        rt.jiggler.stopAt = nil
        return Copy.timerCancelled
    case .stopIn(let minutes):
        let secs = min(minutes * 60, 7 * 86400)
        rt.jiggler.stopAt = wall.addingTimeInterval(Double(secs))
        return Copy.stopsIn(formatLeft(secs))
    case .interval(let seconds):
        rt.settings.intervalSecs = clampInterval(seconds)
        return Copy.interval(formatShort(rt.settings.intervalSecs))
    case .status:
        return statusText(status)
    }
}
