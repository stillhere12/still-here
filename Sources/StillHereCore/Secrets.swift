import Foundation

public enum SecretsError: Error, Equatable {
    case missing(String)
    case invalid(String)
    case unreadable
}

public struct Secrets: Equatable, Sendable, CustomStringConvertible {
    public var token: String
    public var chatID: Int64
    public var meName: String?

    public init(token: String, chatID: Int64, meName: String?) {
        self.token = token
        self.chatID = chatID
        self.meName = meName
    }

    public var description: String { "Secrets(token: <hidden>, chatID: \(chatID))" }

    /// `KEY=VALUE` lines; comments, blank lines and unknown keys are ignored.
    public static func parse(_ text: String) throws -> Secrets {
        var token: String?, chat: String?, me: String?
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, !line.hasPrefix("#"), let eq = line.firstIndex(of: "=") else { continue }
            let key = line[..<eq].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: eq)...].trimmingCharacters(in: .whitespaces)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            switch key {
            case "TELEGRAM_TOKEN" where !value.isEmpty: token = value
            case "TELEGRAM_CHAT_ID": chat = value
            case "ME_NAME" where !value.isEmpty: me = value
            default: break
            }
        }
        guard let token else { throw SecretsError.missing("TELEGRAM_TOKEN") }
        guard let chat else { throw SecretsError.missing("TELEGRAM_CHAT_ID") }
        guard let id = Int64(chat) else { throw SecretsError.invalid("TELEGRAM_CHAT_ID") }
        return Secrets(token: token, chatID: id, meName: me)
    }

    public static func load(from url: URL) throws -> Secrets {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { throw SecretsError.unreadable }
        return try parse(text)
    }

    /// Writes the file readable only by the owner (0600).
    public func save(to url: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var text = "TELEGRAM_TOKEN=\(token)\nTELEGRAM_CHAT_ID=\(chatID)\n"
        if let meName { text += "ME_NAME=\(meName)\n" }
        let tmp = url.appendingPathExtension("tmp")
        try? fm.removeItem(at: tmp)
        guard fm.createFile(atPath: tmp.path, contents: Data(text.utf8), attributes: [.posixPermissions: 0o600]) else {
            throw SecretsError.unreadable
        }
        _ = try fm.replaceItemAt(url, withItemAt: tmp)
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
