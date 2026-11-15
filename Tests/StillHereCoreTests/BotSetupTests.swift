import Foundation
import Testing
@testable import StillHereCore

let fakeToken = "1234567890:AAFakeFakeFakeFakeFakeFakeFakeFake123"

@Test func getMeOK() {
    #expect(parseGetMe(Data(#"{"ok":true,"result":{"id":1,"is_bot":true,"first_name":"T","username":"example_test_bot"}}"#.utf8)) == "example_test_bot")
}

@Test func getMeError() {
    #expect(parseGetMe(Data(#"{"ok":false,"error_code":401,"description":"Unauthorized"}"#.utf8)) == nil)
    #expect(parseGetMe(Data("garbage".utf8)) == nil)
}

@Test func findChatLatestPrivate() {
    let body = #"{"ok":true,"result":[{"update_id":1,"message":{"chat":{"id":11,"type":"private","first_name":"Old"},"text":"hi"}},{"update_id":2,"message":{"chat":{"id":-500,"type":"group","title":"G"},"text":"x"}},{"update_id":3,"message":{"chat":{"id":777,"type":"private","first_name":"Jane","last_name":"Doe"},"text":"hello"}}]}"#
    #expect(findChat(Data(body.utf8)) == FoundChat(id: 777, name: "Jane Doe"))
}

@Test func findChatNone() {
    #expect(findChat(Data(#"{"ok":true,"result":[]}"#.utf8)) == nil)
}

@Test func tokenShape() {
    #expect(looksLikeToken(fakeToken))
    #expect(!looksLikeToken("hello"))
    #expect(!looksLikeToken("123:short"))
    #expect(!looksLikeToken(" " + fakeToken))
}
