import AppKit
import Combine
@preconcurrency import StillHereCore
import SwiftUI

/// The menu bar item: an animated pixel mascot. A click opens `MenuPanel`
/// under it, styled like the system's own menus; a right click (or
/// control-click) shows a short menu.
@MainActor
final class StatusItemController: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let model: AppModel
    private let openSettings: (SettingsSection) -> Void
    private var panel: MenuPanelPresenter!
    private let panelOnscreen = Onscreen()
    private var frame = 0
    private var frames: [NSImage] = []
    private var animation: Timer?
    private var sprite: PixelSprite?
    private var spokenState: String?
    private var screensAsleep = false
    private var sessionInactive = false
    private var bag = Set<AnyCancellable>()

    init(model: AppModel, openSettings: @escaping (SettingsSection) -> Void) {
        self.model = model
        self.openSettings = openSettings
        super.init()

        panel = MenuPanelPresenter(
            root: PanelRoot(
                model: model,
                onscreen: panelOnscreen,
                openSettings: { [weak self] section in
                    self?.panel.close()
                    openSettings(section)
                },
                close: { [weak self] in self?.panel.close() }),
            onShow: { [weak self] in
                self?.panelOnscreen.visible = true
                self?.model.checkTrustSoon()
            },
            onClose: { [weak self] in self?.panelOnscreen.visible = false })

        if let button = item.button {
            button.toolTip = "Still Here"
            button.target = self
            button.action = #selector(clicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.setAccessibilityLabel("Still Here")
        }
        model.$status.combineLatest(model.$settings).sink { [weak self] status, settings in
            self?.updateSprite(settings.icon.sprite(active: status?.jiggle ?? false))
            self?.updateSpokenState(StatusCopy(status: status, settings: settings).title)
        }.store(in: &bag)

        // The mascot rests while nobody can see the menu bar, and follows
        // Reduce Motion when it changes. These come from the workspace's own
        // notification center.
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(screensDidSleep(_:)), name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(screensDidWake(_:)), name: NSWorkspace.screensDidWakeNotification, object: nil)
        workspace.addObserver(self, selector: #selector(sessionDidResignActive(_:)), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        workspace.addObserver(self, selector: #selector(sessionDidBecomeActive(_:)), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        workspace.addObserver(self, selector: #selector(displayOptionsDidChange(_:)), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    /// Where the menu bar item is on screen, for things that fly to it.
    func buttonFrameOnScreen() -> NSRect? {
        guard let button = item.button, let window = button.window else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    @objc private func clicked(_ sender: NSStatusBarButton) {
        // A right click or control-click comes with a fresh mouse-up event.
        // A press from VoiceOver or the keyboard has no event of its own, and
        // `currentEvent` can be an old one, so anything else opens the panel.
        if let event = NSApp.currentEvent,
           event.type == .rightMouseUp || (event.type == .leftMouseUp && event.modifierFlags.contains(.control)),
           ProcessInfo.processInfo.systemUptime - event.timestamp < 5 {
            showQuickMenu(from: sender)
        } else {
            togglePanel(from: sender)
        }
    }

    private func togglePanel(from button: NSStatusBarButton) {
        if panel.isShown {
            panel.close()
        } else {
            panel.show(under: button)
        }
    }

    private func showQuickMenu(from button: NSStatusBarButton) {
        // The permission may have changed since the last tick.
        model.checkTrustSoon()
        panel.close()
        let menu = NSMenu()
        if model.needsAccess {
            let access = NSMenuItem(title: "Allow Accessibility Access…", action: #selector(allowAccess), keyEquivalent: "")
            access.target = self
            access.image = NSImage(systemSymbolName: "hand.raised", accessibilityDescription: nil)
            menu.addItem(access)
            menu.addItem(.separator())
        }
        let active = model.status?.jiggle ?? false
        let toggle = NSMenuItem(title: active ? "Stop Keeping Your Mac Awake" : "Keep Your Mac Awake Now", action: #selector(toggleJiggle), keyEquivalent: "j")
        toggle.target = self
        toggle.image = NSImage(systemSymbolName: active ? "pause.fill" : "play.fill", accessibilityDescription: nil)
        menu.addItem(toggle)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        settings.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
        menu.addItem(settings)
        menu.addItem(NSMenuItem(title: "Quit Still Here", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 6), in: button)
    }

    @objc private func toggleJiggle() {
        if model.status?.jiggle == true { model.stopJiggleNow() } else { model.startJiggleNow() }
    }

    @objc private func showSettings() { openSettings(.overview) }

    @objc private func allowAccess() { model.openAccessibilitySettings() }

    /// VoiceOver reads the item as "Still Here" and the panel's title, such
    /// as "Keeping your Mac awake". Set only when it changes.
    private func updateSpokenState(_ text: String) {
        guard text != spokenState else { return }
        spokenState = text
        item.button?.setAccessibilityValue(text)
        item.button?.toolTip = "Still Here: \(text)"
    }

    // MARK: mascot animation

    private func updateSprite(_ s: PixelSprite) {
        guard s != sprite else { return }
        sprite = s
        // Each frame is drawn once per mascot and state, not on every tick.
        frames = s.frames.indices.map { PixelArt.templateImage(s, frame: $0, points: 15) }
        frame = 0
        restartAnimation()
    }

    /// Steps through the frames while there is more than one, unless the
    /// user asked for reduced motion or nobody can see the menu bar (displays
    /// asleep, or another user's session in front).
    private func restartAnimation() {
        animation?.invalidate()
        animation = nil
        guard let s = sprite, frames.count > 1, !Motion.reduced, !screensAsleep, !sessionInactive else {
            frame = 0
            draw()
            return
        }
        draw()
        let timer = Timer.scheduledTimer(withTimeInterval: 1 / s.fps, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.frame += 1
                self.draw()
            }
        }
        timer.tolerance = 0.1 / s.fps
        animation = timer
    }

    private func draw() {
        guard !frames.isEmpty else { return }
        item.button?.image = frames[frame % frames.count]
    }

    @objc private func screensDidSleep(_ note: Notification) { screensAsleep = true; restartAnimation() }
    @objc private func screensDidWake(_ note: Notification) { screensAsleep = false; restartAnimation() }
    @objc private func sessionDidResignActive(_ note: Notification) { sessionInactive = true; restartAnimation() }
    @objc private func sessionDidBecomeActive(_ note: Notification) { sessionInactive = false; restartAnimation() }
    @objc private func displayOptionsDidChange(_ note: Notification) { restartAnimation() }
}

/// The panel's root: tells it whether it is on screen, so the mascot stops
/// animating while it is closed, and closes it on Esc while a control
/// inside has keyboard focus.
struct PanelRoot: View {
    let model: AppModel
    @ObservedObject var onscreen: Onscreen
    var openSettings: (SettingsSection) -> Void
    var close: () -> Void

    var body: some View {
        MenuPanel(model: model, quipOffset: onscreen.shows, openedAt: onscreen.shownAt, openSettings: openSettings)
            .environment(\.ambientMotion, onscreen.visible)
            .onExitCommand(perform: close)
    }
}
