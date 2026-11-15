import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// A 1-bit pixel animation: each frame is `width * height` cells, 1 = lit.
public struct PixelSprite: Equatable, Sendable {
    public var width: Int
    public var height: Int
    public var frames: [[UInt8]]
    public var fps: Double

    init(fps: Double, _ frames: [[String]]) {
        width = frames[0][0].count
        height = frames[0].count
        self.frames = frames.map { rows in rows.flatMap { $0.map { $0 == "#" ? UInt8(1) : 0 } } }
        self.fps = fps
    }

    init(width: Int, height: Int, fps: Double, frames: [[UInt8]]) {
        self.width = width
        self.height = height
        self.frames = frames
        self.fps = fps
    }
}

extension PixelSprite {
    /// First frames of several sprites as one strip (for previews).
    public static func sheet(_ sprites: [PixelSprite]) -> PixelSprite {
        PixelSprite(width: 16, height: 16, fps: 1, frames: sprites.map { $0.frames[0] })
    }
}

/// Hand-drawn 16×16 art. `#` is a lit pixel.
public enum Sprites {
    static let catBase = [
        "................",
        "................",
        "...#......#.....",
        "...##....##.....",
        "...########.....",
        "...#.###.##.....",
        "...########..#..",
        "....######...#..",
        "...########..#..",
        "..##########.#..",
        "..##########.#..",
        "..##########.#..",
        "..##########.#..",
        "...########.##..",
        "...##....##.....",
        "................",
    ]

    static let catPawsUp = [
        "................",
        "................",
        "...#......#.....",
        "...##....##.....",
        "...########.....",
        "...#.###.##.....",
        ".#.########.##..",
        ".##.######.###..",
        "..##########.#..",
        "...########..#..",
        "..##########.#..",
        "..##########.#..",
        "..##########.#..",
        "...########.##..",
        "...##....##.....",
        "................",
    ]

    /// Shifts every row by `dx` cells (positive = right), padding with ".".
    static func shift(_ rows: [String], dx: Int) -> [String] {
        rows.map { row in
            dx >= 0 ? String((String(repeating: ".", count: dx) + row).prefix(row.count))
                    : String((row + String(repeating: ".", count: -dx)).suffix(row.count))
        }
    }

    // A sitting cat that sways left, raises its paws, sways right.
    public static let catDance = PixelSprite(fps: 3, [catBase, shift(catBase, dx: -1), catPawsUp, shift(catBase, dx: 1)])

    static let catLoaf = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "..#......#......",
        "..##....##......",
        "..########......",
        "..#.###.##......",
        "..##############",
        ".###############",
        ".###############",
        "..#############.",
        "................",
    ]

    static func withZ(_ rows: [String], x: Int, y: Int) -> [String] {
        let z = ["####", "..#.", ".#..", "####"]
        var out = rows.map(Array.init)
        for (dy, line) in z.enumerated() {
            for (dx, c) in line.enumerated() where c == "#" { out[y + dy][x + dx] = "#" }
        }
        return out.map { String($0) }
    }

    // A curled-up cat with a drifting "z".
    public static let catSleep = PixelSprite(fps: 1, [withZ(catLoaf, x: 10, y: 2), withZ(catLoaf, x: 11, y: 0)])

    static let ghostBody = [
        "....######....",
        "...########...",
        "..##########..",
        "..#..####..#..",
        "..#..####..#..",
        "..##########..",
        "..##########..",
        "..##########..",
        "..##########..",
    ]
    static let ghostHemA = "..#.##.##.##.."
    static let ghostHemB = "..##.##.##.#.."

    static func ghostFrame(offset: Int, hem: String) -> [String] {
        let pad = "."
        var rows = Array(repeating: String(repeating: pad, count: 16), count: 16)
        let lines = ghostBody + [hem]
        for (i, l) in lines.enumerated() where i + offset + 2 < 16 {
            rows[i + offset + 2] = "." + l + "."
        }
        return rows
    }

    // A small ghost bobbing gently.
    public static let ghostBob = PixelSprite(fps: 3, [
        ghostFrame(offset: 0, hem: ghostHemA),
        ghostFrame(offset: 1, hem: ghostHemB),
        ghostFrame(offset: 2, hem: ghostHemA),
        ghostFrame(offset: 1, hem: ghostHemB),
    ])
    public static let ghostStill = PixelSprite(fps: 1, [ghostFrame(offset: 1, hem: ghostHemA)])

    /// Shifts the rows in `range` by `dx` cells.
    static func shiftRows(_ rows: [String], _ range: ClosedRange<Int>, dx: Int) -> [String] {
        var out = rows
        let part = shift(Array(rows[range]), dx: dx)
        out.replaceSubrange(range, with: part)
        return out
    }

    static func replacing(_ rows: [String], _ changes: [Int: String]) -> [String] {
        var out = rows
        for (i, r) in changes { out[i] = r }
        return out
    }

    static func up(_ rows: [String], _ n: Int) -> [String] {
        Array(rows.dropFirst(n)) + Array(repeating: String(repeating: ".", count: 16), count: n)
    }

    static let frog = ["................", "................", "..###......###..", ".#####....#####.", ".##.##....##.##.", ".##############.", "..#############.", "..############..", "...###....###...", "##.##########.##", "###..........###", ".##############.", "..############..", "..##.######.##..", ".###........###.", "................"]
    static let frogBlink = replacing(frog, [4: ".#####....#####."])
    // A slow blink and a tiny hop.
    public static let frogHop = PixelSprite(fps: 3, [frog, frogBlink, frog, up(frog, 1)])
    public static let frogRest = PixelSprite(fps: 1, [frogBlink])

    static let bunny = [".....##..##.....", ".....##..##.....", ".....##..##.....", ".....##..##.....", "....########....", "...##########...", "...#.######.#...", "...####..####...", "...##########...", "....########....", "...##########...", "..############..", "..#############.", "..############..", "...###....###...", "................"]
    // One ear twitches, then the other.
    public static let bunnyTwitch = PixelSprite(fps: 3, [
        bunny,
        replacing(bunny, [0: ".........##.....", 1: ".........##....."]),
        bunny,
        replacing(bunny, [0: ".....##.........", 1: ".....##........."]),
    ])
    public static let bunnyRest = PixelSprite(fps: 1, [replacing(bunny, [0: "................", 1: "................", 2: "................", 6: "...##########..."])])

    static let owl = ["................", "..#..........#..", "..##........##..", "..############..", ".##..######..##.", ".##..######..##.", ".######..######.", ".##############.", ".###.######.###.", ".###.######.###.", ".###.######.###.", ".##############.", "..############..", "....##....##....", "................", "................"]
    // A slow blink and a tilt of the head.
    public static let owlBlink = PixelSprite(fps: 3, [
        owl,
        replacing(owl, [4: ".##############.", 5: ".##############."]),
        owl,
        shiftRows(owl, 1...6, dx: 1),
    ])
    public static let owlRest = PixelSprite(fps: 1, [owl])

    static let sprout = ["................", "..###......###..", ".#####....#####.", ".######..######.", "..######.#####..", "....####.###....", ".......##.......", ".......##.......", "...##########...", "...##########...", "....########....", "....########....", ".....######.....", ".....######.....", "................", "................"]
    // Leaves sway in a soft breeze; they close for the night.
    public static let sproutSway = PixelSprite(fps: 3, [sprout, shiftRows(sprout, 1...5, dx: -1), sprout, shiftRows(sprout, 1...5, dx: 1)])
    public static let sproutRest = PixelSprite(fps: 1, [replacing(sprout, [1: "................", 2: ".......##.......", 3: "......####......", 4: "......####......", 5: ".......##......."])])

    /// A dot that breathes: grows and shrinks over 24 frames (6 s at 4 fps).
    public static let dotBreath: PixelSprite = {
        let n = 24
        let frames = (0..<n).map { i -> [UInt8] in
            let t = Double(i) / Double(n)
            return disc(radius: 2.2 + 3.6 * (0.5 - 0.5 * cos(2 * .pi * t)))
        }
        return PixelSprite(width: 16, height: 16, fps: 4, frames: frames)
    }()
    public static let dotStill = PixelSprite(width: 16, height: 16, fps: 1, frames: [disc(radius: 2.6)])

    static func disc(radius r: Double) -> [UInt8] {
        (0..<256).map { idx in
            let x = Double(idx % 16) + 0.5 - 8, y = Double(idx / 16) + 0.5 - 8
            return x * x + y * y <= r * r ? 1 : 0
        }
    }
}

extension IconStyle {
    public func sprite(active: Bool) -> PixelSprite {
        switch self {
        case .cat: return active ? Sprites.catDance : Sprites.catSleep
        case .ghost: return active ? Sprites.ghostBob : Sprites.ghostStill
        case .frog: return active ? Sprites.frogHop : Sprites.frogRest
        case .bunny: return active ? Sprites.bunnyTwitch : Sprites.bunnyRest
        case .owl: return active ? Sprites.owlBlink : Sprites.owlRest
        case .sprout: return active ? Sprites.sproutSway : Sprites.sproutRest
        case .dot: return active ? Sprites.dotBreath : Sprites.dotStill
        }
    }

    public var title: String { rawValue }
}

public enum PixelArt {
    /// Renders a frame into a bitmap `scale` pixels per cell.
    public static func cgImage(_ s: PixelSprite, frame: Int, scale: Int, fg: CGColor, bg: CGColor?) -> CGImage? {
        let w = s.width * scale, h = s.height * scale
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        if let bg {
            ctx.setFillColor(bg)
            ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        }
        ctx.setFillColor(fg)
        let cells = s.frames[frame % s.frames.count]
        for y in 0..<s.height {
            for x in 0..<s.width where cells[y * s.width + x] == 1 {
                ctx.fill(CGRect(x: x * scale, y: (s.height - 1 - y) * scale, width: scale, height: scale))
            }
        }
        return ctx.makeImage()
    }

    /// A template image for the menu bar: `points` tall, crisp at 2×.
    public static func templateImage(_ s: PixelSprite, frame: Int, points: CGFloat = 16) -> NSImage {
        let scale = max(1, Int((points * 2) / CGFloat(s.height)))
        let size = NSSize(width: points, height: points)
        guard let cg = cgImage(s, frame: frame, scale: scale, fg: CGColor(gray: 0, alpha: 1), bg: nil) else {
            return NSImage(size: size)
        }
        let img = NSImage(cgImage: cg, size: size)
        img.isTemplate = true
        return img
    }
}

/// Calm palette shared by the app icon and Telegram animations.
public enum Palette {
    public static let paper = CGColor(srgbRed: 0.965, green: 0.953, blue: 0.933, alpha: 1)     // warm off-white
    public static let ink = CGColor(srgbRed: 0.18, green: 0.19, blue: 0.22, alpha: 1)           // soft charcoal
    public static let blue = CGColor(srgbRed: 0.486, green: 0.576, blue: 0.890, alpha: 1)       // muted soft blue
    public static let blueDeep = CGColor(srgbRed: 0.376, green: 0.463, blue: 0.800, alpha: 1)
    public static let mist = CGColor(srgbRed: 0.851, green: 0.882, blue: 0.965, alpha: 1)
}

public enum GIF {
    /// Animated GIF of a sprite on the calm palette, looping forever.
    public static func make(_ s: PixelSprite, scale: Int = 8, fg: CGColor = Palette.blue, bg: CGColor = Palette.paper) -> Data? {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, UTType.gif.identifier as CFString, s.frames.count, nil) else { return nil }
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        let frameProps = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1.0 / s.fps]] as CFDictionary
        for i in s.frames.indices {
            guard let img = PixelArt.cgImage(s, frame: i, scale: scale, fg: fg, bg: bg) else { return nil }
            CGImageDestinationAddImage(dest, img, frameProps)
        }
        return CGImageDestinationFinalize(dest) ? data as Data : nil
    }
}

public enum AppIcon {
    /// The app icon: a white rounded square with the pixel ghost and a small
    /// crescent moon in soft blue.
    public static func render(pixels n: Int) -> CGImage? {
        guard let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let size = CGFloat(n)
        let inset = size * 0.1
        let rect = CGRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
        let path = CGPath(roundedRect: rect, cornerWidth: rect.width * 0.225, cornerHeight: rect.width * 0.225, transform: nil)

        // Soft drop shadow, then a gentle vertical gradient.
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.01), blur: size * 0.03, color: CGColor(gray: 0, alpha: 0.25))
        ctx.addPath(path)
        ctx.setFillColor(Palette.paper)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1), Palette.paper] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: rect.maxY), end: CGPoint(x: 0, y: rect.minY), options: [])
        ctx.restoreGState()

        // The ghost, centred, in soft blue.
        let s = Sprites.ghostStill
        let cell = floor(rect.width * 0.62 / CGFloat(s.width))
        let origin = CGPoint(x: (rect.midX - cell * CGFloat(s.width) / 2).rounded(), y: (rect.midY - cell * CGFloat(s.height) / 2 + cell * 0.5).rounded())
        ctx.setFillColor(Palette.blue)
        let cells = s.frames[0]
        for y in 0..<s.height {
            for x in 0..<s.width where cells[y * s.width + x] == 1 {
                ctx.fill(CGRect(x: origin.x + CGFloat(x) * cell, y: origin.y + CGFloat(s.height - 1 - y) * cell, width: cell, height: cell))
            }
        }
        // A small pixel crescent moon, top right: calm, evening, "still here".
        let crescent = ["..###", ".##..", "##...", "##...", ".##..", "..###"]
        let m = (cell * 0.7).rounded()
        let mOrigin = CGPoint(x: (rect.maxX - rect.width * 0.27).rounded(), y: (rect.maxY - rect.width * 0.25).rounded())
        for (y, line) in crescent.enumerated() {
            for (x, c) in line.enumerated() where c == "#" {
                ctx.fill(CGRect(x: mOrigin.x + CGFloat(x) * m, y: mOrigin.y + CGFloat(crescent.count - 1 - y) * m, width: m, height: m))
            }
        }
        return ctx.makeImage()
    }
}
