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
    @Published var settings: Settings { didSet { if !syncingFromEngine, settings != oldValue { settingsChanged(from: oldValue) } } }
    @Published private(set) var status: StatusInfo?
    @Published private(set) var recent: [RecentItem] = []
    @Published private(set) var lastJiggle: Date?
    /// Today's stretches away, drawn by the Overview's strip.
    @Published private(set) var day = DayLog()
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
    private var accessWatcher: AccessWatcher?
    private var trustChecks: Task<Void, Never>?
    /// The Accessibility repair is clearing the old entry.
    private var repairing = false
    /// When Still Here last asked macOS for Accessibility access.
    private var accessAsked: Date?
    /// Scheduled coffee breaks already announced (the engine counts them).
    private var breaksSeen: Int?

    init(selfCheck: Bool = false) {
        DataFiles.migrateFromTeamsie()
        var s = Settings.load(from: DataFiles.settings)
        // Moving the pointer is what Still Here does, not an option any more.
        s.moveCursor = true
        settings = s
        secrets = try? Secrets.load(from: DataFiles.env)
        engine = Engine(settings: s, meName: secrets?.meName, messaging: Features.messaging)
        connected = secrets != nil
        guard !selfCheck else { return }
        if let data = try? Data(contentsOf: DataFiles.day), let saved = try? JSONDecoder().decode(DayLog.self, from: data) {
            engine.restoreDay(saved)
            day = saved
        }

        // macOS changes the permission while Still Here runs, and applies
        // it without a relaunch: notice that at once (see AccessWatcher).
        accessWatcher = AccessWatcher { [weak self] in self?.checkTrustSoon() }
        if Features.messaging {
            if let secrets { Task { await sender.setClient(TelegramClient(token: secrets.token, chatID: secrets.chatID)); await fetchBotName() } }
            if !Teams.isRunning { DispatchQueue.global().async { Teams.launchWithAccess() } }
        }
        LoginItem.setEnabled(s.launchAtLogin)
        CoffeeNotice.setUp()
        if s.coffeeBreak.scheduled { CoffeeNotice.requestPermission() }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        // Lets macOS batch the wake-up with others; ticks may land 0.2 s late.
        timer?.tolerance = 0.2
        tick()
        if Features.messaging { startPoller() }
    }

    /// The Telegram bot isn't set up yet (only when messaging is on).
    /// Fills in a sample state for `--self-check` screenshots, with or
    /// without the Accessibility permission.
    func showSample(_ s: StatusInfo, needsAccess: Bool = false) {
        status = s
        lastJiggle = Date().addingTimeInterval(-40)
        day = Self.sampleDay(away: s.jiggle)
        trusted = !needsAccess
    }

    var needsSetup: Bool { Features.messaging && !connected }

    /// The Overview's sample day for `--self-check`: away 11:02–11:20,
    /// 13:10–14:40 and since 15:31, a nudge every 2 min; with `away` false
    /// the last stretch ended at 15:46 and the strip ends on the present.
    static func sampleDay(away: Bool = true, calendar: Calendar = .current) -> DayLog {
        let today = calendar.startOfDay(for: Date())
        func t(_ h: Int, _ m: Int) -> Date { today.addingTimeInterval(Double(h * 3600 + m * 60)) }
        return DayLog(day: today, firstSeen: t(8, 55), stretches: [
            AwayStretch(start: t(11, 2), lastNudge: t(11, 20), end: t(11, 21), nudges: 9),
            AwayStretch(start: t(13, 10), lastNudge: t(14, 40), end: t(14, 41), nudges: 45),
            AwayStretch(start: t(15, 31), lastNudge: t(15, 45), end: away ? nil : t(15, 46), nudges: 7),
        ])
    }

    /// The Mac's Accessibility setting blocks jiggling.
    var needsAccess: Bool { !trusted }

    // MARK: engine

    private func tick() {
        guard !ticking else { return }
        ticking = true
        updateTrust()
        queue.async {
            let engine = self.engine
            let out = engine.tick(self.system)
            let st = engine.status(wall: Date(), calendar: .current)
            let rec = engine.recent, set = engine.runtime.settings, last = engine.lastJiggle, locked = engine.locked
            let log = engine.day
            let begun = engine.breaksBegun
            DispatchQueue.main.async {
                self.status = st
                if let seen = self.breaksSeen, begun > seen, let left = st.breakEndsIn {
                    CoffeeNotice.post(companion: set.icon, until: Date().addingTimeInterval(left))
                }
                self.breaksSeen = begun
                self.recent = rec
                self.lastJiggle = last
                if log != self.day {
                    self.day = log
                    if let data = try? JSONEncoder().encode(log) { try? data.write(to: DataFiles.day, options: .atomic) }
                }
                if set != self.settings {
                    self.syncingFromEngine = true
                    self.settings = set
                    self.syncingFromEngine = false
                    try? set.save(to: DataFiles.settings)
                }
                self.updateSleepAssertion(active: st.jiggle && !locked)
                self.ticking = false
                if Features.messaging, !out.isEmpty { Task { await self.sender.enqueue(out) } }
            }
        }
    }

    private func updateSleepAssertion(active: Bool) {
        if active, sleepAssertion == nil {
            sleepAssertion = SleepAssertion.hold(reason: "Still Here is keeping the display awake")
        } else if !active {
            sleepAssertion = nil
        }
    }

    private func settingsChanged(from old: Settings) {
        let s = settings
        try? s.save(to: DataFiles.settings)
        queue.async { self.engine.runtime.settings = s }
        // Registering the login item is a system call; only when it changes.
        if s.launchAtLogin != old.launchAtLogin { LoginItem.setEnabled(s.launchAtLogin) }
        if s.coffeeBreak.scheduled, !old.coffeeBreak.scheduled { CoffeeNotice.requestPermission() }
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
    /// A coffee break from now, for the length set in Schedule.
    func startCoffeeBreak() {
        queue.async {
            self.engine.startCoffeeBreak(wall: Date())
            DispatchQueue.main.async { self.tick() }
        }
    }

    func endCoffeeBreak() {
        queue.async {
            self.engine.endCoffeeBreak()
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

    // MARK: Accessibility permission

    /// What every "allow Accessibility" button and menu item does. Without
    /// access it first clears Still Here's own entry in the Accessibility
    /// list: an entry made for a build with another signature still shows
    /// as switched on but no longer applies, and while it is there macOS
    /// doesn't ask again. Then macOS asks (its prompt leads to the list),
    /// and only if no prompt comes up does the list open directly, so the
    /// two don't pile up. With access already on it only updates the app.
    func openAccessibilitySettings() {
        refreshTrust()
        guard !trusted, !repairing else { return }
        repairing = true
        // tccutil takes a moment; the main thread stays free meanwhile.
        DispatchQueue.global(qos: .userInitiated).async {
            AX.resetOwnAccess()
            DispatchQueue.main.async { self.askForAccess(openSettingsIfNoPrompt: true) }
        }
    }

    /// At launch without access, once Settings is on screen: lets macOS show
    /// its prompt (it does only while the list has no entry for this app).
    func requestAccessAtLaunch() {
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 500_000_000)
            self?.askForAccess(openSettingsIfNoPrompt: false)
        }
    }

    /// Reads the permission now and a few times over the next seconds:
    /// macOS can take a moment to apply a switch, and right after a quick
    /// on-off it may still report the old value for a moment.
    func checkTrustSoon() {
        refreshTrust()
        trustChecks?.cancel()
        trustChecks = Task { @MainActor [weak self] in
            for gap in [0.25, 0.25, 0.5, 1, 1, 2] as [Double] {
                try? await Task.sleep(nanoseconds: UInt64(gap * 1_000_000_000))
                if Task.isCancelled { return }
                self?.refreshTrust()
            }
        }
    }

    private func askForAccess(openSettingsIfNoPrompt: Bool) {
        repairing = false
        refreshTrust()
        guard !trusted else { return }
        let asked = Date()
        accessAsked = asked
        AX.requestTrust()
        checkTrustSoon()
        guard openSettingsIfNoPrompt else { return }
        // macOS's prompt comes up a moment later as another app in front,
        // and its button opens System Settings. When nothing else came to
        // the front (no prompt: macOS shows it only while the list has no
        // entry, and newer versions may not show it at all), open the list.
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard let self, !self.trusted, self.accessAsked == asked else { return }
            let otherApp = self.accessWatcher?.otherAppActivated ?? .distantPast
            if otherApp < asked { AX.openSettings() }
        }
    }

    /// Reads the permission; on a change, runs the engine at once, so a new
    /// grant takes effect without waiting for the next tick.
    private func refreshTrust() {
        if updateTrust() { tick() }
    }

    /// Reads the permission and tells VoiceOver when it changed. True on a
    /// change.
    @discardableResult
    private func updateTrust() -> Bool {
        let now = AX.isTrusted()
        guard now != trusted else { return false }
        trusted = now
        A11y.announce(now ? "Accessibility access is on. Still Here can keep your Mac awake."
                          : "Accessibility access is off. Still Here can't keep your Mac awake.")
        return true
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

/// Tells the model when the Accessibility permission may have changed.
/// macOS posts "com.apple.accessibility.api" to every app when a switch in
/// Privacy & Security > Accessibility changes; it is delivered at once, even
/// while Still Here is in the background. Coming to the front counts too
/// (often back from System Settings). Also notes when another app came to
/// the front: macOS's permission prompt, or System Settings. Lives as long
/// as the model, that is, as long as the app.
@MainActor
final class AccessWatcher: NSObject {
    private let onChange: @MainActor () -> Void
    private(set) var otherAppActivated = Date.distantPast

    init(onChange: @escaping @MainActor () -> Void) {
        self.onChange = onChange
        super.init()
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(accessibilityChanged(_:)),
            name: NSNotification.Name("com.apple.accessibility.api"), object: nil,
            suspensionBehavior: .deliverImmediately)
        NotificationCenter.default.addObserver(
            self, selector: #selector(appDidBecomeActive(_:)),
            name: NSApplication.didBecomeActiveNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appDidActivate(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }

    /// May arrive on any thread.
    @objc nonisolated private func accessibilityChanged(_ note: Notification) {
        Task { @MainActor [weak self] in self?.onChange() }
    }

    @objc private func appDidBecomeActive(_ note: Notification) { onChange() }

    @objc private func appDidActivate(_ note: Notification) {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if let app, app.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            otherAppActivated = Date()
        }
    }
}
