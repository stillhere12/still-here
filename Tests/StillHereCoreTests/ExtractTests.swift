import Foundation
import Testing
@testable import StillHereCore

func fixtureTree() throws -> AXNode {
    let url = try #require(Bundle.module.url(forResource: "teams_tree", withExtension: "json", subdirectory: "Fixtures"))
    return try JSONDecoder().decode(AXNode.self, from: Data(contentsOf: url))
}

func fixtureRows() throws -> [ChatRow] {
    try #require(extractChatRows(try fixtureTree()))
}

@Test func extractsSixRowsInOrder() throws {
    #expect(try fixtureRows().map(\.chat) == ["Анна Смирнова (Contoso)", "Борис Ким (Contoso)", "Склад Север", "Планёрка", "Еженедельная встреча", "Вера Ли (Contoso)"])
}

@Test func directRow() throws {
    let r = try fixtureRows()[0]
    #expect(r.kind == .direct)
    #expect(r.sender == "Анна Смирнова (Contoso)")
    #expect(r.text == "Привет, ты на месте?")
    #expect(r.time == "10:15")
    #expect(!r.own && !r.muted)
}

@Test func ownRow() throws {
    let r = try fixtureRows()[1]
    #expect(r.own)
    #expect(r.text == "Да, сейчас")
    #expect(r.sender == nil)
}

@Test func groupRow() throws {
    let r = try fixtureRows()[2]
    #expect(r.kind == .group)
    #expect(r.sender == "Олег")
    #expect(r.text == "Отчёт готов")
}

@Test func mutedMeetingRow() throws {
    let r = try fixtureRows()[3]
    #expect(r.kind == .meeting)
    #expect(r.muted)
    #expect(r.sender == "Ирина")
}

@Test func systemPreviewHasNoSender() throws {
    let r = try fixtureRows()[4]
    #expect(r.sender == nil)
    #expect(r.text == "Recording is ready")
    #expect(!r.own)
}

@Test func rowWithoutPreviewHasEmptyText() throws {
    let r = try fixtureRows()[5]
    #expect(r.text == "")
    #expect(r.time == "11.11")
}

@Test func sectionRowsSkipped() throws {
    #expect(try fixtureRows().allSatisfy { $0.chat != "Chats" })
}

@Test func noChatsOutlineGivesNil() {
    #expect(extractChatRows(AXNode(role: "AXWindow")) == nil)
}
