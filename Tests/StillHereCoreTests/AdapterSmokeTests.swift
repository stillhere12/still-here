import Testing
@testable import StillHereCore

@Test func cursorIsFinite() { let p = Input.cursor(); #expect(p.x.isFinite && p.y.isFinite) }
@Test func idleNonNegative() { for k in InputKind.allCases { #expect(Input.idleSeconds(k) >= 0) } }
@Test func screenLockedReturns() { _ = Input.screenLocked() }
@Test func sleepAssertionHoldsAndReleases() { var a = SleepAssertion.hold(reason: "still here smoke test"); #expect(a != nil); a = nil }
@Test func launchArgumentsCarryFlag() {
    #expect(Teams.launchArguments == ["--env", "WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--force-renderer-accessibility", "-a", "Microsoft Teams"])
}
@Test func scanReturnsAVariant() {
    switch Teams.scan() { case .notRunning, .noAccess, .rows: break }
}
