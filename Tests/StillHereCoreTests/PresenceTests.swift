import CoreGraphics
import Testing
@testable import StillHereCore

func idle(_ secs: Double, at cursor: CGPoint = CGPoint(x: 100, y: 100), locked: Bool = false) -> InputSample {
    InputSample(cursor: cursor, idleKey: secs, idleClick: secs, idleScroll: secs, locked: locked)
}

let t0: Double = 10_000

@Test func presentAtStart() { #expect(!Presence(awayAfter: 180).update(idle(5), now: t0).away) }

@Test func awayAfterThreeMinutes() {
    let p = Presence(awayAfter: 180)
    _ = p.update(idle(0), now: t0)
    #expect(!p.update(idle(170), now: t0 + 170).away)
    #expect(p.update(idle(180), now: t0 + 180).away)
}

@Test func keyClickScrollReturnPresent() {
    for which in 0..<3 {
        let p = Presence(awayAfter: 180)
        _ = p.update(idle(0), now: t0)
        #expect(p.update(idle(600), now: t0 + 600).away)
        var s = idle(600)
        switch which { case 0: s.idleKey = 1; case 1: s.idleClick = 1; default: s.idleScroll = 1 }
        #expect(!p.update(s, now: t0 + 602).away)
    }
}

@Test func cursorMoveReturnsPresent() {
    let p = Presence(awayAfter: 180)
    _ = p.update(idle(0), now: t0)
    #expect(p.update(idle(600), now: t0 + 600).away)
    #expect(!p.update(idle(602, at: CGPoint(x: 300, y: 120)), now: t0 + 602).away)
}

@Test func ownPatternWithinIgnoreWindowDoesNotCount() {
    let p = Presence(awayAfter: 180)
    _ = p.update(idle(0), now: t0)
    #expect(p.update(idle(600), now: t0 + 600).away)
    #expect(p.update(idle(601, at: CGPoint(x: 101, y: 100)), now: t0 + 600.5, ignoreCursorUntil: t0 + 601).away)
    #expect(p.update(idle(602), now: t0 + 602, ignoreCursorUntil: t0 + 601).away)
}

@Test func lockedIsAwayImmediately() { #expect(Presence(awayAfter: 180).update(idle(0, locked: true), now: t0).away) }

@Test func idleForReportsTimeSinceRealInput() {
    let p = Presence(awayAfter: 180)
    _ = p.update(idle(0), now: t0)
    #expect(p.update(idle(400), now: t0 + 400).idleFor == 400)
}
