import AppKit
@preconcurrency import StillHereCore
import SwiftUI

@main
enum StillHereMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel?
    private var statusItem: StatusItemController?
    private var settingsWindow: NSWindow?
    private let nav = SettingsNav()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if CommandLine.arguments.contains("--self-check") {
            selfCheck()
            return
        }
        let model = AppModel()
        self.model = model
        statusItem = StatusItemController(model: model) { [weak self] section in self?.showSettings(section) }
        if model.needsSetup { showSettings(.messages) }
    }

    func showSettings(_ section: SettingsSection) {
        guard let model else { return }
        nav.section = section
        if settingsWindow == nil {
            let host = NSHostingController(rootView: SettingsView(model: model, nav: nav))
            let w = NSWindow(contentViewController: host)
            w.title = "still here"
            w.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.appearance = NSAppearance(named: .aqua)
            w.backgroundColor = NSColor(srgbRed: 0.969, green: 0.973, blue: 0.988, alpha: 1)
            w.isReleasedWhenClosed = false
            w.setContentSize(NSSize(width: 820, height: 640))
            w.minSize = NSSize(width: 720, height: 520)
            w.center()
            settingsWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    /// Prints the menu for a few sample states and builds the Settings view
    /// off-screen, then exits. Used by the build check.
    private func selfCheck() {
        let sample = StatusInfo(away: true, idleFor: 12 * 60, teams: .noAccess, jiggle: true, stopIn: nil,
                                workEndsIn: 2 * 3600 + 15 * 60, nextStartText: nil, notify: true, paused: false)
        let recent = [RecentItem(time: "10:21", head: "anna", text: "hi, are you around?")]
        print(menuTitles(menuLines(status: sample, recent: recent, trusted: true, connected: true)).joined(separator: "\n"))
        let model = AppModel(selfCheck: true)
        // Optional: `--self-check <dir>` also writes a PNG of every section.
        let dir = CommandLine.arguments.last.flatMap { $0.hasPrefix("--") ? nil : URL(fileURLWithPath: $0) }
        for section in SettingsSection.allCases {
            nav.section = section
            let host = NSHostingView(rootView: SettingsView(model: model, nav: nav))
            host.frame = NSRect(x: 0, y: 0, width: 820, height: 640)
            let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: .aqua)
            window.contentView = host
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            if let dir, let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: rep)
                try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("settings-\(section.rawValue).png"))
            }
        }
        print("settings view: ok")
        exit(0)
    }
}
