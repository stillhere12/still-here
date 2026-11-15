import Foundation
import Testing
@testable import StillHereCore

func msg(_ chat: String, _ sender: String, _ text: String) -> TeamsMessage {
    TeamsMessage(chat: chat, sender: sender, text: text)
}

@Test func formatDirectChatLowercaseHeaderVerbatimText() {
    #expect(format(msg("Анна", "Анна", "Привет"), showText: true) == "▚ анна:\nПривет")
}

@Test func formatGroupChat() {
    #expect(format(msg("Склад Север", "Олег", "Отчёт готов"), showText: true) == "▚ склад север · олег:\nОтчёт готов")
}

@Test func formatHiddenText() {
    #expect(format(msg("Склад Север", "Олег", "x"), showText: false) == "▚ склад север · олег: new message")
    #expect(format(msg("Анна", "Анна", "x"), showText: false) == "▚ анна: new message")
}

@Test func formatTruncatesTo1000CharsPlusEllipsis() {
    let out = format(msg("A", "A", String(repeating: "я", count: 5000)), showText: true)
    let body = out.replacingOccurrences(of: "▚ a:\n", with: "")
    #expect(body.count == 1001 && body.hasSuffix("…"))
    #expect(!format(msg("A", "A", String(repeating: "я", count: 1000)), showText: true).hasSuffix("…"))
}

@Test func formatKeepsMarkupAndNewlines() {
    let t = "<b>_*[x]</b>\nВторая строка 🙂"
    #expect(format(msg("A", "A", t), showText: true) == "▚ a:\n\(t)")
}

@Test func copyIsLowercase() {
    for c in [Copy.teamsNotRunning, Copy.teamsNoAccess, Copy.connected, Copy.endOfDay, Copy.paused, Copy.resumed, Copy.jiggleOn, Copy.jiggleOff, Copy.timerCancelled, Copy.stopTimerFired, Copy.test] {
        #expect(c == c.lowercased(), "\(c)")
    }
}

func updates(_ items: [(Int64, Int64, String)]) -> Data {
    let parts = items.map { id, chat, text -> String in
        let t = String(data: try! JSONEncoder().encode(text), encoding: .utf8)!
        return #"{"update_id":\#(id),"message":{"chat":{"id":\#(chat),"type":"private"},"text":\#(t)}}"#
    }
    return Data(#"{"ok":true,"result":[\#(parts.joined(separator: ","))]}"#.utf8)
}

@Test func parseAllCommands() {
    let (next, cmds) = parseUpdates(updates([(10, 42, "/pause"), (11, 42, "/resume"), (12, 42, "/status"), (13, 42, "/jiggle_on"), (14, 42, "/jiggle_off"), (15, 42, "/stop_in 30"), (16, 42, "/stop_in 0"), (17, 42, "/interval 90s")]), chatID: 42)
    #expect(next == 18)
    #expect(cmds == [.pause, .resume, .status, .jiggleOn, .jiggleOff, .stopIn(minutes: 30), .stopIn(minutes: 0), .interval(seconds: 90)])
}

@Test func botSuffix() {
    #expect(parseUpdates(updates([(1, 42, "/pause@example_bot")]), chatID: 42).commands == [.pause])
}

@Test func durationsInCommands() {
    #expect(parseUpdates(updates([(1, 42, "/stop_in 1h30m"), (2, 42, "/stop_in 45"), (3, 42, "/interval 2m"), (4, 42, "/interval 45")]), chatID: 42).commands
        == [.stopIn(minutes: 90), .stopIn(minutes: 45), .interval(seconds: 120), .interval(seconds: 45)])
}

@Test func invalidArgsIgnored() {
    let (next, cmds) = parseUpdates(updates([(5, 42, "/stop_in"), (6, 42, "/interval nope"), (7, 42, "привет")]), chatID: 42)
    #expect(next == 8 && cmds.isEmpty)
}

@Test func otherChatIgnoredOffsetAdvances() {
    let (next, cmds) = parseUpdates(updates([(20, 99, "/pause")]), chatID: 42)
    #expect(next == 21 && cmds.isEmpty)
}

@Test func emptyResult() {
    #expect(parseUpdates(Data(#"{"ok":true,"result":[]}"#.utf8), chatID: 42).next == nil)
    #expect(parseUpdates(Data("garbage".utf8), chatID: 42).commands.isEmpty)
}

@Test func multipartBodyContainsGifAndCaption() {
    let gif = Data("GIF89a-fake".utf8)
    let body = multipartBody(boundary: "XYZ", fields: [("chat_id", "42"), ("caption", "▚ hi")], file: ("animation", "cat.gif", "image/gif", gif))
    let s = String(decoding: body, as: UTF8.self)
    #expect(s.contains("--XYZ\r\nContent-Disposition: form-data; name=\"chat_id\"\r\n\r\n42\r\n"))
    #expect(s.contains("name=\"caption\"\r\n\r\n▚ hi\r\n"))
    #expect(s.contains("name=\"animation\"; filename=\"cat.gif\"\r\nContent-Type: image/gif\r\n\r\nGIF89a-fake\r\n"))
    #expect(s.hasSuffix("--XYZ--\r\n"))
}
