import Foundation
import Testing
@testable import StillHereCore

func tempFile(_ name: String) -> URL {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("stillhere-tests-\(ProcessInfo.processInfo.processIdentifier)-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir.appendingPathComponent(name)
}

@Test func defaultsMatchSpec() {
    let s = Settings()
    #expect(s.jiggle && s.intervalSecs == 60 && !s.moveCursor && s.pattern == .nudge)
    #expect(s.notify && s.notifyWhen == .notInTeams && s.awayMinutes == 3 && s.showText && s.onlyDuringWork)
    #expect(s.icon == .cat && s.launchAtLogin)
    #expect(s.workHours.enabled && s.workHours.sameEveryDay)
    #expect(s.workHours.days.count == 7)
    #expect(s.workHours.days[0] == DayHours(on: true, start: 9 * 60, end: 18 * 60))   // Monday
    #expect(s.workHours.days[4].on && !s.workHours.days[5].on && !s.workHours.days[6].on)
}

@Test func partialJSONFillsDefaults() throws {
    let p = tempFile("settings.json")
    try Data(#"{"interval_secs":30,"notify_when":"always","icon":"ghost"}"#.utf8).write(to: p)
    var expected = Settings()
    expected.intervalSecs = 30
    expected.notifyWhen = .always
    expected.icon = .ghost
    expected.welcomed = true   // a file without the key predates the welcome
    #expect(Settings.load(from: p) == expected)
}

@Test func corruptJSONGivesDefaults() throws {
    let p = tempFile("settings.json")
    try Data("{not json".utf8).write(to: p)
    #expect(Settings.load(from: p) == Settings())
    #expect(Settings.load(from: p.deletingLastPathComponent().appendingPathComponent("missing.json")) == Settings())
}

@Test func saveLoadRoundtrip() throws {
    let p = tempFile("settings.json")
    var s = Settings()
    s.jiggle = false
    s.pattern = .star
    s.workHours.sameEveryDay = false
    s.workHours.days[2] = DayHours(on: true, start: 10 * 60, end: 16 * 60 + 30)
    try s.save(to: p)
    #expect(Settings.load(from: p) == s)
    let json = try String(contentsOf: p, encoding: .utf8)
    #expect(json.contains("\"work_hours\""))
    #expect(json.contains("\"notify_when\""))
}

@Test func secretsParseRequired() throws {
    let s = try Secrets.parse("TELEGRAM_TOKEN=123:abc\nTELEGRAM_CHAT_ID=42\n")
    #expect(s.token == "123:abc" && s.chatID == 42 && s.meName == nil)
}

@Test func secretsMeNameOptional() throws {
    #expect(try Secrets.parse("TELEGRAM_TOKEN=t\nTELEGRAM_CHAT_ID=1\nME_NAME=Jane\n").meName == "Jane")
}

@Test func secretsErrors() {
    #expect(throws: SecretsError.missing("TELEGRAM_TOKEN")) { try Secrets.parse("TELEGRAM_CHAT_ID=1\n") }
    #expect(throws: SecretsError.invalid("TELEGRAM_CHAT_ID")) { try Secrets.parse("TELEGRAM_TOKEN=t\nTELEGRAM_CHAT_ID=abc\n") }
}

@Test func secretsIgnoreCommentsQuotesUnknownKeys() throws {
    let s = try Secrets.parse("# c\n\nTELEGRAM_TOKEN=\"q:t\"\n  TELEGRAM_CHAT_ID = 7 \nSHOW_TEXT=true\n# ME_NAME=x\n")
    #expect(s.token == "q:t" && s.chatID == 7 && s.meName == nil)
}

@Test func secretsSaveIs0600AndRoundtrips() throws {
    let p = tempFile(".env")
    try Secrets(token: "1:abc", chatID: 42, meName: nil).save(to: p)
    let perms = try FileManager.default.attributesOfItem(atPath: p.path)[.posixPermissions] as? Int
    #expect(perms == 0o600)
    let back = try Secrets.load(from: p)
    #expect(back.token == "1:abc" && back.chatID == 42)
}

@Test func removedCursorIconFallsBackToCat() throws {
    let p = tempFile("settings.json")
    try Data(#"{"icon":"cursor","interval_secs":30}"#.utf8).write(to: p)
    let s = Settings.load(from: p)
    #expect(s.icon == .cat && s.intervalSecs == 30)
}

@Test func accentDefaultsToRedInkAndDecodes() throws {
    #expect(Settings().accent == .peach)
    let p = tempFile("settings.json")
    try Data(#"{"accent":"sage"}"#.utf8).write(to: p)
    #expect(Settings.load(from: p).accent == .sage)
}

/// The accents are print inks; the raw values stay so saved settings load.
@Test func accentsAreTheFivePrintInks() {
    func bytes(_ a: AccentColor) -> [Int] {
        let (r, g, b) = a.rgb
        return [r, g, b].map { Int(($0 * 255).rounded()) }
    }
    #expect(bytes(.peach) == [138, 28, 50])
    #expect(bytes(.blue) == [31, 69, 168])
    #expect(bytes(.lilac) == [88, 59, 160])
    #expect(bytes(.sage) == [20, 87, 63])
    #expect(bytes(.graphite) == [38, 38, 43])
}

/// The frog, owl and dot retired in 0.6: a saved one comes back as the
/// newcomer that took its place, and an unknown name as the cat.
@Test func retiredMascotsComeBackAsTheirSuccessors() throws {
    for (old, new) in [("frog", IconStyle.snail), ("owl", .penguin), ("dot", .robot), ("mug", .mug), ("dragon", .cat)] {
        let p = tempFile("settings.json")
        try Data(#"{"icon":"\#(old)"}"#.utf8).write(to: p)
        #expect(Settings.load(from: p).icon == new, "\(old)")
    }
}

@Test func coffeeBreakDefaultsAndTidyLoading() throws {
    let d = Settings().coffeeBreak
    #expect(!d.scheduled && d.times == [11 * 60, 16 * 60] && d.minutes == 15)
    let p = tempFile("settings.json")
    try Data(#"{"coffee_break":{"scheduled":true,"times":[960,660,660,2000,-5,600,1200],"minutes":20}}"#.utf8).write(to: p)
    let cb = Settings.load(from: p).coffeeBreak
    #expect(cb.scheduled && cb.times == [600, 660, 960] && cb.minutes == 20)
}

/// A fresh install meets the welcome; settings saved before it existed don't.
@Test func welcomeRunsOnFreshInstallsOnly() throws {
    #expect(!Settings().welcomed)
    let p = tempFile("settings.json")
    try Data(#"{"icon":"cat"}"#.utf8).write(to: p)
    #expect(Settings.load(from: p).welcomed)
    var s = Settings()
    s.welcomed = true
    try s.save(to: p)
    #expect(Settings.load(from: p).welcomed)
}
