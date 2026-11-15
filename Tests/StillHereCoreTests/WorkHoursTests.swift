import Foundation
import Testing
@testable import StillHereCore

let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Minsk")!
    return c
}()

/// 2026-11-16 is a Monday.
func at(_ day: Int, _ h: Int, _ m: Int) -> Date {
    cal.date(from: DateComponents(year: 2026, month: 11, day: day, hour: h, minute: m))!
}

@Test func mondayInsideIsWorking() {
    #expect(WorkHours().isWorking(at: at(16, 10, 0), calendar: cal))
    #expect(WorkHours().isWorking(at: at(16, 9, 0), calendar: cal))
}

@Test func mondayBeforeStartAndAtEndNotWorking() {
    #expect(!WorkHours().isWorking(at: at(16, 8, 59), calendar: cal))
    #expect(!WorkHours().isWorking(at: at(16, 18, 0), calendar: cal))
}

@Test func saturdayNotWorking() {
    #expect(!WorkHours().isWorking(at: at(21, 12, 0), calendar: cal))
}

@Test func endOfWorkIsToday1800() {
    #expect(WorkHours().endOfWork(after: at(16, 10, 0), calendar: cal) == at(16, 18, 0))
    #expect(WorkHours().endOfWork(after: at(16, 19, 0), calendar: cal) == nil)
}

@Test func nextStartFromFridayEveningIsMonday0900() {
    #expect(WorkHours().nextStart(after: at(20, 19, 0), calendar: cal) == at(23, 9, 0))
    #expect(WorkHours().nextStart(after: at(16, 7, 0), calendar: cal) == at(16, 9, 0))
    #expect(WorkHours().nextStart(after: at(16, 10, 0), calendar: cal) == at(17, 9, 0))
}

@Test func sameEveryDayUsesMondayHours() {
    var w = WorkHours()
    w.days[0] = DayHours(on: true, start: 8 * 60, end: 17 * 60)
    w.days[2] = DayHours(on: true, start: 12 * 60, end: 13 * 60)
    #expect(w.isWorking(at: at(18, 8, 30), calendar: cal))   // Wednesday uses Monday's 08:00–17:00
    #expect(!w.isWorking(at: at(18, 17, 30), calendar: cal))
}

@Test func perDayHoursWhenNotSame() {
    var w = WorkHours()
    w.sameEveryDay = false
    w.days[2] = DayHours(on: true, start: 12 * 60, end: 13 * 60)
    #expect(!w.isWorking(at: at(18, 10, 0), calendar: cal))
    #expect(w.isWorking(at: at(18, 12, 30), calendar: cal))
    #expect(w.isWorking(at: at(17, 10, 0), calendar: cal))  // Tuesday keeps 09:00–18:00
}

@Test func disabledMeansAlwaysWorking() {
    var w = WorkHours()
    w.enabled = false
    #expect(w.isWorking(at: at(21, 3, 0), calendar: cal))
    #expect(w.endOfWork(after: at(21, 3, 0), calendar: cal) == nil)
    #expect(w.nextStart(after: at(21, 3, 0), calendar: cal) == nil)
}
