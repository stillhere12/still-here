import AppKit
import ApplicationServices

/// Plain-data snapshot of an Accessibility element tree.
public struct AXNode: Codable, Equatable, Sendable {
    public var role: String
    public var title: String?
    public var value: String?
    public var description: String?
    public var children: [AXNode]

    public init(role: String, title: String? = nil, value: String? = nil, description: String? = nil, children: [AXNode] = []) {
        self.role = role
        self.title = title
        self.value = value
        self.description = description
        self.children = children
    }
}

public enum AXError: Error, Equatable {
    case notTrusted
    case unreadable
}

public enum AX {
    static let maxNodes = 20_000

    public static func isTrusted() -> Bool { AXIsProcessTrusted() }

    /// Like `isTrusted`, but lets macOS show the "allow Accessibility" prompt.
    /// macOS shows it only while the Accessibility list has no entry for the
    /// app, and shows it a moment later, on its own: this returns at once.
    @discardableResult
    public static func requestTrust() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    /// Privacy & Security > Accessibility in System Settings.
    public static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

    @MainActor
    public static func openSettings() {
        NSWorkspace.shared.open(settingsURL)
    }

    /// Removes this app's own entries from the Accessibility list (and from
    /// PostEvent, which System Settings shows in the same list) with
    /// `tccutil reset`, which needs no admin rights for the user's own
    /// entries. An entry keeps the code signature of the build that asked;
    /// a build signed differently doesn't match it, so the switch shows as
    /// on, does nothing, and macOS doesn't ask again while it is there.
    /// Only from an app bundle with a bundle identifier, so only this app's
    /// entries. Waits for up to `timeout` seconds: call it off the main
    /// thread. True when the Accessibility entry was reset.
    @discardableResult
    public static func resetOwnAccess(timeout: TimeInterval = 5) -> Bool {
        let bundle = Bundle.main
        guard bundle.bundleURL.pathExtension == "app",
              let id = bundle.bundleIdentifier, !id.isEmpty else { return false }
        let ok = tccutilReset("Accessibility", id, timeout: timeout)
        _ = tccutilReset("PostEvent", id, timeout: timeout)
        return ok
    }

    private static func tccutilReset(_ service: String, _ id: String, timeout: TimeInterval) -> Bool {
        let tool = "/usr/bin/tccutil"
        guard FileManager.default.isExecutableFile(atPath: tool) else { return false }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: tool)
        task.arguments = ["reset", service, id]
        task.standardInput = FileHandle.nullDevice
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        do { try task.run() } catch { return false }
        let deadline = Date().addingTimeInterval(timeout)
        while task.isRunning, Date() < deadline { Thread.sleep(forTimeInterval: 0.05) }
        if task.isRunning {
            task.terminate()
            return false
        }
        return task.terminationStatus == 0
    }

    /// Pid of the first running app whose executable is named `name`.
    public static func pid(named name: String) -> pid_t? {
        NSWorkspace.shared.runningApplications
            .first { $0.executableURL?.lastPathComponent == name && !$0.isTerminated }?
            .processIdentifier
    }

    public static func frontmostPID() -> pid_t? {
        NSWorkspace.shared.frontmostApplication?.processIdentifier
    }

    /// Reads the tree of app `pid` (up to `maxDepth` levels, 20 000 nodes).
    public static func snapshot(pid: pid_t, maxDepth: Int) throws -> AXNode {
        guard isTrusted() else { throw AXError.notTrusted }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 2.0)
        // Chromium/WebView apps build their tree only when asked.
        for key in ["AXManualAccessibility", "AXEnhancedUserInterface"] {
            AXUIElementSetAttributeValue(app, key as CFString, kCFBooleanTrue)
        }
        var budget = maxNodes
        guard let root = read(app, depth: 0, maxDepth: maxDepth, budget: &budget) else { throw AXError.unreadable }
        return root
    }

    private static func attribute(_ el: AXUIElement, _ name: String) -> AnyObject? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(el, name as CFString, &value) == .success else { return nil }
        return value
    }

    private static func string(_ el: AXUIElement, _ name: String) -> String? {
        switch attribute(el, name) {
        case let s as String: return s.isEmpty ? nil : s
        case let n as NSNumber: return n.stringValue
        default: return nil
        }
    }

    private static func read(_ el: AXUIElement, depth: Int, maxDepth: Int, budget: inout Int) -> AXNode? {
        guard let role = string(el, kAXRoleAttribute) else { return nil }
        budget -= 1
        var node = AXNode(
            role: role,
            title: string(el, kAXTitleAttribute),
            value: string(el, kAXValueAttribute),
            description: string(el, kAXDescriptionAttribute)
        )
        if depth < maxDepth, let kids = attribute(el, kAXChildrenAttribute) as? [AXUIElement] {
            for kid in kids where budget > 0 {
                if let child = read(kid, depth: depth + 1, maxDepth: maxDepth, budget: &budget) {
                    node.children.append(child)
                }
            }
        }
        return node
    }
}
