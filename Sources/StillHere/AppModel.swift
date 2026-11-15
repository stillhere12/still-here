import AppKit
import Combine
@preconcurrency import StillHereCore

/// Sends to Telegram in order, keeping up to 50 items while offline.
actor TelegramSender {
    private let outbox = Outbox<Outgoing>(capacity: 50)
    private(set) var client: TelegramClient?

    func setClient(_ c: TelegramClient?) { client = c }

    func enqueue(_ items: [Outgoing]) async {
        outbox.push(items)
        await flush()
    }

    func flush() async {
        guard let client, outbox.count > 0 else { return }
        _ = await outbox.flush { item in
            switch item {
            case .text(let t): try await client.send(t)
            case .animation(let gif, let caption): try await client.sendAnimation(gif: gif, caption: caption)
            }
        }
    }
}

enum SetupStage: Equatable {
    case idle
    case entering
    case checking
    case tokenOK(username: String)
    case waiting(username: String)
    case found(username: String, chat: FoundChat)
}

@MainActor
final class AppModel: ObservableObject {
    @Published var settings: Settings { didSet { if !syncingFromEngine, settings != oldValue { settingsChanged() } } }
    @Published private(set) var status: StatusInfo?
    @Published private(set) var recent: [RecentItem] = []
    @Published private(set) var lastJiggle: Date?
    @Published private(set) var trusted = AX.isTrusted()
    @Published private(set) var botUsername: String?
    @Published private(set) var chatName: String?
    @Published private(set) var connected = false
    @Published var setup = SetupStage.idle
    @Published var error: String?
    @Published private(set) var restartingTeams = false
    // Text the user is typing in Settings (SwiftUI @State needs Xcode's macros).
    @Published var draftStop = ""
    @Published var draftInterval = ""
    @Published var draftToken = ""

    // Touched only on `queue`.
    nonisolated(unsafe) private let engine: Engine
    private let queue = DispatchQueue(label: "local.stillhere.engine")
    nonisolated(unsafe) private let system = LiveSystem()
    private let sender = TelegramSender()
    private var secrets: Secrets?
    private var pendingToken: String?
    private var syncingFromEngine = false
    private var ticking = false
    private var timer: Timer?
    private var sleepAssertion: SleepAssertion?
    private var poller: Task<Void, Never>?

    init(selfCheck: Bool = false) {
        DataFiles.migrateFromTeamsie()
        let s = Settings.load(from: DataFiles.settings)
        settings = s
        secrets = try? Secrets.load(from: DataFiles.env)
        engine = Engine(settings: s, meName: secrets?.meName)
        connected = secrets != nil
        guard !selfCheck else { return }

        if let secrets { Task { await sender.setClient(TelegramClient(token: secrets.token, chatID: secrets.chatID)); await fetchBotName() } }
        if !trusted { AX.requestTrust() }
        if !Teams.isRunning { DispatchQueue.global().async { Teams.launchWithAccess() } }
        LoginItem.setEnabled(s.launchAtLogin)
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        tick()
        startPoller()
    }

    var needsSetup: Bool { !connected }

    // MARK: engine

    private func tick() {
        guard !ticking else { return }
        ticking = true
        trusted = AX.isTrusted()
        queue.async {
            let engine = self.engine
            let out = engine.tick(self.system)
            let st = engine.status(wall: Date(), calendar: .current)
            let rec = engine.recent, set = engine.runtime.settings, last = engine.lastJiggle, locked = engine.locked
            DispatchQueue.main.async {
                self.status = st
                self.recent = rec
                self.lastJiggle = last
                if set != self.settings {
                    self.syncingFromEngine = true
                    self.settings = set
                    self.syncingFromEngine = false
                    try? set.save(to: DataFiles.settings)
                }
                self.updateSleepAssertion(active: st.jiggle && !locked)
                self.ticking = false
                Task { await self.sender.enqueue(out) }
            }
        }
    }

    private func updateSleepAssertion(active: Bool) {
        if active, sleepAssertion == nil {
            sleepAssertion = SleepAssertion.hold(reason: "still here keeps the display awake while jiggling")
        } else if !active {
            sleepAssertion = nil
        }
    }

    private func settingsChanged() {
        let s = settings
        try? s.save(to: DataFiles.settings)
        queue.async { self.engine.runtime.settings = s }
        LoginItem.setEnabled(s.launchAtLogin)
    }

    private func withRuntime(_ f: @escaping (Runtime) -> Void) {
        queue.async {
            f(self.engine.runtime)
            DispatchQueue.main.async { self.tick() }
        }
    }

    // MARK: actions from the menu and Settings

    func stopJiggle(after seconds: Int) {
        withRuntime { $0.jiggler.stopAt = Date().addingTimeInterval(Double(min(seconds, 7 * 86400))) }
    }

    func cancelStopTimer() { withRuntime { $0.jiggler.stopAt = nil } }

    func startJiggleNow() {
        queue.async {
            self.engine.startJiggle(wall: Date(), calendar: .current)
            DispatchQueue.main.async { self.tick() }
        }
    }

    func stopJiggleNow() {
        queue.async {
            self.engine.stopJiggle(wall: Date(), calendar: .current)
            DispatchQueue.main.async { self.tick() }
        }
    }
    func setPaused(_ p: Bool) { withRuntime { $0.paused = p } }
    var paused: Bool { status?.paused ?? false }

    func restartTeams() {
        restartingTeams = true
        DispatchQueue.global().async {
            Teams.restartWithAccess()
            DispatchQueue.main.async { self.restartingTeams = false }
        }
    }

    func openAccessibilitySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    // MARK: Telegram commands

    private func startPoller() {
        poller = Task.detached { [weak self] in
            var offset: Int64?
            var drainedFor: String?
            while !Task.isCancelled {
                guard let self else { return }
                let (client, idle) = await MainActor.run { (self.secrets.map { TelegramClient(token: $0.token, chatID: $0.chatID) }, self.setup == .idle) }
                let token = await MainActor.run { self.secrets?.token }
                guard let client, idle, let token else {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    continue
                }
                do {
                    if drainedFor != token {
                        // Commands sent while the app was closed are skipped.
                        offset = parseUpdates(try await client.getUpdates(offset: nil, timeout: 0), chatID: client.chatID).next
                        drainedFor = token
                        continue
                    }
                    let (next, cmds) = parseUpdates(try await client.getUpdates(offset: offset, timeout: 25), chatID: client.chatID)
                    if let next { offset = next }
                    for cmd in cmds {
                        let replies = await self.handle(cmd)
                        await self.sender.enqueue(replies)
                    }
                } catch {
                    try? await Task.sleep(nanoseconds: 5_000_000_000)
                }
            }
        }
    }

    private func handle(_ cmd: Command) async -> [Outgoing] {
        let reply: String = await withCheckedContinuation { cont in
            queue.async {
                let engine = self.engine
                let st = engine.status(wall: Date(), calendar: .current)
                switch cmd {
                case .jiggleOn:
                    engine.startJiggle(wall: Date(), calendar: .current)
                    cont.resume(returning: Copy.jiggleOn)
                case .jiggleOff:
                    engine.stopJiggle(wall: Date(), calendar: .current)
                    cont.resume(returning: Copy.jiggleOff)
                default:
                    cont.resume(returning: apply(cmd, to: engine.runtime, wall: Date(), status: st))
                }
            }
        }
        tick()
        if cmd == .status, let gif = GIF.make(settings.icon.sprite(active: true)) {
            return [.animation(gif: gif, caption: reply)]
        }
        return [.text(reply)]
    }

    // MARK: bot setup

    private func fetchBotName() async {
        guard let s = secrets, let data = try? await TelegramClient(token: s.token, chatID: s.chatID).getMe() else { return }
        botUsername = parseGetMe(data)
    }

    func beginBotSetup() { setup = .entering; error = nil }
    func cancelBotSetup() { setup = .idle; pendingToken = nil; error = nil }

    func checkToken(_ raw: String) {
        let token = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard looksLikeToken(token) else {
            error = "that doesn't look like a bot token. copy the whole line @BotFather sent, like 123456789:AA…"
            return
        }
        error = nil
        setup = .checking
        Task {
            let name = (try? await TelegramClient(token: token, chatID: 0).getMe()).flatMap(parseGetMe)
            if let name {
                pendingToken = token
                setup = .tokenOK(username: name)
            } else {
                setup = .entering
                error = "telegram didn't accept this token. copy it again from @BotFather"
            }
        }
    }

    func findChat() {
        guard let token = pendingToken, case .tokenOK(let username) = setup else { return }
        setup = .waiting(username: username)
        error = nil
        Task {
            let client = TelegramClient(token: token, chatID: 0)
            let deadline = Date().addingTimeInterval(120)
            while Date() < deadline, case .waiting = setup {
                if let data = try? await client.getUpdates(offset: nil, timeout: 20), let chat = StillHereCore.findChat(data) {
                    setup = .found(username: username, chat: chat)
                    return
                }
            }
            if case .waiting = setup {
                setup = .tokenOK(username: username)
                error = "no message yet. send anything to @\(username) and try again"
            }
        }
    }

    func saveBot() {
        guard let token = pendingToken, case .found(let username, let chat) = setup else { return }
        let s = Secrets(token: token, chatID: chat.id, meName: secrets?.meName)
        do {
            try s.save(to: DataFiles.env)
        } catch {
            self.error = "couldn't save the bot settings: \(error.localizedDescription)"
            return
        }
        secrets = s
        botUsername = username
        chatName = chat.name
        connected = true
        setup = .idle
        pendingToken = nil
        Task {
            await sender.setClient(TelegramClient(token: s.token, chatID: s.chatID))
            let hello: Outgoing = GIF.make(self.settings.icon.sprite(active: true)).map { .animation(gif: $0, caption: Copy.connected) } ?? .text(Copy.connected)
            await sender.enqueue([hello])
        }
    }

    func disconnectBot() {
        try? FileManager.default.removeItem(at: DataFiles.env)
        secrets = nil
        connected = false
        botUsername = nil
        chatName = nil
        setup = .idle
        Task { await sender.setClient(nil) }
    }

    func sendTest() { Task { await sender.enqueue([.text(Copy.test)]) } }
}
