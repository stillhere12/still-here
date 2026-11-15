import AppKit
import Foundation

/// Result of one read of the Teams chat list.
public enum TeamsScan: Equatable, Sendable {
    case notRunning
    case noAccess
    case rows([ChatRow])
}

public enum Teams {
    public static let processName = "MSTeams"
    static let bundleID = "com.microsoft.teams2"
    static let accessEnv = "WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility"

    /// Arguments for `/usr/bin/open` that start Teams with its WebView
    /// exposing the Accessibility tree.
    public static let launchArguments = ["--env", accessEnv, "-a", "Microsoft Teams"]

    public static var isRunning: Bool { AX.pid(named: processName) != nil }

    @discardableResult
    public static func launchWithAccess() -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = launchArguments
        do { try p.run(); p.waitUntilExit() } catch { return false }
        return p.terminationStatus == 0
    }

    /// Asks Teams to quit and waits until it is gone.
    public static func quit(timeout: Double = 20) -> Bool {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) { app.terminate() }
        let deadline = Date().addingTimeInterval(timeout)
        while isRunning {
            if Date() > deadline { return false }
            Thread.sleep(forTimeInterval: 0.5)
        }
        return true
    }

    @discardableResult
    public static func restartWithAccess() -> Bool {
        if isRunning && !quit() { return false }
        return launchWithAccess()
    }

    /// One read of the Teams chat list.
    public static func scan(maxDepth: Int = 60) -> TeamsScan {
        guard let pid = AX.pid(named: processName) else { return .notRunning }
        guard let root = try? AX.snapshot(pid: pid, maxDepth: maxDepth), let rows = extractChatRows(root) else {
            return .noAccess
        }
        return .rows(rows)
    }
}
