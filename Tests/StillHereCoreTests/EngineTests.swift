import CoreGraphics
import Foundation
import Testing
@testable import StillHereCore

final class FakeSystem: SystemPort {
    var sampleValue = InputSample(cursor: CGPoint(x: 100, y: 100), idleKey: 600, idleClick: 600, idleScroll: 600, locked: false)
    var posts = 0
    var traces: [[CGPoint]] = []
    var front = false
    var scanValue = TeamsScan.rows([direct("Анна", "a", "10:00")])
    var now: Double = 50_000
    var wall: Date = at(16, 10, 0)
    var calendar: Calendar { cal }

    func sample() -> InputSample { sampleValue }
    func postMouseMoved() { posts += 1 }
    func trace(_ points: [CGPoint]) { traces.append(points) }
    func teamsFront() -> Bool { front }
    func scanTeams() -> TeamsScan { scanValue }

    func advance(_ secs: Double) {
        now += secs
        wall = wall.addingTimeInterval(secs)
        sampleValue.idleKey += secs; sampleValue.idleClick += secs; sampleValue.idleScroll += secs
    }
}

func engine(_ edit: (inout Settings) -> Void = { _ in }) -> Engine {
    var s = Settings()
    s.onlyDuringWork = true
    edit(&s)
    return Engine(settings: s, meName: nil)
}

@Test func jiggleOnlyInsideWorkHours() {
    let e = engine(), sys = FakeSystem()
    _ = e.tick(sys)
    #expect(sys.posts == 1)
    sys.wall = at(16, 19, 0); sys.advance(120)
    _ = e.tick(sys)
    #expect(sys.posts == 1)
}

@Test func weekendNeverJiggles() {
    let e = engine(), sys = FakeSystem()
    sys.wall = at(21, 12, 0)
    _ = e.tick(sys); sys.advance(120); _ = e.tick(sys)
    #expect(sys.posts == 0)
}

@Test func endOfDayMessageOnceAt1800() {
    let e = engine(), sys = FakeSystem()
    sys.wall = at(16, 17, 59)
    _ = e.tick(sys)
    sys.advance(60)
    let out = e.tick(sys)
    #expect(out.filter { if case .animation(_, let c) = $0 { return c == Copy.endOfDay }; return false }.count == 1)
    sys.advance(60)
    #expect(e.tick(sys).isEmpty)
}

@Test func endOfDayAfterSleepingThroughSixStillSentOnce() {
    let e = engine(), sys = FakeSystem()
    sys.wall = at(16, 17, 0)
    _ = e.tick(sys)
    sys.wall = at(16, 22, 0)   // the Mac slept
    sys.advance(2)
    #expect(e.tick(sys).contains { if case .animation = $0 { return true }; return false })
}

@Test func stopTimerHoldsJiggleUntilNextWorkStart() {
    let e = engine(), sys = FakeSystem()
    e.runtime.jiggler.stopAt = sys.wall.addingTimeInterval(30)
    _ = e.tick(sys)                      // posts once
    sys.advance(60)
    #expect(e.tick(sys).contains(.text(Copy.stopTimerFired)))
    let afterStop = sys.posts
    sys.advance(120); _ = e.tick(sys)
    #expect(sys.posts == afterStop)      // held for the rest of the day
    #expect(e.runtime.settings.jiggle)   // master switch untouched
    sys.wall = at(17, 9, 5); sys.advance(120)
    _ = e.tick(sys)
    #expect(sys.posts == afterStop + 1)  // back next morning
}

@Test func notificationsFollowNotifyWhenAndWorkHours() {
    let e = engine { $0.notifyWhen = .away }, sys = FakeSystem()
    _ = e.tick(sys)
    sys.scanValue = .rows([direct("Анна", "Привет", "10:01")]); sys.advance(2)
    #expect(e.tick(sys).contains(.text("▚ анна:\nПривет")))
    sys.wall = at(16, 19, 0); sys.scanValue = .rows([direct("Анна", "вечер", "19:00")]); sys.advance(2)
    #expect(!e.tick(sys).contains { if case .text(let t) = $0 { return t.contains("вечер") }; return false })
}

@Test func recentKeepsLastFiveMessages() {
    let e = engine { $0.notifyWhen = .always }, sys = FakeSystem()
    _ = e.tick(sys)
    for i in 1...7 {
        sys.scanValue = .rows([direct("Анна", "m\(i)", "10:0\(i)")]); sys.advance(2)
        _ = e.tick(sys)
    }
    #expect(e.recent.map(\.text) == ["m7", "m6", "m5", "m4", "m3"])
    #expect(e.recent[0].head == "анна")
}

@Test func lockedStopsJiggle() {
    let e = engine(), sys = FakeSystem()
    sys.sampleValue.locked = true
    _ = e.tick(sys)
    #expect(sys.posts == 0)
}

@Test func ownCursorPatternDoesNotMakeYouPresent() {
    let e = engine { $0.moveCursor = true; $0.pattern = .circle }, sys = FakeSystem()
    _ = e.tick(sys)
    #expect(sys.traces.count == 1)
    sys.sampleValue.cursor = CGPoint(x: 103, y: 95); sys.advance(1)
    _ = e.tick(sys)
    #expect(e.presence.away)
}

@Test func startOutsideWorkHoursJigglesUntilNextWorkStart() {
    let e = engine(), sys = FakeSystem()
    sys.wall = at(16, 20, 0)
    _ = e.tick(sys)
    #expect(sys.posts == 0)
    e.startJiggle(wall: sys.wall, calendar: cal)
    sys.advance(120); _ = e.tick(sys)
    #expect(sys.posts == 1)
    #expect(e.status(wall: sys.wall, calendar: cal).jiggle)
}

@Test func stopFromMenuHoldsUntilNextWorkStart() {
    let e = engine(), sys = FakeSystem()
    _ = e.tick(sys)
    #expect(sys.posts == 1)
    e.stopJiggle(wall: sys.wall, calendar: cal)
    sys.advance(120); _ = e.tick(sys)
    #expect(sys.posts == 1)
    #expect(!e.status(wall: sys.wall, calendar: cal).jiggle)
    #expect(e.runtime.settings.jiggle)
    sys.wall = at(17, 9, 5); sys.advance(120); _ = e.tick(sys)
    #expect(sys.posts == 2)
}

@Test func startClearsHoldAndTurnsMasterOn() {
    let e = engine { $0.jiggle = false }, sys = FakeSystem()
    e.stopJiggle(wall: sys.wall, calendar: cal)
    e.startJiggle(wall: sys.wall, calendar: cal)
    _ = e.tick(sys)
    #expect(sys.posts == 1 && e.runtime.settings.jiggle)
}

@Test func stopWithoutWorkHoursTurnsMasterOff() {
    let e = engine { $0.workHours.enabled = false }, sys = FakeSystem()
    e.stopJiggle(wall: sys.wall, calendar: cal)
    #expect(!e.runtime.settings.jiggle)
}

@Test func endOfDayAnimationUsesTheChosenMascot() {
    let e = engine { $0.icon = .frog }, sys = FakeSystem()
    sys.wall = at(16, 17, 59); _ = e.tick(sys); sys.advance(60)
    let gif = e.tick(sys).compactMap { o -> Data? in if case .animation(let g, _) = o { return g }; return nil }.first
    #expect(gif == GIF.make(IconStyle.frog.sprite(active: false)))
}

final class CountingSystem: SystemPort {
    let inner = FakeSystem()
    var scans = 0
    func sample() -> InputSample { inner.sample() }
    func postMouseMoved() { inner.postMouseMoved() }
    func trace(_ points: [CGPoint]) { inner.trace(points) }
    func teamsFront() -> Bool { inner.teamsFront() }
    func scanTeams() -> TeamsScan { scans += 1; return inner.scanTeams() }
    var now: Double { inner.now }
    var wall: Date { inner.wall }
    var calendar: Calendar { inner.calendar }
}

@Test func messagingOffStillJigglesButNeverReadsTeamsOrSends() {
    let e = Engine(settings: Settings(), meName: nil, messaging: false), sys = CountingSystem()
    sys.inner.wall = at(16, 17, 59)
    #expect(e.tick(sys).isEmpty)
    sys.inner.advance(120)
    #expect(e.tick(sys).isEmpty)
    #expect(sys.scans == 0)
    #expect(sys.inner.posts >= 1)
    #expect(e.recent.isEmpty)
}

@Test func messagingIsOffInThisBuild() {
    #expect(Features.messaging == false)
}
