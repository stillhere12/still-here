/// Turns a Teams Accessibility snapshot into chat-list rows.

public enum ChatKind: Equatable, Sendable {
    case direct, group, meeting
}

public struct ChatRow: Equatable, Sendable {
    public var chat: String
    public var kind: ChatKind
    /// Who wrote the last message; nil for own and system messages.
    public var sender: String?
    public var text: String
    public var time: String
    public var own: Bool
    public var muted: Bool

    public init(chat: String, kind: ChatKind, sender: String?, text: String, time: String, own: Bool = false, muted: Bool = false) {
        self.chat = chat
        self.kind = kind
        self.sender = sender
        self.text = text
        self.time = time
        self.own = own
        self.muted = muted
    }
}

private let ownPrefix = "You: "

private func kind(of title: String) -> ChatKind? {
    if title.hasPrefix("Chat ") { return .direct }
    if title.hasPrefix("Group chat ") { return .group }
    if title.hasPrefix("Meeting chat ") { return .meeting }
    return nil
}

private func findOutline(_ n: AXNode) -> AXNode? {
    if n.role == "AXOutline" && n.description == "Chats" { return n }
    for c in n.children {
        if let found = findOutline(c) { return found }
    }
    return nil
}

/// Static texts of a row in document order, not descending into nested rows.
private func statics(_ n: AXNode, into out: inout [String]) {
    for c in n.children where c.role != "AXRow" {
        if c.role == "AXStaticText", let v = c.value { out.append(v) }
        statics(c, into: &out)
    }
}

private func parseRow(_ row: AXNode, kind: ChatKind) -> ChatRow? {
    var texts: [String] = []
    statics(row, into: &texts)
    guard let chat = texts.first else { return nil }
    let time = texts.count > 1 ? texts[1] : ""
    let preview = texts.count > 2 ? texts[2] : ""
    let muted = (row.title ?? "").contains(" Muted ")

    if preview.hasPrefix(ownPrefix) {
        return ChatRow(chat: chat, kind: kind, sender: nil, text: String(preview.dropFirst(ownPrefix.count)), time: time, own: true, muted: muted)
    }
    if preview.isEmpty {
        return ChatRow(chat: chat, kind: kind, sender: nil, text: "", time: time, muted: muted)
    }
    if kind == .direct {
        return ChatRow(chat: chat, kind: kind, sender: chat, text: preview, time: time, muted: muted)
    }
    if let r = preview.range(of: ": ") {
        return ChatRow(chat: chat, kind: kind, sender: String(preview[..<r.lowerBound]), text: String(preview[r.upperBound...]), time: time, muted: muted)
    }
    return ChatRow(chat: chat, kind: kind, sender: nil, text: preview, time: time, muted: muted)
}

private func collect(_ n: AXNode, into out: inout [ChatRow]) {
    for c in n.children {
        if c.role == "AXRow", let k = kind(of: c.title ?? ""), let row = parseRow(c, kind: k) {
            out.append(row)
        }
        collect(c, into: &out)
    }
}

/// nil when the tree has no chat list (Teams launched without access).
public func extractChatRows(_ root: AXNode) -> [ChatRow]? {
    guard let outline = findOutline(root) else { return nil }
    var rows: [ChatRow] = []
    collect(outline, into: &rows)
    return rows
}
