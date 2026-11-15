/// Everything Still Here says in Telegram: lowercase, with small pixel glyphs.
public enum Copy {
    public static let teamsNotRunning = "▞ teams isn't running"
    public static let teamsNoAccess = "▞ teams is open without access. open still here settings → general → restart teams with access"
    public static let connected = "▚ still here is connected. new teams messages will land here"
    public static let endOfDay = "▞ work's done for today. jiggle is off. see you tomorrow"
    public static let paused = "▖ notifications paused"
    public static let resumed = "▗ notifications on"
    public static let jiggleOn = "▘ jiggle on"
    public static let jiggleOff = "▘ jiggle off"
    public static let timerCancelled = "▝ timer cancelled"
    public static let stopTimerFired = "▝ stop timer finished, jiggle is off"
    public static let test = "▚ test message from still here"
    public static func stopsIn(_ left: String) -> String { "▝ jiggle stops in \(left)" }
    public static func interval(_ value: String) -> String { "▝ jiggle interval: \(value)" }
    public static let newMessage = "new message"
}
