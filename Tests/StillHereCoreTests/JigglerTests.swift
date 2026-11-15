import Foundation
import Testing
@testable import StillHereCore

func cfg(_ enabled: Bool = true, move: Bool = false) -> JiggleConfig { JiggleConfig(enabled: enabled, interval: 60, moveCursor: move) }
let wall0 = Date(timeIntervalSince1970: 1_800_000_000)

@Test func disabledDoesNothing() { #expect(Jiggler().decide(cfg(false), wall: wall0, now: t0, realIdle: 120, locked: false) == .none) }
@Test func activeUserDoesNothing() { #expect(Jiggler().decide(cfg(), wall: wall0, now: t0, realIdle: 10, locked: false) == .none) }
@Test func idleUserGetsPost() { #expect(Jiggler().decide(cfg(), wall: wall0, now: t0, realIdle: 120, locked: false) == .post) }

@Test func noSecondPostBeforeInterval() {
    let j = Jiggler()
    #expect(j.decide(cfg(), wall: wall0, now: t0, realIdle: 120, locked: false) == .post)
    #expect(j.decide(cfg(), wall: wall0, now: t0 + 30, realIdle: 120, locked: false) == .none)
    #expect(j.decide(cfg(), wall: wall0, now: t0 + 60, realIdle: 120, locked: false) == .post)
}

@Test func moveCursorGivesPostAndMove() { #expect(Jiggler().decide(cfg(move: true), wall: wall0, now: t0, realIdle: 120, locked: false) == .postAndMove) }
@Test func lockedDoesNothing() { #expect(Jiggler().decide(cfg(), wall: wall0, now: t0, realIdle: 120, locked: true) == .none) }

@Test func stopTimerFiresOnceByWallClock() {
    let j = Jiggler()
    j.stopAt = wall0.addingTimeInterval(7200)
    #expect(j.decide(cfg(), wall: wall0, now: t0, realIdle: 120, locked: false) == .post)
    #expect(j.decide(cfg(), wall: wall0.addingTimeInterval(3 * 3600), now: t0 + 1, realIdle: 120, locked: false) == .stopTimerFired)
    #expect(j.stopAt == nil)
    #expect(j.decide(cfg(false), wall: wall0.addingTimeInterval(3 * 3600), now: t0 + 1, realIdle: 120, locked: false) != .stopTimerFired)
}

@Test func cancelStopTimer() {
    let j = Jiggler()
    j.stopAt = wall0.addingTimeInterval(60)
    j.stopAt = nil
    #expect(j.decide(cfg(), wall: wall0.addingTimeInterval(120), now: t0, realIdle: 120, locked: false) == .post)
}
