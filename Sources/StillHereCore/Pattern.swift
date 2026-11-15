import CoreGraphics
import Foundation

/// Delay between points of a traced cursor pattern (slow and calm).
public let patternStepInterval: Double = 0.045

private let circleSteps = 32
private let starPoints = 5
private let starInner: CGFloat = 0.45
private let edgeSteps = 3

/// Points to move through; every path starts and ends at `start`. Circle
/// and star sit on top of the cursor, with the cursor at their lowest point.
public func cursorPath(_ pattern: CursorPattern, from start: CGPoint, radius: CGFloat) -> [CGPoint] {
    let center = CGPoint(x: start.x, y: start.y - radius)
    func at(_ angle: CGFloat, _ r: CGFloat) -> CGPoint {
        CGPoint(x: center.x + r * sin(angle), y: center.y + r * cos(angle))
    }
    var pts = [start]
    switch pattern {
    case .nudge:
        pts.append(CGPoint(x: start.x + 1, y: start.y))
    case .circle:
        for i in 1..<circleSteps {
            pts.append(at(2 * .pi * CGFloat(i) / CGFloat(circleSteps), radius))
        }
    case .star:
        let n = starPoints * 2
        func vertex(_ k: Int) -> CGPoint { at(2 * .pi * CGFloat(k) / CGFloat(n), k % 2 == 0 ? radius : radius * starInner) }
        for k in 0..<n {
            let a = vertex(k), b = vertex(k + 1)
            for s in 1...edgeSteps {
                let t = CGFloat(s) / CGFloat(edgeSteps)
                pts.append(s == edgeSteps ? b : CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
            }
        }
        pts.removeLast() // the last vertex is the start point
    }
    pts.append(start)
    return pts
}
