import Foundation
import Testing
@testable import StillHereCore

let st = StatusInfo(away: false, idleFor: 0, teams: .readable, jiggle: true, stopIn: nil, workEndsIn: nil, nextStartText: nil, notify: true, paused: false)

@Test func pauseResume() {
    let r = Runtime(settings: Settings())
    #expect(apply(.pause, to: r, wall: wall0, status: st) == Copy.paused && r.paused)
    #expect(apply(.resume, to: r, wall: wall0, status: st) == Copy.resumed && !r.paused)
}

@Test func jiggleOnOffUpdatesSettings() {
    let r = Runtime(settings: Settings())
    #expect(apply(.jiggleOff, to: r, wall: wall0, status: st) == Copy.jiggleOff && !r.settings.jiggle)
    #expect(apply(.jiggleOn, to: r, wall: wall0, status: st) == Copy.jiggleOn && r.settings.jiggle)
}

@Test func stopIn30SetsTimer() {
    let r = Runtime(settings: Settings())
    #expect(apply(.stopIn(minutes: 30), to: r, wall: wall0, status: st) == "▝ jiggle stops in 30 min")
    #expect(r.jiggler.stopAt == wall0.addingTimeInterval(1800))
}

@Test func stopIn0Cancels() {
    let r = Runtime(settings: Settings())
    _ = apply(.stopIn(minutes: 30), to: r, wall: wall0, status: st)
    #expect(apply(.stopIn(minutes: 0), to: r, wall: wall0, status: st) == Copy.timerCancelled && r.jiggler.stopAt == nil)
}

@Test func intervalSetsAndClamps() {
    let r = Runtime(settings: Settings())
    #expect(apply(.interval(seconds: 90), to: r, wall: wall0, status: st) == "▝ jiggle interval: 1 min 30 s" && r.settings.intervalSecs == 90)
    _ = apply(.interval(seconds: 0), to: r, wall: wall0, status: st)
    #expect(r.settings.intervalSecs == 1)
}

@Test func statusReturnsStatusText() { #expect(apply(.status, to: Runtime(settings: Settings()), wall: wall0, status: st) == statusText(st)) }
