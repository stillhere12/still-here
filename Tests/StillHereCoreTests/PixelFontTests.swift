import Testing
@testable import StillHereCore

@Test func everyGlyphIsFiveByEight() {
    for (c, rows) in PixelFont.glyphs {
        #expect(rows.count == 8, "\(c)")
        #expect(rows.allSatisfy { $0.count == 5 }, "\(c)")
    }
}

@Test func fontCoversLettersDigitsAndCopyPunctuation() {
    for c in "abcdefghijklmnopqrstuvwxyz0123456789 .,:·-_'!?…/@<" {
        #expect(PixelFont.glyphs[c] != nil, "\(c)")
    }
}

@Test func layoutAdvancesSixCellsPerCharacter() {
    #expect(PixelFont.layout("ab").width == 11)
    #expect(PixelFont.layout("").width == 0)
    #expect(PixelFont.key("a") == PixelFont.key("A"))
    #expect(PixelFont.layout("a→").width == 11)          // unknown character = blank advance
    #expect(PixelFont.layout("ab").cells.contains { $0.x >= 6 })
}
