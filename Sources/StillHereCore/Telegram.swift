import Foundation

/// A new Teams message worth a ping.
public struct TeamsMessage: Equatable, Sendable {
    public var chat: String
    public var sender: String
    public var text: String

    public init(chat: String, sender: String, text: String) {
        self.chat = chat
        self.sender = sender
        self.text = text
    }
}

public enum Command: Equatable, Sendable {
    case pause, resume, status, jiggleOn, jiggleOff
    /// Minutes until jiggling stops; 0 cancels.
    case stopIn(minutes: Int)
    case interval(seconds: Int)
}

private let maxTextChars = 1000

/// `▚ sender:\ntext` (direct) or `▚ chat · sender:\ntext`; the header is
/// lowercase, the text stays as written and is cut at 1000 characters.
public func format(_ m: TeamsMessage, showText: Bool) -> String {
    let head = (m.chat == m.sender ? m.sender : "\(m.chat) · \(m.sender)").lowercased()
    guard showText else { return "▚ \(head): \(Copy.newMessage)" }
    let text = m.text.count > maxTextChars ? String(m.text.prefix(maxTextChars)) + "…" : m.text
    return "▚ \(head):\n\(text)"
}

private func parseCommand(_ text: String) -> Command? {
    let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
    guard let first = words.first, first.hasPrefix("/") else { return nil }
    let name = first.dropFirst().split(separator: "@").first.map(String.init) ?? ""
    let arg = words.dropFirst().joined(separator: " ")
    switch name {
    case "pause": return .pause
    case "resume": return .resume
    case "status": return .status
    case "jiggle_on": return .jiggleOn
    case "jiggle_off": return .jiggleOff
    case "stop_in":
        guard let secs = parseDuration(arg, bare: .minutes) else { return nil }
        return .stopIn(minutes: (secs + 59) / 60)
    case "interval":
        guard let secs = parseDuration(arg, bare: .seconds) else { return nil }
        return .interval(seconds: secs)
    default: return nil
    }
}

private func json(_ data: Data) -> [String: Any]? {
    (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
}

/// Next `getUpdates` offset (max update_id + 1) and the commands from `chatID`.
public func parseUpdates(_ body: Data, chatID: Int64) -> (next: Int64?, commands: [Command]) {
    guard let results = json(body)?["result"] as? [[String: Any]] else { return (nil, []) }
    var next: Int64?
    var cmds: [Command] = []
    for u in results {
        if let id = (u["update_id"] as? NSNumber)?.int64Value { next = max(next ?? 0, id + 1) }
        guard let m = u["message"] as? [String: Any],
              let chat = m["chat"] as? [String: Any],
              (chat["id"] as? NSNumber)?.int64Value == chatID,
              let text = m["text"] as? String,
              let cmd = parseCommand(text) else { continue }
        cmds.append(cmd)
    }
    return (next, cmds)
}

// MARK: - Bot setup helpers

public struct FoundChat: Equatable, Sendable {
    public var id: Int64
    public var name: String
}

/// `<digits>:<30+ url-safe chars>`, as issued by @BotFather.
public func looksLikeToken(_ t: String) -> Bool {
    let parts = t.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
    guard parts.count == 2, !parts[0].isEmpty, parts[0].allSatisfy({ $0.isASCII && $0.isNumber }) else { return false }
    return parts[1].count >= 30 && parts[1].allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_" || $0 == "-") }
}

/// Bot username from `getMe`, nil if the token was rejected.
public func parseGetMe(_ body: Data) -> String? {
    guard let j = json(body), j["ok"] as? Bool == true else { return nil }
    return (j["result"] as? [String: Any])?["username"] as? String
}

/// The most recent private chat that wrote to the bot.
public func findChat(_ body: Data) -> FoundChat? {
    guard let results = json(body)?["result"] as? [[String: Any]] else { return nil }
    for u in results.reversed() {
        guard let chat = (u["message"] as? [String: Any])?["chat"] as? [String: Any],
              chat["type"] as? String == "private",
              let id = (chat["id"] as? NSNumber)?.int64Value else { continue }
        let name = [chat["first_name"], chat["last_name"]].compactMap { $0 as? String }.joined(separator: " ")
        return FoundChat(id: id, name: name.isEmpty ? (chat["username"] as? String ?? "") : name)
    }
    return nil
}

// MARK: - HTTP

public func multipartBody(boundary: String, fields: [(String, String)], file: (field: String, filename: String, mime: String, data: Data)) -> Data {
    var d = Data()
    func add(_ s: String) { d.append(Data(s.utf8)) }
    for (k, v) in fields {
        add("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n")
    }
    add("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(file.field)\"; filename=\"\(file.filename)\"\r\nContent-Type: \(file.mime)\r\n\r\n")
    d.append(file.data)
    add("\r\n--\(boundary)--\r\n")
    return d
}

public enum TelegramError: Error, Equatable {
    /// HTTP status from Telegram (never includes the token).
    case http(Int)
    case network
}

public struct TelegramClient: Sendable {
    private let base: URL
    public let chatID: Int64

    public init(token: String, chatID: Int64) {
        base = URL(string: "https://api.telegram.org/bot\(token)")!
        self.chatID = chatID
    }

    private func perform(_ req: URLRequest) async throws -> Data {
        let data: Data, resp: URLResponse
        do { (data, resp) = try await URLSession.shared.data(for: req) } catch { throw TelegramError.network }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw TelegramError.http(code) }
        return data
    }

    public func send(_ text: String) async throws {
        var req = URLRequest(url: base.appendingPathComponent("sendMessage"), timeoutInterval: 20)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["chat_id": chatID, "text": text])
        _ = try await perform(req)
    }

    public func sendAnimation(gif: Data, caption: String) async throws {
        let boundary = "stillhere-\(UUID().uuidString)"
        var req = URLRequest(url: base.appendingPathComponent("sendAnimation"), timeoutInterval: 30)
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = multipartBody(boundary: boundary, fields: [("chat_id", String(chatID)), ("caption", caption)], file: ("animation", "stillhere.gif", "image/gif", gif))
        _ = try await perform(req)
    }

    /// Long-polls `getUpdates`; returns the raw body.
    public func getUpdates(offset: Int64?, timeout: Int) async throws -> Data {
        var c = URLComponents(url: base.appendingPathComponent("getUpdates"), resolvingAgainstBaseURL: false)!
        c.queryItems = [URLQueryItem(name: "timeout", value: String(timeout))] + (offset.map { [URLQueryItem(name: "offset", value: String($0))] } ?? [])
        return try await perform(URLRequest(url: c.url!, timeoutInterval: TimeInterval(timeout + 10)))
    }

    public func getMe() async throws -> Data {
        try await perform(URLRequest(url: base.appendingPathComponent("getMe"), timeoutInterval: 15))
    }
}
