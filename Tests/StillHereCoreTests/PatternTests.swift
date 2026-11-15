import CoreGraphics
import Testing
@testable import StillHereCore

let start = CGPoint(x: 500, y: 300)
func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

@Test func everyPathStartsAndEndsAtTheCursor() {
    for p in CursorPattern.allCases {
        let pts = cursorPath(p, from: start, radius: 10)
        #expect(pts.first == start && pts.last == start)
    }
}

@Test func nudgeIsOnePixelAndBack() { #expect(cursorPath(.nudge, from: start, radius: 10) == [start, CGPoint(x: 501, y: 300), start]) }

@Test func circlePointsLieOnTheRadius() {
    let pts = cursorPath(.circle, from: start, radius: 10)
    let center = CGPoint(x: 500, y: 290)
    #expect(pts.count >= 24)
    for p in pts.dropFirst().dropLast() { #expect(abs(dist(p, center) - 10) < 1e-6) }
}

@Test func starAlternatesOuterAndInnerRadius() {
    let center = CGPoint(x: 500, y: 290)
    let d = cursorPath(.star, from: start, radius: 10).dropFirst().dropLast().map { dist($0, center) }
    #expect(d.contains { abs($0 - 10) < 1e-6 } && d.contains { abs($0 - 4.5) < 1e-6 } && d.allSatisfy { $0 <= 10 + 1e-6 })
}

@Test func circleAndStarTakeAboutOneAndHalfSeconds() {
    for p in [CursorPattern.circle, .star] {
        let secs = Double(cursorPath(p, from: start, radius: 10).count) * patternStepInterval
        #expect(secs >= 1.2 && secs <= 1.8, "\(p): \(secs)")
    }
}
