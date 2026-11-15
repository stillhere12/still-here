import CoreGraphics
import Foundation
import IOKit
import IOKit.pwr_mgt

public enum InputKind: CaseIterable, Sendable {
    case key, click, scroll
}

/// Cursor, idle times, synthetic mouse events and screen lock.
public enum Input {
    public static func cursor() -> CGPoint {
        CGEvent(source: nil)?.location ?? .zero
    }

    /// Seconds since the last real event of this kind. The jiggler only
    /// posts mouse-moved events, so these never count it.
    public static func idleSeconds(_ kind: InputKind) -> Double {
        func since(_ t: CGEventType) -> Double {
            CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: t)
        }
        let v: Double
        switch kind {
        case .key: v = since(.keyDown)
        case .click: v = min(since(.leftMouseDown), since(.rightMouseDown), since(.otherMouseDown))
        case .scroll: v = since(.scrollWheel)
        }
        return v.isFinite ? max(0, v) : .greatestFiniteMagnitude
    }

    @discardableResult
    static func move(to p: CGPoint) -> Bool {
        guard let e = CGEvent(mouseEventSource: CGEventSource(stateID: .hidSystemState), mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left) else { return false }
        e.post(tap: .cghidEventTap)
        return true
    }

    /// Mouse-moved event at the current position: resets the system idle
    /// timer without moving the cursor.
    @discardableResult
    public static func postMouseMoved() -> Bool { move(to: cursor()) }

    /// Moves the cursor through `points`, `step` seconds apart.
    public static func trace(_ points: [CGPoint], step: Double = patternStepInterval) {
        for (i, p) in points.enumerated() {
            if i > 0 { Thread.sleep(forTimeInterval: step) }
            move(to: p)
        }
    }

    public static func screenLocked() -> Bool {
        guard let d = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return d["CGSSessionScreenIsLocked"] as? Bool ?? false
    }

    /// System HID idle time (what presence trackers read).
    public static func hidIdleSeconds() -> Double? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        let v = IORegistryEntryCreateCFProperty(service, "HIDIdleTime" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        return (v as? NSNumber).map { $0.doubleValue / 1e9 }
    }
}

/// Keeps the display awake until released (dropped).
public final class SleepAssertion {
    private let id: IOPMAssertionID

    private init(id: IOPMAssertionID) { self.id = id }

    public static func hold(reason: String) -> SleepAssertion? {
        var id: IOPMAssertionID = 0
        let rc = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), reason as CFString, &id)
        return rc == kIOReturnSuccess ? SleepAssertion(id: id) : nil
    }

    deinit { IOPMAssertionRelease(id) }
}
