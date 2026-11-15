import Foundation

/// Unit for a bare number such as "90".
public enum DurationUnit: Sendable {
    case seconds, minutes
}

private let unitSeconds: [String: Int] = {
    var m: [String: Int] = [:]
    for u in ["s", "sec", "secs", "с", "сек"] { m[u] = 1 }
    for u in ["m", "min", "mins", "м", "мин"] { m[u] = 60 }
    for u in ["h", "hr", "hrs", "ч", "час", "часа", "часов"] { m[u] = 3600 }
    for u in ["d", "day", "days", "д", "дн", "день", "дня", "дней"] { m[u] = 86400 }
    return m
}()

/// `45s`, `5m`, `1h30m`, `2d`, `1h 15m`, `90 мин`; a bare number uses `bare`.
public func parseDuration(_ input: String, bare: DurationUnit) -> Int? {
    let s = input.trimmingCharacters(in: .whitespaces).lowercased()
    guard !s.isEmpty else { return nil }
    if s.allSatisfy(\.isASCII) && s.allSatisfy(\.isNumber), let n = Int(s) {
        return bare == .seconds ? n : n * 60
    }
    var total = 0, parts = 0
    var chars = Array(s)[...]
    while !chars.isEmpty {
        while chars.first?.isWhitespace == true { chars = chars.dropFirst() }
        let num = String(chars.prefix { $0.isASCII && $0.isNumber })
        chars = chars.dropFirst(num.count)
        while chars.first?.isWhitespace == true { chars = chars.dropFirst() }
        let unit = String(chars.prefix { $0.isLetter })
        chars = chars.dropFirst(unit.count)
        if num.isEmpty && unit.isEmpty {
            if chars.isEmpty { break }
            return nil // stray symbol such as "-" or "."
        }
        guard let n = Int(num), let mult = unitSeconds[unit] else { return nil }
        total += n * mult
        parts += 1
    }
    return parts > 0 ? total : nil
}

/// Jiggle interval limits: 1 s … 7 days.
public func clampInterval(_ secs: Int) -> Int {
    min(max(secs, 1), 7 * 86400)
}

/// "1 h 30 min", "2 min 30 s", "45 s".
public func formatShort(_ secs: Int) -> String {
    let parts = [(secs / 86400, "d"), (secs % 86400 / 3600, "h"), (secs % 3600 / 60, "min"), (secs % 60, "s")]
        .filter { $0.0 > 0 }
        .map { "\($0.0) \($0.1)" }
    return parts.isEmpty ? "0 s" : parts.joined(separator: " ")
}

/// "2 h 15 min", "2 h", "12 min", "<1 min".
public func formatLeft(_ secs: Int) -> String {
    let mins = secs / 60
    switch (mins / 60, mins % 60) {
    case (0, 0): return "<1 min"
    case (0, let m): return "\(m) min"
    case (let h, 0): return "\(h) h"
    case (let h, let m): return "\(h) h \(m) min"
    }
}
