import AppKit
import Combine
@preconcurrency import StillHereCore

/// One line of the menu, built from the model so it can be checked without UI.
enum MenuLine: Equatable {
    case info(String)
    case jiggle(active: Bool)
    case stopIn(timerSet: Bool)
    case problem(String, ProblemAction)
    case header(String)
    case message(String)
    case separator
    case settings
    case quit
}

enum ProblemAction: Equatable {
    case openAccessibility, restartTeams, openTelegramSettings
}

@MainActor
func menuLines(status: StatusInfo?, recent: [RecentItem], trusted: Bool, connected: Bool) -> [MenuLine] {
    var lines: [MenuLine] = []
    guard let s = status else { return [.info("starting…"), .separator, .settings, .quit] }

    lines.append(.info(presenceText(away: s.away, idleFor: s.idleFor) + (s.jiggle ? " · jiggling" : "")))
    if let stop = s.stopIn, s.jiggle, stop < (s.workEndsIn ?? .infinity) {
        lines.append(.info("jiggle stops in \(formatLeft(Int(stop)))"))
    } else if let end = s.workEndsIn {
        lines.append(.info("work ends in \(formatLeft(Int(end)))"))
    } else if let next = s.nextStartText {
        lines.append(.info("outside work hours · back \(next)"))
    } else if !s.jiggle {
        lines.append(.info("jiggle is off"))
    }

    lines.append(.separator)
    lines.append(.jiggle(active: s.jiggle))
    if s.jiggle { lines.append(.stopIn(timerSet: s.stopIn != nil)) }

    if !trusted {
        lines.append(.problem("allow accessibility for still here…", .openAccessibility))
    } else if s.teams == .noAccess {
        lines.append(.problem("teams can't be read · restart it with access", .restartTeams))
    } else if s.teams == .notRunning {
        lines.append(.problem("teams isn't running · start it", .restartTeams))
    } else if !connected {
        lines.append(.problem("connect telegram…", .openTelegramSettings))
    }

    if !recent.isEmpty {
        lines.append(.separator)
        lines.append(.header("recent"))
        for r in recent {
            let text = r.text.count > 38 ? String(r.text.prefix(38)) + "…" : r.text
            lines.append(.message("\(r.time)  \(r.head)\(text.isEmpty ? "" : " — " + text)"))
        }
    }
    lines += [.separator, .settings, .quit]
    return lines
}

@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let model: AppModel
    private let openSettings: (SettingsSection) -> Void
    private var frame = 0
    private var animation: Timer?
    private var sprite: PixelSprite?
    private var bag = Set<AnyCancellable>()

    init(model: AppModel, openSettings: @escaping (SettingsSection) -> Void) {
        self.model = model
        self.openSettings = openSettings
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        item.button?.toolTip = "still here"
        model.$status.combineLatest(model.$settings).sink { [weak self] status, settings in
            self?.updateSprite(settings.icon.sprite(active: status?.jiggle ?? false))
        }.store(in: &bag)
    }

    private func updateSprite(_ s: PixelSprite) {
        guard s != sprite else { return }
        sprite = s
        frame = 0
        draw()
        animation?.invalidate()
        animation = nil
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard s.frames.count > 1, !reduceMotion else { return }
        animation = Timer.scheduledTimer(withTimeInterval: 1 / s.fps, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.frame += 1
                self.draw()
            }
        }
    }

    private func draw() {
        guard let s = sprite else { return }
        item.button?.image = PixelArt.templateImage(s, frame: frame, points: 15)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        for line in menuLines(status: model.status, recent: model.recent, trusted: model.trusted, connected: model.connected) {
            menu.addItem(menuItem(line))
        }
    }

    private func menuItem(_ line: MenuLine) -> NSMenuItem {
        switch line {
        case .info(let t):
            let i = NSMenuItem(title: t, action: nil, keyEquivalent: "")
            i.attributedTitle = NSAttributedString(string: t, attributes: [.foregroundColor: NSColor.labelColor, .font: NSFont.menuFont(ofSize: 0)])
            i.isEnabled = false
            return i
        case .jiggle(let active):
            let i = NSMenuItem(title: active ? "stop jiggle" : "start jiggle", action: #selector(toggleJiggle(_:)), keyEquivalent: "j")
            i.target = self
            i.representedObject = active
            i.image = NSImage(systemSymbolName: active ? "pause.circle" : "play.circle", accessibilityDescription: nil)
            return i
        case .stopIn(let timerSet):
            let i = NSMenuItem(title: "stop in", action: nil, keyEquivalent: "")
            let sub = NSMenu()
            for (title, secs) in [("30 min", 1800), ("1 h", 3600), ("2 h", 7200), ("4 h", 14400)] {
                let o = NSMenuItem(title: title, action: #selector(stopIn(_:)), keyEquivalent: "")
                o.target = self
                o.tag = secs
                sub.addItem(o)
            }
            if timerSet {
                sub.addItem(.separator())
                let c = NSMenuItem(title: "cancel timer", action: #selector(cancelTimer), keyEquivalent: "")
                c.target = self
                sub.addItem(c)
            }
            i.submenu = sub
            return i
        case .problem(let t, let action):
            let i = NSMenuItem(title: t, action: #selector(problem(_:)), keyEquivalent: "")
            i.target = self
            i.representedObject = action == .openAccessibility ? "ax" : action == .restartTeams ? "teams" : "tg"
            i.image = NSImage(systemSymbolName: "exclamationmark.circle", accessibilityDescription: nil)
            return i
        case .header(let t):
            if #available(macOS 14.0, *) { return NSMenuItem.sectionHeader(title: t) }
            let i = NSMenuItem(title: t, action: nil, keyEquivalent: "")
            i.isEnabled = false
            return i
        case .message(let t):
            let i = NSMenuItem(title: t, action: nil, keyEquivalent: "")
            i.attributedTitle = NSAttributedString(string: t, attributes: [.foregroundColor: NSColor.secondaryLabelColor, .font: NSFont.menuFont(ofSize: 0)])
            i.isEnabled = false
            return i
        case .separator:
            return .separator()
        case .settings:
            let i = NSMenuItem(title: "settings…", action: #selector(settings), keyEquivalent: ",")
            i.target = self
            return i
        case .quit:
            let i = NSMenuItem(title: "quit still here", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            return i
        }
    }

    @objc private func problem(_ sender: NSMenuItem) {
        switch sender.representedObject as? String {
        case "ax": model.openAccessibilitySettings()
        case "teams": model.restartTeams()
        default: openSettings(.messages)
        }
    }

    @objc private func settings() { openSettings(.today) }

    @objc private func toggleJiggle(_ sender: NSMenuItem) {
        if sender.representedObject as? Bool == true { model.stopJiggleNow() } else { model.startJiggleNow() }
    }

    @objc private func stopIn(_ sender: NSMenuItem) { model.stopJiggle(after: sender.tag) }
    @objc private func cancelTimer() { model.cancelStopTimer() }
}

/// Text of every menu line, for `--self-check`.
func menuTitles(_ lines: [MenuLine]) -> [String] {
    lines.map {
        switch $0 {
        case .info(let t), .header(let t), .message(let t): return t
        case .problem(let t, _): return "! " + t
        case .jiggle(let active): return active ? "stop jiggle" : "start jiggle"
        case .stopIn: return "stop in ▸"
        case .separator: return "—"
        case .settings: return "settings…"
        case .quit: return "quit still here"
        }
    }
}
