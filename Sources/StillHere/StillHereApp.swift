import AppKit
import Combine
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
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var model: AppModel?
    private var statusItem: StatusItemController?
    private var settingsWindow: NSWindow?
    /// Where Settings was when it closed, to reopen it there.
    private var settingsFrame: NSRect?
    private let nav = SettingsNav()
    private let settingsOnscreen = Onscreen()
    /// Fits the Settings window's height to the page it shows.
    private var fitting: AnyCancellable?
    /// The first-launch welcome, while it is open.
    private var welcomeWindow: NSWindow?
    private var welcomeFlow: WelcomeFlow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Typeface.registerBundledFonts()
        if CommandLine.arguments.contains("--self-check") {
            selfCheck()
            return
        }
        installKeyEquivalents()
        let model = AppModel()
        self.model = model
        statusItem = StatusItemController(model: model) { [weak self] section in self?.showSettings(section) }
        if !model.settings.welcomed || CommandLine.arguments.contains("--welcome") {
            // The welcome asks for Accessibility on its own sheet.
            showWelcome()
            return
        }
        if model.needsSetup { showSettings(.messages) } else if model.needsAccess { showSettings(.overview) }
        // macOS's own prompt comes after Settings, so it lands on top.
        if model.needsAccess { model.requestAccessAtLaunch() }
    }

    /// The Settings window. A unified toolbar gives the taller title bar row
    /// with the traffic lights inset; its one item holds the wordmark and
    /// the section tabs (`tabs`), so they sit beside the traffic lights and
    /// take clicks. The page's paper runs under the transparent title bar.
    /// `--self-check` makes its screenshots in the same window.
    static func makeSettingsWindow(_ root: some View, tabs: some View, contentSize: NSSize) -> NSWindow {
        let w = SettingsWindow(contentViewController: NSHostingController(rootView: root))
        w.title = "Still Here"
        w.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        let host = NSHostingView(rootView: tabs)
        host.setFrameSize(host.fittingSize)
        let keeper = TabsToolbar(host)
        let toolbar = NSToolbar(identifier: "local.stillhere.settings")
        toolbar.delegate = keeper
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = false
        w.toolbar = toolbar
        w.toolbarKeeper = keeper
        w.toolbarStyle = .unified
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.titlebarSeparatorStyle = .none
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.setContentSize(contentSize)
        w.minSize = NSSize(width: 720, height: 520)
        return w
    }

    /// The page title is centred on the traffic lights, so it needs the
    /// title bar row's real height, known once the window is on screen.
    static func measureTitleBar(_ w: NSWindow, into nav: SettingsNav) {
        let bar = w.frame.height - w.contentLayoutRect.height
        if bar >= 20, bar <= 120, bar != nav.titleBarHeight { nav.titleBarHeight = bar }
    }

    func showSettings(_ section: SettingsSection) {
        guard let model else { return }
        nav.section = section
        if settingsWindow == nil {
            let w = Self.makeSettingsWindow(SettingsRoot(model: model, nav: nav, onscreen: settingsOnscreen),
                                            tabs: SettingsTabs(model: model, nav: nav),
                                            contentSize: NSSize(width: 880, height: Metrics.windowMinHeight + Metrics.titleBar))
            if let frame = settingsFrame { w.setFrame(frame, display: false) } else { w.center() }
            w.delegate = self
            settingsWindow = w
            // A page reports its height over a pass or two as it lays out;
            // fit once it has settled.
            fitting = nav.$pageHeight.combineLatest(nav.$titleBarHeight)
                .debounce(for: .milliseconds(40), scheduler: RunLoop.main)
                .sink { [weak self] page, bar in self?.fitSettings(page: page, titleBar: bar) }
        }
        settingsOnscreen.visible = true
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        // AppKit would put the caret in the first text field it finds; a
        // window that opens with a field already ringed looks broken.
        settingsWindow?.makeFirstResponder(nil)
        if let w = settingsWindow { Self.measureTitleBar(w, into: nav) }
    }

    /// The first-launch welcome: its own window, the wordmark and the step
    /// marks in the title bar. It rises into place as it opens.
    func showWelcome() {
        guard let model else { return }
        NSApp.activate(ignoringOtherApps: true)
        if let w = welcomeWindow {
            w.makeKeyAndOrderFront(nil)
            return
        }
        let flow = WelcomeFlow()
        flow.finish = { [weak self] in self?.finishWelcome() }
        let w = Self.makeSettingsWindow(WelcomeView(model: model, flow: flow),
                                        tabs: WelcomeHeader(model: model, flow: flow), contentSize: WelcomeView.contentSize)
        w.styleMask.remove(.resizable)
        w.styleMask.remove(.miniaturizable)
        w.minSize = WelcomeView.contentSize
        w.title = "Welcome to Still Here"
        w.center()
        w.delegate = self
        welcomeWindow = w
        welcomeFlow = flow
        settingsWindow?.orderOut(nil)
        let home = w.frame
        guard !Motion.reduced else {
            w.makeKeyAndOrderFront(nil)
            return
        }
        w.alphaValue = 0
        w.setFrame(home.offsetBy(dx: 0, dy: -18), display: false)
        w.makeKeyAndOrderFront(nil)
        w.makeFirstResponder(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.42
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1)
            w.animator().alphaValue = 1
            w.animator().setFrame(home, display: true)
        }
    }

    /// The welcome folds itself into the menu bar, where Still Here lives
    /// from now on, and Settings opens with its tabs.
    private func finishWelcome() {
        guard let model, let w = welcomeWindow else { return }
        model.settings.welcomed = true
        let wrapUp = { [weak self] in
            w.orderOut(nil)
            w.alphaValue = 1
            self?.welcomeWindow = nil
            self?.welcomeFlow = nil
            self?.showSettings(.overview)
            if model.needsAccess { model.checkTrustSoon() }
        }
        guard !Motion.reduced, let target = statusItem?.buttonFrameOnScreen(), let ghost = Self.ghost(of: w) else {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.2
                w.animator().alphaValue = 0
            }, completionHandler: wrapUp)
            return
        }
        ghost.orderFront(nil)
        w.orderOut(nil)
        let end = NSRect(x: target.midX - 44, y: target.minY - 30, width: 88, height: 60)
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.55
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.55, 0, 0.2, 1)
            ghost.animator().setFrame(end, display: true)
            ghost.animator().alphaValue = 0
        }, completionHandler: {
            ghost.orderOut(nil)
            wrapUp()
        })
    }

    /// A picture of `window` in a borderless window of its own, which can
    /// shrink smoothly where the real one would lay its views out again.
    static func ghost(of window: NSWindow) -> NSWindow? {
        guard let frameView = window.contentView?.superview,
              let rep = frameView.bitmapImageRepForCachingDisplay(in: frameView.bounds) else { return nil }
        frameView.cacheDisplay(in: frameView.bounds, to: rep)
        let image = NSImage(size: frameView.bounds.size)
        image.addRepresentation(rep)
        let ghost = NSWindow(contentRect: window.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        ghost.isReleasedWhenClosed = false
        ghost.isOpaque = false
        ghost.backgroundColor = .clear
        ghost.hasShadow = true
        ghost.level = .statusBar
        let view = NSImageView(frame: NSRect(origin: .zero, size: window.frame.size))
        view.image = image
        view.imageScaling = .scaleAxesIndependently
        view.autoresizingMask = [.width, .height]
        view.wantsLayer = true
        view.layer?.cornerRadius = 10
        view.layer?.masksToBounds = true
        ghost.contentView = view
        return ghost
    }

    /// The window's height for a page `page` points tall under a title bar
    /// `titleBar` points tall: never under the content's own minimum (520 pt
    /// below the title bar, so asking for less only bounced the window back
    /// on every tab switch), never taller than the screen allows (the page
    /// scrolls then).
    static func fittedHeight(page: CGFloat, titleBar: CGFloat, screen: NSScreen?) -> CGFloat {
        let most = (screen?.visibleFrame.height ?? 900) - 40
        return min(max(Metrics.windowMinHeight + titleBar, titleBar + 1 + ceil(page)), most)
    }

    /// Grows or shrinks the window to the page, keeping its top edge where
    /// it is, as a Mac settings window does when you change tabs.
    private func fitSettings(page: CGFloat, titleBar: CGFloat) {
        guard let w = settingsWindow, page > 0 else { return }
        let wanted = Self.fittedHeight(page: page, titleBar: titleBar, screen: w.screen)
        var frame = w.frame
        guard abs(frame.height - wanted) > 1 else { return }
        frame.origin.y += frame.height - wanted
        frame.size.height = wanted
        guard w.isVisible, !Motion.reduced else {
            w.setFrame(frame, display: true)
            return
        }
        // Through the animator: `setFrame(_:display:animate: true)` runs its
        // own loop and holds the main thread, so the page's cross-fade would
        // stall for its length and then jump.
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            w.animator().setFrame(frame, display: true)
        }
    }

    /// Coming back to Settings, often from System Settings, reads the
    /// Accessibility permission again at once.
    func windowDidBecomeKey(_ notification: Notification) {
        guard let w = notification.object as? NSWindow, w === settingsWindow || w === welcomeWindow else { return }
        model?.checkTrustSoon()
    }

    /// Closing Settings releases its window and views, so nothing in them
    /// keeps redrawing (every model tick, the mascot tiles, the relative
    /// times) while it's closed. It comes back where it was.
    func windowWillClose(_ notification: Notification) {
        if let w = notification.object as? NSWindow, w === welcomeWindow {
            // Closed with the red button: that counts as skipping it.
            model?.settings.welcomed = true
            welcomeWindow = nil
            welcomeFlow = nil
            DispatchQueue.main.async { withExtendedLifetime(w) {} }
            return
        }
        guard let w = notification.object as? NSWindow, w === settingsWindow else { return }
        settingsFrame = w.frame
        settingsOnscreen.visible = false
        settingsWindow = nil
        fitting = nil
        // Keep the window alive until AppKit has finished closing it.
        DispatchQueue.main.async { withExtendedLifetime(w) {} }
    }

    /// The mascots and pulses stop while Settings is minimised, covered or
    /// on another Space.
    func windowDidChangeOcclusionState(_ notification: Notification) {
        guard let w = notification.object as? NSWindow, w === settingsWindow else { return }
        settingsOnscreen.visible = w.occlusionState.contains(.visible)
    }

    /// Still Here shows no menu bar of its own, but AppKit takes key
    /// equivalents from the main menu: without one, ⌘W, ⌘Q, ⌘, and cut, copy
    /// and paste in the text fields do nothing. This menu is never shown.
    private func installKeyEquivalents() {
        let main = NSMenu()
        func add(_ title: String, _ items: [NSMenuItem]) {
            let menu = NSMenu(title: title)
            items.forEach { menu.addItem($0) }
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.submenu = menu
            main.addItem(item)
        }
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettingsFromMenu(_:)), keyEquivalent: ",")
        settings.target = self
        let redo = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        add("Still Here", [settings, NSMenuItem(title: "Quit Still Here", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")])
        add("Edit", [
            NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"),
            redo,
            NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"),
            NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
            NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"),
            NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"),
        ])
        add("Window", [
            NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"),
            NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"),
        ])
        NSApp.mainMenu = main
    }

    @objc private func openSettingsFromMenu(_ sender: Any?) {
        showSettings(settingsWindow?.isVisible == true ? nav.section : .overview)
    }

    /// Prints the menu for a few sample states, then exits. Used by the
    /// build check. `--self-check <dir>` also writes a PNG of every Settings
    /// page and of the menu bar panel, light and dark, in a few states (see
    /// Snapshots). Prints how each one was made.
    private func selfCheck() {
        let sample = StatusInfo(away: true, idleFor: 12 * 60, teams: .notRunning, jiggle: true, stopIn: nil,
                                workEndsIn: 2 * 3600 + 15 * 60, nextStartText: nil, notify: false, paused: false)
        let copy = StatusCopy(status: sample, settings: StillHereCore.Settings())
        print([copy.title, copy.detail, copy.presence].joined(separator: "\n"))
        print("messaging: \(Features.messaging ? "on" : "off")")
        let model = AppModel(selfCheck: true)
        model.showSample(sample)
        let dir = CommandLine.arguments.last.flatMap { $0.hasPrefix("--") ? nil : URL(fileURLWithPath: $0) }
        guard let dir else {
            // No folder: only check that every page and the panel build.
            for section in SettingsSection.visible {
                nav.section = section
                Snapshots.build(SettingsView(model: model, nav: nav), size: Snapshots.settingsSize)
            }
            Snapshots.build(MenuPanel(model: model) { _ in }, size: NSSize(width: 300, height: 360))
            Snapshots.build(WelcomeView(model: model, flow: WelcomeFlow()), size: WelcomeView.size)
            print("settings view: ok")
            exit(0)
        }
        Snapshots.directory = dir
        let started = Date()
        // More states: a stop timer running, off until the next workday, and
        // no Accessibility access (the others show access allowed).
        var timed = sample
        timed.stopIn = 58 * 60
        let off = StatusInfo(away: false, idleFor: 0, teams: .notRunning, jiggle: false, stopIn: nil,
                             workEndsIn: nil, nextStartText: "mon 09:00", notify: false, paused: false)
        // A coffee break: paused, the pointer still, back at a set time.
        let coffee = StatusInfo(away: true, idleFor: 4 * 60, teams: .notRunning, jiggle: false, stopIn: nil,
                                workEndsIn: 2 * 3600 + 15 * 60, nextStartText: nil, notify: false, paused: false,
                                breakEndsIn: 12 * 60)
        let states: [(name: String, info: StatusInfo, needsAccess: Bool)] = [
            ("timer", timed, false), ("off", off, false), ("coffee", coffee, false), ("access", sample, true),
        ]
        for (appearance, suffix) in [(NSAppearance.Name.aqua, "light"), (.darkAqua, "dark")] {
            model.showSample(sample)
            for section in SettingsSection.visible {
                nav.section = section
                Snapshots.settings(SettingsView(model: model, nav: nav), tabs: SettingsTabs(model: model, nav: nav), nav: nav,
                                   name: "settings-\(section.rawValue)-\(suffix)", appearance: appearance)
            }
            Snapshots.panel(MenuPanel(model: model) { _ in }, name: "panel-\(suffix)", appearance: appearance)
            nav.section = .overview
            for state in states {
                // The timer state was started from the 1 h pill, so it is lit.
                TimerChoice.shared.choose(state.name == "timer" ? 3600 : nil)
                model.showSample(state.info, needsAccess: state.needsAccess)
                Snapshots.settings(SettingsView(model: model, nav: nav), tabs: SettingsTabs(model: model, nav: nav), nav: nav,
                                   name: "state-\(state.name)-settings-\(suffix)", appearance: appearance)
                Snapshots.panel(MenuPanel(model: model) { _ in }, name: "state-\(state.name)-panel-\(suffix)", appearance: appearance)
            }
            // The moment access is granted: the beat shows in place, and no row moves.
            TimerChoice.shared.choose(nil)
            model.showSample(sample)
            // Views left from the access state celebrate the change on their
            // own; let that happen, then hold the beat so its timer can't end it.
            RunLoop.main.run(until: Date().addingTimeInterval(0.5))
            AccessBeat.shared.hold(true)
            Snapshots.settings(SettingsView(model: model, nav: nav), tabs: SettingsTabs(model: model, nav: nav), nav: nav,
                               name: "state-granted-settings-\(suffix)", appearance: appearance)
            Snapshots.panel(MenuPanel(model: model) { _ in }, name: "state-granted-panel-\(suffix)", appearance: appearance)
            AccessBeat.shared.hold(false)
            // The first-launch welcome, every sheet at rest (in light), and two in dark.
            let flow = WelcomeFlow()
            for step in WelcomeFlow.Step.allCases where suffix == "light" || step == .hello || step == .companion {
                flow.rest(at: step)
                model.showSample(sample, needsAccess: step == .access)
                Snapshots.welcome(WelcomeView(model: model, flow: flow), header: WelcomeHeader(model: model, flow: flow),
                                  name: "welcome-\(step)-\(suffix)", appearance: appearance)
            }
            model.showSample(sample)
        }
        print("settings view: ok (\(Int(Date().timeIntervalSince(started).rounded())) s)")
        exit(0)
    }
}

/// The Settings window: it keeps its toolbar's delegate, which the toolbar
/// itself holds only weakly.
final class SettingsWindow: NSWindow {
    var toolbarKeeper: AnyObject?
}

/// Supplies the Settings toolbar's one item: the wordmark and the tabs.
final class TabsToolbar: NSObject, NSToolbarDelegate {
    static let tabs = NSToolbarItem.Identifier("local.stillhere.tabs")
    private let view: NSView

    init(_ view: NSView) { self.view = view }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.tabs] }
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.tabs] }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: itemIdentifier)
        item.view = view
        item.label = "Sections"
        return item
    }
}

/// The Settings window's root: tells the pages whether the window can be
/// seen, so looping animations stop while it's covered or minimised.
struct SettingsRoot: View {
    let model: AppModel
    let nav: SettingsNav
    @ObservedObject var onscreen: Onscreen

    var body: some View {
        SettingsView(model: model, nav: nav)
            .environment(\.ambientMotion, onscreen.visible)
    }
}

/// `--self-check <dir>` screenshots. Each view goes into a real window like
/// the app's own (Settings: the same window; the panel: a rounded window on
/// the popover's glass), and that window alone is captured, so Liquid Glass
/// and materials come out as on screen. The windows sit at desktop level,
/// under every other window and the desktop icons, never take focus or
/// clicks, and close right after. When a window can't be captured (the
/// capture call is missing, or the result is blank), the view is drawn off
/// screen as before, with glass off, since glass isn't drawn there.
@MainActor
enum Snapshots {
    static var directory: URL?
    static let settingsSize = NSSize(width: 880, height: 640)
    /// The panel's width; its height follows the content.
    static let panelWidth: CGFloat = Metrics.panelWidth

    static func settings(_ view: some View, tabs: some View, nav: SettingsNav, name: String, appearance: NSAppearance.Name) {
        let size = fitted(view, nav: nav, appearance: appearance)
        let w = AppDelegate.makeSettingsWindow(view.environment(\.controlActiveState, .key), tabs: tabs, contentSize: size)
        show(w, appearance: appearance)
        w.makeFirstResponder(nil)
        AppDelegate.measureTitleBar(w, into: nav)
        // Off screen there is no title bar: draw the traffic lights and the
        // tabs where the window would show them.
        let titled = view.overlay(alignment: .topLeading) {
            HStack(spacing: 30) {
                trafficLights
                tabs
            }
            .padding(.leading, 20)
            .frame(height: Metrics.titleBar)
        }
        save(w, name: name) { drawOffscreen(titled, size: size, appearance: appearance) }
    }

    /// The first-launch welcome in its own window, the wordmark and step
    /// marks in the title bar.
    static func welcome(_ view: some View, header: some View, name: String, appearance: NSAppearance.Name) {
        let size = WelcomeView.size
        let w = AppDelegate.makeSettingsWindow(view.environment(\.controlActiveState, .key), tabs: header,
                                               contentSize: WelcomeView.contentSize)
        show(w, appearance: appearance)
        w.makeFirstResponder(nil)
        let titled = view.overlay(alignment: .topLeading) {
            HStack(spacing: 30) {
                trafficLights
                header
            }
            .padding(.leading, 20)
            .frame(height: Metrics.titleBar)
        }
        save(w, name: name) { drawOffscreen(titled, size: size, appearance: appearance) }
    }

    private static var trafficLights: some View {
        HStack(spacing: 8) {
            ForEach([Color(red: 1, green: 0.37, blue: 0.34), Color(red: 1, green: 0.74, blue: 0.18),
                     Color(red: 0.16, green: 0.78, blue: 0.25)], id: \.self) { c in
                Circle().fill(c).frame(width: 12, height: 12)
            }
        }
    }

    /// The window size the page asks for, as the app's own window fits it.
    private static func fitted(_ view: some View, nav: SettingsNav, appearance: NSAppearance.Name) -> NSSize {
        nav.pageHeight = 0
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(origin: .zero, size: settingsSize)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: appearance)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        settle(0.3)
        window.close()
        guard nav.pageHeight > 0 else { return settingsSize }
        return NSSize(width: settingsSize.width,
                      height: AppDelegate.fittedHeight(page: nav.pageHeight, titleBar: Metrics.titleBar, screen: nil))
    }

    static func panel(_ view: some View, name: String, appearance: NSAppearance.Name) {
        let host = NSHostingView(rootView: view.environment(\.controlActiveState, .key))
        let fit = host.fittingSize.height
        let size = NSSize(width: panelWidth, height: fit >= 80 && fit <= 1200 ? ceil(fit) : 360)
        let frame = NSRect(origin: .zero, size: size)
        let w = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.contentView = PanelChrome.background(host, size: size)
        show(w, appearance: appearance)
        save(w, name: name) { drawOffscreen(view, size: size, appearance: appearance) }
    }

    /// Only lays the view out, for a run without a folder.
    static func build(_ view: some View, size: NSSize) {
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()
    }

    // MARK: windows

    /// On screen without being seen or getting in the way: desktop level,
    /// ordered in without activating the app or taking key.
    private static func show(_ w: NSWindow, appearance: NSAppearance.Name) {
        w.appearance = NSAppearance(named: appearance)
        w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        w.collectionBehavior = [.stationary, .ignoresCycle]
        w.ignoresMouseEvents = true
        w.isExcludedFromWindowsMenu = true
        w.hidesOnDeactivate = false
        w.animationBehavior = .none
        w.center()
        w.orderFrontRegardless()
        w.contentView?.layoutSubtreeIfNeeded()
        w.displayIfNeeded()
    }

    /// Waits for layout and drawing, captures the window (once more after a
    /// longer wait if the first result is blank), closes it, and falls back
    /// to `offscreen` without a capture.
    private static func save(_ w: NSWindow, name: String, offscreen: () -> NSBitmapImageRep?) {
        settle(0.6)
        var image = capture(w)
        if image == nil {
            settle(0.8)
            image = capture(w)
        }
        w.orderOut(nil)
        w.close()
        if let image {
            writePNG(NSBitmapImageRep(cgImage: image), name: name)
            print("\(name).png: window capture")
        } else if let rep = offscreen() {
            writePNG(rep, name: name)
            print("\(name).png: off-screen drawing, glass off (the window couldn't be captured)")
        } else {
            print("\(name).png: failed")
        }
    }

    private static func settle(_ seconds: Double) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private static func writePNG(_ rep: NSBitmapImageRep, name: String) {
        guard let directory, let png = rep.representation(using: .png, properties: [:]) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? png.write(to: directory.appendingPathComponent("\(name).png"))
    }

    // MARK: capture

    private typealias CreateImage = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> UnsafeMutableRawPointer?

    /// CGWindowListCreateImage, looked up when first used: deprecated since
    /// macOS 14, unavailable to code that targets macOS 15 or later, and
    /// perhaps missing from a later macOS (then everything is drawn off
    /// screen). A window of one's own needs no Screen Recording permission.
    private static let createImage: CreateImage? = {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return nil }
        return unsafeBitCast(symbol, to: CreateImage.self)
    }()

    /// The window alone, as the window server composes it (glass included),
    /// without its shadow, at the screen's resolution. Nil when it isn't
    /// there or looks blank.
    private static func capture(_ w: NSWindow) -> CGImage? {
        guard let createImage, w.windowNumber > 0 else { return nil }
        // kCGWindowListOptionIncludingWindow; kCGWindowImageBoundsIgnoreFraming
        // | kCGWindowImageBestResolution (CGWindow.h).
        let list = UInt32(1 << 3), options = UInt32(1 << 0 | 1 << 3)
        guard let raw = createImage(.null, list, UInt32(w.windowNumber), options) else { return nil }
        let image = Unmanaged<CGImage>.fromOpaque(raw).takeRetainedValue()
        guard image.width >= Int(w.frame.width), image.height >= Int(w.frame.height), !looksBlank(image) else { return nil }
        return image
    }

    /// True when the middle of the image (the rounded corners left out) is
    /// transparent or a single flat colour: not drawn yet.
    private static func looksBlank(_ image: CGImage) -> Bool {
        let side = 32, inset = 4
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = pixels.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                      bytesPerRow: side * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return true }
        var low: [Int] = [255, 255, 255, 255], high: [Int] = [0, 0, 0, 0]
        for y in inset..<(side - inset) {
            for x in inset..<(side - inset) {
                let i = (y * side + x) * 4
                for c in 0..<4 {
                    let v = Int(pixels[i + c])
                    low[c] = min(low[c], v)
                    high[c] = max(high[c], v)
                }
            }
        }
        let spread = (0..<4).map { high[$0] - low[$0] }.max() ?? 0
        return high[3] < 16 || spread < 8
    }

    /// The view drawn off screen with `cacheDisplay`, as in a focused window
    /// on the window background, with glass off.
    private static func drawOffscreen(_ view: some View, size: NSSize, appearance: NSAppearance.Name) -> NSBitmapImageRep? {
        let host = NSHostingView(rootView: view
            .environment(\.glassEnabled, false)
            .environment(\.controlActiveState, .key)
            .background(Color(nsColor: .windowBackgroundColor)))
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: appearance)
        window.backgroundColor = .windowBackgroundColor
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        settle(0.4)
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: rep)
        return rep
    }
}
