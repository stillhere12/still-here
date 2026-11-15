import Foundation
import Testing
@testable import StillHereCore

func rows(_ text: String, _ time: String) -> TeamsScan { .rows([direct("Анна", text, time)]) }

let on = NotifyConfig(notify: true, when: .away, paused: false, showText: true, onlyDuringWork: false)
let awayCtx = Ctx(away: true, teamsFront: true, working: true)
let hereInTeams = Ctx(away: false, teamsFront: true, working: true)
let hereElsewhere = Ctx(away: false, teamsFront: false, working: true)

func started() -> Core {
    let c = Core(meName: nil)
    #expect(c.onScan(rows("a", "10:00"), ctx: awayCtx, cfg: on, now: t0).isEmpty)
    return c
}

@Test func rowsWhileAwayAreSent() { #expect(started().onScan(rows("Привет", "10:01"), ctx: awayCtx, cfg: on, now: t0) == ["▚ анна:\nПривет"]) }

@Test func rowsWhilePresentAreRecordedNotSent() {
    let c = started()
    #expect(c.onScan(rows("b", "10:01"), ctx: hereInTeams, cfg: on, now: t0).isEmpty)
    #expect(c.onScan(rows("b", "10:01"), ctx: awayCtx, cfg: on, now: t0).isEmpty)
}

@Test func alwaysSendsWhilePresentInTeams() {
    var cfg = on; cfg.when = .always
    #expect(started().onScan(rows("b", "10:01"), ctx: hereInTeams, cfg: cfg, now: t0).count == 1)
}

@Test func notInTeamsSendsWhenAnotherAppIsInFront() {
    var cfg = on; cfg.when = .notInTeams
    let c = started()
    #expect(c.onScan(rows("b", "10:01"), ctx: hereInTeams, cfg: cfg, now: t0).isEmpty)
    #expect(c.onScan(rows("c", "10:02"), ctx: hereElsewhere, cfg: cfg, now: t0).count == 1)
    #expect(c.onScan(rows("d", "10:03"), ctx: awayCtx, cfg: cfg, now: t0).count == 1)
}

@Test func awayModeIgnoresOtherAppInFront() { #expect(started().onScan(rows("b", "10:01"), ctx: hereElsewhere, cfg: on, now: t0).isEmpty) }

@Test func pausedOrNotifyOffSendsNothingButRecords() {
    let c = started()
    var p = on; p.paused = true
    var off = on; off.notify = false
    #expect(c.onScan(rows("b", "10:01"), ctx: awayCtx, cfg: p, now: t0).isEmpty)
    #expect(c.onScan(rows("c", "10:02"), ctx: awayCtx, cfg: off, now: t0).isEmpty)
    #expect(c.onScan(rows("c", "10:02"), ctx: awayCtx, cfg: on, now: t0).isEmpty)
}

@Test func outsideWorkHoursHoldsBackWhenOnlyDuringWork() {
    var cfg = on; cfg.onlyDuringWork = true
    let c = started()
    #expect(c.onScan(rows("b", "19:01"), ctx: Ctx(away: true, teamsFront: false, working: false), cfg: cfg, now: t0).isEmpty)
    #expect(c.onScan(rows("c", "10:01"), ctx: awayCtx, cfg: cfg, now: t0).count == 1)
}

@Test func notRunningNoticeOnce() {
    let c = started()
    #expect(c.onScan(.notRunning, ctx: awayCtx, cfg: on, now: t0) == [Copy.teamsNotRunning])
    #expect(c.onScan(.notRunning, ctx: awayCtx, cfg: on, now: t0 + 60).isEmpty)
    #expect(c.teamsStatus == .notRunning)
}

@Test func noAccessNoticeOnlyAfter30sAndOnce() {
    let c = started()
    #expect(c.onScan(.noAccess, ctx: awayCtx, cfg: on, now: t0).isEmpty)
    #expect(c.onScan(.noAccess, ctx: awayCtx, cfg: on, now: t0 + 29).isEmpty)
    #expect(c.onScan(.noAccess, ctx: awayCtx, cfg: on, now: t0 + 30) == [Copy.teamsNoAccess])
    #expect(c.onScan(.noAccess, ctx: awayCtx, cfg: on, now: t0 + 90).isEmpty)
    #expect(c.teamsStatus == .noAccess)
}

@Test func recoveryRebaselinesSilently() {
    let c = started()
    _ = c.onScan(.notRunning, ctx: awayCtx, cfg: on, now: t0)
    #expect(c.onScan(rows("changed while down", "10:30"), ctx: awayCtx, cfg: on, now: t0).isEmpty)
    #expect(c.teamsStatus == .readable)
    #expect(c.onScan(rows("next", "10:31"), ctx: awayCtx, cfg: on, now: t0).count == 1)
    #expect(c.onScan(.notRunning, ctx: awayCtx, cfg: on, now: t0).count == 1)
}

@Test func outboxKeepsUnsentOnError() async {
    let o = Outbox<String>(capacity: 50)
    o.push(["1", "2", "3"])
    var sent: [String] = []
    struct Fail: Error {}
    #expect(await o.flush { m in if m == "2" { throw Fail() }; sent.append(m) } == 1)
    #expect(o.count == 2)
    #expect(await o.flush { sent.append($0) } == 2)
    #expect(sent == ["1", "2", "3"] && o.count == 0)
}

@Test func outboxCapsAndDropsOldest() async {
    let o = Outbox<String>(capacity: 50)
    o.push((0..<60).map(String.init))
    #expect(o.count == 50)
    var first: String?
    struct Fail: Error {}
    _ = await o.flush { m in first = first ?? m; throw Fail() }
    #expect(first == "10")
}

@Test func statusTextLowercaseLines() {
    var s = StatusInfo(away: false, idleFor: 5, teams: .readable, jiggle: true, stopIn: nil, workEndsIn: 8100, nextStartText: nil, notify: true, paused: false)
    var text = statusText(s)
    #expect(text == text.lowercased())
    #expect(text.contains("at your desk") && text.contains("teams: readable") && text.contains("work ends in 2 h 15 min") && text.contains("jiggle: on"))
    s.away = true; s.idleFor = 12 * 60 + 5; s.teams = .noAccess; s.stopIn = 5400; s.workEndsIn = nil; s.nextStartText = "mon 09:00"
    text = statusText(s)
    #expect(text.contains("away 12 min") && text.contains("teams: no access") && text.contains("stops in 1 h 30 min") && text.contains("outside work hours, next start mon 09:00"))
}
