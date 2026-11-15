import Testing
@testable import StillHereCore

func direct(_ chat: String, _ text: String, _ time: String) -> ChatRow {
    ChatRow(chat: chat, kind: .direct, sender: chat, text: text, time: time)
}

func group(_ chat: String, _ sender: String?, _ text: String, _ time: String) -> ChatRow {
    ChatRow(chat: chat, kind: .group, sender: sender, text: text, time: time)
}

func baseline(_ rows: [ChatRow]) -> Tracker {
    let t = Tracker(meName: "Jane Doe")
    #expect(t.observe(rows).isEmpty)
    return t
}

@Test func firstObserveSilent() { #expect(Tracker(meName: nil).observe([direct("Анна", "Привет", "10:15")]).isEmpty) }

@Test func changedPreviewNotifiesOnce() {
    let t = baseline([direct("Анна", "Привет", "10:15")])
    let now = [direct("Анна", "Ты тут?", "10:17")]
    #expect(t.observe(now) == [TeamsMessage(chat: "Анна", sender: "Анна", text: "Ты тут?")])
    #expect(t.observe(now).isEmpty)
}

@Test func unchangedSilent() {
    let rows = [direct("Анна", "Привет", "10:15")]
    #expect(baseline(rows).observe(rows).isEmpty)
}

@Test func sameTextNewTimeNotifies() { #expect(baseline([direct("Анна", "ок", "10:15")]).observe([direct("Анна", "ок", "10:16")]).count == 1) }

@Test func ownSkipped() {
    var own = direct("Анна", "Да", "10:16"); own.own = true; own.sender = nil
    #expect(baseline([direct("Анна", "Привет", "10:15")]).observe([own]).isEmpty)
}

@Test func mutedSkipped() {
    var muted = group("Планёрка", "Ирина", "b", "09:05"); muted.muted = true
    #expect(baseline([group("Планёрка", "Ирина", "a", "09:00")]).observe([muted]).isEmpty)
}

@Test func systemSkipped() { #expect(baseline([group("Встреча", "Олег", "a", "08:00")]).observe([group("Встреча", nil, "Recording is ready", "08:30")]).isEmpty) }

@Test func emptyTextSkipped() { #expect(baseline([direct("Вера", "", "11.11")]).observe([direct("Вера", "", "12.11")]).isEmpty) }

@Test func senderEqualToMeNameSkipped() { #expect(baseline([group("Склад", "Олег", "a", "10:00")]).observe([group("Склад", "jane doe", "b", "10:01")]).isEmpty) }

@Test func newChatFirstSeenSilent() {
    let t = baseline([direct("Анна", "Привет", "10:15")])
    #expect(t.observe([direct("Анна", "Привет", "10:15"), direct("Борис", "Новый", "10:20")]).isEmpty)
}

@Test func chatReappearingUnchangedSilent() {
    let t = baseline([direct("Анна", "a", "10:15"), direct("Борис", "b", "10:16")])
    #expect(t.observe([direct("Анна", "a", "10:15")]).isEmpty)
    #expect(t.observe([direct("Анна", "a", "10:15"), direct("Борис", "b", "10:16")]).isEmpty)
}

@Test func chatReappearingChangedNotifies() {
    let t = baseline([direct("Анна", "a", "10:15"), direct("Борис", "b", "10:16")])
    _ = t.observe([direct("Анна", "a", "10:15")])
    let out = t.observe([direct("Борис", "c", "10:30"), direct("Анна", "a", "10:15")])
    #expect(out.map(\.text) == ["c"])
}

@Test func rebaselineSilencesNextObserve() {
    let t = baseline([direct("Анна", "a", "10:15")])
    t.rebaseline()
    #expect(t.observe([direct("Анна", "b", "10:20")]).isEmpty)
    #expect(t.observe([direct("Анна", "c", "10:21")]).count == 1)
}
