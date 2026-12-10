import AppKit
import CoreGraphics
@preconcurrency import StillHereCore

/// The real Mac behind the engine.
final class LiveSystem: SystemPort {
    func sample() -> InputSample {
        InputSample(cursor: Input.cursor(), idleKey: Input.idleSeconds(.key), idleClick: Input.idleSeconds(.click),
                    idleScroll: Input.idleSeconds(.scroll), locked: Input.screenLocked())
    }

    func postMouseMoved() { Input.postMouseMoved() }
    func trace(_ points: [CGPoint]) { Input.trace(points) }

    func teamsFront() -> Bool {
        guard let teams = AX.pid(named: Teams.processName) else { return false }
        return AX.frontmostPID() == teams
    }

    func scanTeams() -> TeamsScan { Teams.scan() }

    var now: Double { ProcessInfo.processInfo.systemUptime }
    var wall: Date { Date() }
    var calendar: Calendar { .current }
}

/// Paths of the app's data, with a one-time move from the old Teamsie folder.
enum DataFiles {
    static var dir: URL { appSupportDir() }
    static var settings: URL { dir.appendingPathComponent("settings.json") }
    /// Today's stretches away, so the Overview's strip survives a relaunch.
    static var day: URL { dir.appendingPathComponent("day.json") }
    static var env: URL { dir.appendingPathComponent(".env") }

    static func migrateFromTeamsie() {
        let fm = FileManager.default
        let old = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Teamsie")
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        for name in [".env", "settings.json"] {
            let from = old.appendingPathComponent(name), to = dir.appendingPathComponent(name)
            if fm.fileExists(atPath: from.path), !fm.fileExists(atPath: to.path) {
                try? fm.copyItem(at: from, to: to)
                if name == ".env" { try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: to.path) }
            }
        }
    }
}
