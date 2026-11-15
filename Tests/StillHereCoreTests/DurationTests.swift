import Testing
@testable import StillHereCore

@Test func parsesUnitsAndCombinations() {
    #expect(parseDuration("45s", bare: .seconds) == 45)
    #expect(parseDuration("5m", bare: .seconds) == 300)
    #expect(parseDuration("1h30m", bare: .seconds) == 5400)
    #expect(parseDuration("2d", bare: .seconds) == 2 * 86400)
    #expect(parseDuration(" 1h 15m ", bare: .seconds) == 4500)
    #expect(parseDuration("90 мин", bare: .seconds) == 5400)
    #expect(parseDuration("2ч", bare: .seconds) == 7200)
}

@Test func bareNumberUsesTheGivenUnit() {
    #expect(parseDuration("90", bare: .seconds) == 90)
    #expect(parseDuration("90", bare: .minutes) == 5400)
}

@Test func rejectsGarbage() {
    for bad in ["", "abc", "5x", "-5m", "1.5h", "m"] {
        #expect(parseDuration(bad, bare: .seconds) == nil, "\(bad)")
    }
}

@Test func intervalClampedOneSecondToSevenDays() {
    #expect(clampInterval(0) == 1)
    #expect(clampInterval(30 * 86400) == 7 * 86400)
    #expect(clampInterval(90) == 90)
}

@Test func formats() {
    #expect(formatShort(90) == "1 min 30 s")
    #expect(formatShort(5400) == "1 h 30 min")
    #expect(formatShort(45) == "45 s")
    #expect(formatLeft(5400) == "1 h 30 min")
    #expect(formatLeft(7200) == "2 h")
    #expect(formatLeft(12 * 60 + 5) == "12 min")
    #expect(formatLeft(30) == "<1 min")
}
