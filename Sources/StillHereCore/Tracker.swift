/// Remembers the last (preview, time) per chat; a change is a new message.
public final class Tracker {
    private let meName: String?
    private var last: [String: (String, String)] = [:]
    private var baselined = false

    public init(meName: String?) {
        self.meName = meName?.lowercased()
    }

    /// The next `observe` only records what it sees.
    public func rebaseline() { baselined = false }

    public func observe(_ rows: [ChatRow]) -> [TeamsMessage] {
        let silent = !baselined
        baselined = true
        var out: [TeamsMessage] = []
        for r in rows {
            let now = (r.text, r.time)
            let prev = last.updateValue(now, forKey: r.chat)
            guard !silent, let prev, prev != now else { continue }
            guard !r.own, !r.muted, !r.text.isEmpty, let sender = r.sender else { continue }
            if let meName, sender.lowercased() == meName { continue }
            out.append(TeamsMessage(chat: r.chat, sender: sender, text: r.text))
        }
        return out
    }
}
