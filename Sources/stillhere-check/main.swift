import AppKit
import Foundation
import ImageIO
import StillHereCore
import UniformTypeIdentifiers

func writePNG(_ img: CGImage, _ url: URL) {
    guard let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(d, img, nil)
    CGImageDestinationFinalize(d)
}

/// Live checks that never print message text.
let args = CommandLine.arguments.dropFirst()

switch args.first {
case "scan":
    let start = Date()
    let scan = Teams.scan()
    let ms = Int(Date().timeIntervalSince(start) * 1000)
    switch scan {
    case .notRunning: print("not running (\(ms) ms)")
    case .noAccess: print("no access (\(ms) ms)")
    case .rows(let rows):
        let own = rows.filter(\.own).count, muted = rows.filter(\.muted).count, withSender = rows.filter { $0.sender != nil }.count
        print("readable, rows: \(rows.count) (own \(own), muted \(muted), with sender \(withSender)) in \(ms) ms")
    }
case "jiggle":
    let pattern = args.firstIndex(of: "--pattern").flatMap { i in args.dropFirst(args.distance(from: args.startIndex, to: i) + 1).first }.flatMap(CursorPattern.init(rawValue:))
    print("Leave the mouse and keyboard alone for a few seconds…")
    let deadline = Date().addingTimeInterval(120)
    while (Input.hidIdleSeconds() ?? 0) < 5 {
        if Date() > deadline { print("no 5 s of idle within 2 min"); exit(2) }
        Thread.sleep(forTimeInterval: 0.5)
    }
    let before = (Input.hidIdleSeconds() ?? -1, Input.cursor())
    var elapsed = 0.0
    if let pattern {
        let pts = cursorPath(pattern, from: before.1, radius: 10)
        let t = Date()
        Input.trace(pts)
        elapsed = Date().timeIntervalSince(t)
        print(String(format: "pattern %@: %d points in %.2f s", pattern.rawValue, pts.count, Date().timeIntervalSince(t)))
    } else {
        Input.postMouseMoved()
    }
    Thread.sleep(forTimeInterval: 0.3)
    let after = (Input.hidIdleSeconds() ?? -1, Input.cursor())
    print(String(format: "idle before %.1f s, after %.1f s; cursor before %@, after %@", before.0, after.0, "\(before.1)", "\(after.1)"))
    // Idle is reset at the start of a pattern; allow for its duration.
    let ok = after.0 < elapsed + 1 && before.1 == after.1
    print("idle reset and cursor back: \(ok)")
    exit(ok ? 0 : 1)
case "make-icon":
    // Writes <dir>/AppIcon.iconset with every size iconutil expects.
    let dir = URL(fileURLWithPath: args.dropFirst().first ?? ".").appendingPathComponent("AppIcon.iconset")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    for base in [16, 32, 128, 256, 512] {
        for (mult, suffix) in [(1, ""), (2, "@2x")] {
            if let img = AppIcon.render(pixels: base * mult) {
                writePNG(img, dir.appendingPathComponent("icon_\(base)x\(base)\(suffix).png"))
            }
        }
    }
    print("wrote \(dir.path)")
case "preview":
    // Writes enlarged sprite sheets and the 512 px icon for a visual check.
    let dir = URL(fileURLWithPath: args.dropFirst().first ?? ".")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let sheets: [(String, PixelSprite)] = [("cat-dance", Sprites.catDance), ("cat-sleep", Sprites.catSleep), ("ghost", Sprites.ghostBob), ("frog", Sprites.frogHop), ("bunny", Sprites.bunnyTwitch), ("owl", Sprites.owlBlink), ("sprout", Sprites.sproutSway), ("rest", PixelSprite.sheet([Sprites.frogRest, Sprites.bunnyRest, Sprites.sproutRest])), ("dot", Sprites.dotBreath)]
    for (name, s) in sheets {
        let scale = 12, gap = 6
        let w = s.frames.count * (s.width * scale + gap)
        guard let ctx = CGContext(data: nil, width: w, height: s.height * scale, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { continue }
        ctx.setFillColor(Palette.paper); ctx.fill(CGRect(x: 0, y: 0, width: w, height: s.height * scale))
        for i in s.frames.indices {
            if let img = PixelArt.cgImage(s, frame: i, scale: scale, fg: Palette.ink, bg: Palette.mist) {
                ctx.draw(img, in: CGRect(x: i * (s.width * scale + gap), y: 0, width: s.width * scale, height: s.height * scale))
            }
        }
        if let img = ctx.makeImage() { writePNG(img, dir.appendingPathComponent("\(name).png")) }
    }
    if let icon = AppIcon.render(pixels: 512) { writePNG(icon, dir.appendingPathComponent("app-icon.png")) }
    print("wrote \(dir.path)")
default:
    print("usage: stillhere-check scan | jiggle [--pattern nudge|circle|star] | make-icon <dir>")
}
