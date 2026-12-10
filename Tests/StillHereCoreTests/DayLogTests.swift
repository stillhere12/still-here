import Foundation
import Testing
@testable import StillHereCore

/// A day like the Overview's sample: away 11:02–11:20 (9 nudges),
/// 13:10–14:40 (45) and since 15:31 (7 so far).
private func sampleDay() -> DayLog {
    var log = DayLog()
    let stretches: [(start: (Int, Int), back: (Int, Int)?, nudges: Int)] = [
        ((11, 2), (11, 21), 9), ((13, 10), (14, 41), 45), ((15, 31), nil, 7),
    ]
    for s in stretches {
        let start = at(16, s.start.0, s.start.1)
        for k in 1...s.nudges {
            let wall = start.addingTimeInterval(Double(k * 120))
            log.nudged(at: wall, idleFor: wall.timeIntervalSince(start), calendar: cal)
        }
        if let back = s.back { log.cameBack(at: at(16, back.0, back.1)) }
    }
    return log
}

@Test func nudgesInOneStretchAwayAddUp() {
    var log = DayLog()
    log.nudged(at: at(16, 11, 4), idleFor: 120, calendar: cal)
    log.nudged(at: at(16, 11, 6), idleFor: 240, calendar: cal)
    log.nudged(at: at(16, 11, 8), idleFor: 361, calendar: cal)
    #expect(log.stretches.count == 1)
    #expect(log.stretches[0].start == at(16, 11, 2))
    #expect(log.stretches[0].nudges == 3)
    #expect(log.current?.lastNudge == at(16, 11, 8))
    #expect(log.total == 3)
}

@Test func comingBackClosesTheStretchAndTheNextOneIsNew() {
    var log = DayLog()
    log.nudged(at: at(16, 11, 4), idleFor: 120, calendar: cal)
    log.cameBack(at: at(16, 11, 5))
    #expect(log.current == nil)
    #expect(log.stretches[0].end == at(16, 11, 5))
    log.nudged(at: at(16, 13, 12), idleFor: 120, calendar: cal)
    #expect(log.stretches.count == 2)
    #expect(log.stretches[1].start == at(16, 13, 10))
    #expect(log.total == 2)
}

@Test func aReturnBetweenTwoLooksStillSplitsTheStretches() {
    var log = DayLog()
    log.nudged(at: at(16, 11, 4), idleFor: 120, calendar: cal)
    // No look in between, but the last input moved from 11:02 to 11:30.
    log.nudged(at: at(16, 11, 32), idleFor: 120, calendar: cal)
    #expect(log.stretches.count == 2)
    #expect(log.stretches[0].end == at(16, 11, 30))
    #expect(log.stretches[1].isOpen)
}

@Test func comingBackWithNothingOpenChangesNothing() {
    var log = sampleDay()
    log.cameBack(at: at(16, 15, 50))
    let closed = log
    log.cameBack(at: at(16, 15, 55))
    #expect(log == closed)
}

@Test func aNewDayStartsAnEmptyLog() {
    var log = sampleDay()
    log.roll(to: at(17, 8, 55), calendar: cal)
    #expect(log.stretches.isEmpty)
    #expect(log.firstSeen == at(17, 8, 55))
    #expect(log.day == cal.startOfDay(for: at(17, 8, 55)))
}

@Test func aStretchFromYesterdayStartsAtMidnight() {
    var log = DayLog()
    log.nudged(at: at(17, 0, 2), idleFor: 600, calendar: cal)
    #expect(log.stretches[0].start == cal.startOfDay(for: at(17, 0, 2)))
}

@Test func aStretchThatTookInACoffeeBreakSaysSo() {
    var log = DayLog()
    log.nudged(at: at(16, 9, 32), idleFor: 120, calendar: cal)
    log.cameBack(at: at(16, 9, 40))
    // Away at 10:28, a break at 10:30 pauses the nudges, they resume at 10:45.
    log.breakBegan(at: at(16, 10, 30))
    log.nudged(at: at(16, 10, 45), idleFor: 17 * 60, calendar: cal)
    #expect(!log.hadBreak(log.stretches[0]))
    #expect(log.hadBreak(log.stretches[1]))
    let frames = StripPlan.frames(day: log, clockIn: at(16, 9, 0), now: at(16, 10, 46), slots: 4, active: true, calendar: cal)
    #expect(frames.count == 3)
    #expect(frames[2].line == "Coffee, I hope.")
    log.roll(to: at(17, 9, 0), calendar: cal)
    #expect(log.breaks.isEmpty)
}

@Test func aLogSavedBeforeBreaksWereKeptStillLoads() throws {
    let old = #"{"day":0,"firstSeen":10,"stretches":[{"start":20,"lastNudge":140,"nudges":1,"coffee":false}]}"#
    let log = try JSONDecoder().decode(DayLog.self, from: Data(old.utf8))
    #expect(log.stretches.count == 1)
    #expect(log.breaks.isEmpty)
}

@Test func theStripTellsTheSampleDay() {
    let frames = StripPlan.frames(day: sampleDay(), clockIn: at(16, 9, 0), now: at(16, 15, 45), slots: 4, active: true, calendar: cal)
    #expect(frames.map(\.time) == ["09:00", "11:02", "13:10", "15:31–now"])
    #expect(frames.map(\.line) == ["Clocked in.", "Out? I’ll keep count.", "Long lunch.", "Here we go again."])
    #expect(frames.map(\.caption) == ["No nudges yet", "+9 nudges", "+45 nudges", "+7 so far, 61 today"])
    #expect(frames.map(\.marksBefore) == [0, 0, 9, 54])
    #expect(frames.map(\.marks) == [0, 9, 54, 61])
    #expect(frames.map(\.live) == [false, false, false, true])
}

@Test func olderStretchesStayOnTheWallWhenTheyLeaveTheStrip() {
    var log = DayLog()
    for (h, n) in [(10, 2), (11, 3), (13, 4), (15, 1), (16, 5)] {
        let start = at(16, h, 0)
        for k in 1...n {
            let wall = start.addingTimeInterval(Double(k * 120))
            log.nudged(at: wall, idleFor: wall.timeIntervalSince(start), calendar: cal)
        }
        log.cameBack(at: start.addingTimeInterval(Double(n * 120 + 30)))
    }
    let frames = StripPlan.frames(day: log, clockIn: at(16, 9, 0), now: at(16, 17, 0), slots: 4, active: true, calendar: cal)
    // Back at the Mac: the strip ends on the present, so two stretches fit.
    #expect(frames.map(\.time) == ["09:00", "15:00", "16:00", "17:00"])
    #expect(frames[1].marksBefore == 9)
    #expect(frames[1].caption == "+1 nudge")
    #expect(frames[2].marks == 15)
    #expect(frames[3].kind == .now)
    #expect(frames[3].line == "Welcome back.")
    #expect(frames[3].caption == "15 nudges today")
    #expect(frames[3].marksBefore == 15 && frames[3].marks == 15)
    #expect(frames[3].live)
}

@Test func aQuietDayIsClockingInAndNow() {
    let frames = StripPlan.frames(day: DayLog(), clockIn: at(16, 9, 0), now: at(16, 10, 30), slots: 4, active: true, calendar: cal)
    #expect(frames.map(\.kind) == [.clockIn, .now])
    #expect(frames.map(\.time) == ["09:00", "10:30"])
    #expect(frames[1].line == "All quiet so far.")
    #expect(frames[1].caption == "No nudges today")
}

@Test func theLastFrameSaysWhenStillHereRests() {
    var log = DayLog()
    log.nudged(at: at(16, 11, 4), idleFor: 120, calendar: cal)
    log.cameBack(at: at(16, 11, 5))
    let off = StripPlan.frames(day: log, clockIn: at(16, 9, 0), now: at(16, 12, 0), slots: 4, active: false, calendar: cal)
    #expect(off.last?.line == "Off the clock.")
    #expect(off.last?.caption == "1 nudge today")
    let coffee = StripPlan.frames(day: log, clockIn: at(16, 9, 0), now: at(16, 12, 0), slots: 4, active: false, onBreak: true, calendar: cal)
    #expect(coffee.last?.line == "Coffee break.")
}

@Test func seasonsFollowTheMonthAndFlipSouth() {
    #expect(Season.at(at(16, 12, 0), calendar: cal) == .autumn)
    let dec = cal.date(from: DateComponents(year: 2026, month: 12, day: 10))!
    let apr = cal.date(from: DateComponents(year: 2026, month: 4, day: 10))!
    let jul = cal.date(from: DateComponents(year: 2026, month: 7, day: 10))!
    #expect(Season.at(dec, calendar: cal) == .winter)
    #expect(Season.at(apr, calendar: cal) == .spring)
    #expect(Season.at(jul, calendar: cal) == .summer)
    #expect(Season.at(dec, calendar: cal, southern: true) == .summer)
    #expect(Season.at(apr, calendar: cal, southern: true) == .autumn)
}

@Test func theDayLogSurvivesARoundTripThroughJSON() throws {
    let log = sampleDay()
    let back = try JSONDecoder().decode(DayLog.self, from: JSONEncoder().encode(log))
    #expect(back == log)
}

@Test func theDayBeginsAtTheScheduleElseWhenStillHereFirstSawIt() {
    var log = DayLog()
    log.roll(to: at(16, 8, 40), calendar: cal)
    #expect(StripPlan.clockIn(day: log, workHours: WorkHours(), now: at(16, 15, 45), calendar: cal) == at(16, 9, 0))
    // Before the schedule's start, and on a day off, the first look counts.
    #expect(StripPlan.clockIn(day: log, workHours: WorkHours(), now: at(16, 8, 50), calendar: cal) == at(16, 8, 40))
    #expect(StripPlan.clockIn(day: log, workHours: WorkHours(enabled: false), now: at(16, 15, 45), calendar: cal) == at(16, 8, 40))
    var weekend = DayLog()
    weekend.roll(to: at(21, 11, 15), calendar: cal)
    #expect(StripPlan.clockIn(day: weekend, workHours: WorkHours(), now: at(21, 12, 0), calendar: cal) == at(21, 11, 15))
}

@Test func aDayOffSaysSo() {
    let frames = StripPlan.frames(day: DayLog(), clockIn: at(21, 11, 15), now: at(21, 12, 0), slots: 3, active: false,
                                  dayOff: true, calendar: cal)
    #expect(frames.count == 2)
    #expect(frames[0].line == "Day off.")
    #expect(frames[1].line == "Off the clock.")
}
