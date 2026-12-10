import AppKit
@preconcurrency import StillHereCore
import SwiftUI

// MARK: - The Overview's strip

/// The day as a comic strip of one wall: clocking in, the latest stretches
/// away, and the present (see `StripPlan`); the frames share the width. A tally of nudges grows on the wall
/// from frame to frame, earlier strokes at 38% ink and the frame's own in
/// full; the paper warms from morning to afternoon; a seasonal pattern is
/// printed around it. Only the frame that is happening now moves.
struct ComicStrip: View {
    var frames: [StripFrame]
    var style: IconStyle
    var season: Season

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Array(frames.enumerated()), id: \.offset) { i, frame in
                StripPanel(frame: frame, style: style, season: season, seed: StripPanel.seeds[i % StripPanel.seeds.count])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Today")
    }
}

/// One frame: the paper, the seasonal print and the tally (one canvas), the
/// time box, the companion with its line, and the floor caption.
struct StripPanel: View {
    var frame: StripFrame
    var style: IconStyle
    var season: Season
    var seed: Int

    static let seeds = [3, 7, 13, 17, 19, 23]
    /// The floor under the ground line.
    static let floor: CGFloat = 46
    static let mascot: CGFloat = 48

    @Environment(\.ink) private var ink
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ambientMotion) private var ambient

    private var moving: Bool { frame.live && !reduceMotion && ambient }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let ground = size.height - Self.floor
            let paper = StripPaper.color(at: frame.at ?? Date(), dark: scheme == .dark)
            let layout = StripLayout(frame: frame, size: size, season: season)
            ZStack(alignment: .topLeading) {
                paper
                TimelineView(.animation(minimumInterval: 0.1, paused: !moving)) { ctx in
                    let t = moving ? ctx.date.timeIntervalSinceReferenceDate : nil
                    Canvas { g, _ in
                        SeasonPrint.draw(season, in: &g, layout: layout, seed: seed, time: t, ink: ink)
                        Tally.draw(in: &g, layout: layout, frame: frame, time: t, ink: ink)
                    }
                }
                Rectangle().fill(ink).frame(width: size.width, height: 1.5).offset(y: ground)
                Group {
                    timeBox(paper: paper).offset(x: 10, y: 10)
                    if layout.hidden > 0 {
                        Text("+\(layout.hidden) earlier")
                            .font(Typeface.typed(11))
                            .foregroundStyle(Paper.secondary)
                            .offset(x: 13, y: 44)
                    }
                    MascotView(style: style, active: true, size: Self.mascot, animating: frame.live)
                        .offset(x: 12, y: ground - Self.mascot + below)
                    if let line = frame.line {
                        BubbleText(line: line)
                            .frame(width: max(60, size.width - 80), alignment: .leading)
                            .frame(width: max(60, size.width - 72), height: max(0, ground - 18), alignment: .bottomLeading)
                            .offset(x: 72)
                    }
                    if let caption = frame.caption {
                        Text(caption)
                            .font(Typeface.typed(12))
                            .foregroundStyle(Paper.typed)
                            .lineLimit(1)
                            .offset(x: 12, y: ground + 15)
                    }
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .clipped()
        .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    /// How far the art's lowest lit row sits above the frame's bottom, so
    /// the companion stands on the ground line like it does in the scene.
    private var below: CGFloat {
        let sprite = style.sprite(active: true)
        return CGFloat(sprite.height - 1 - sprite.lowestLitRow) * (Self.mascot / CGFloat(sprite.height))
    }

    private func timeBox(paper: Color) -> some View {
        Text(frame.time)
            .font(Typeface.typed(13, bold: true))
            .monospacedDigit()
            .foregroundStyle(frame.live ? paper : Paper.typed)
            .padding(.horizontal, 7)
            .padding(.top, 3)
            .padding(.bottom, 2)
            .background(frame.live ? ink : paper)
            .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
            .fixedSize()
    }

    private var spoken: String {
        let time = frame.live ? frame.time.replacingOccurrences(of: "–now", with: " to now") : frame.time
        return [time, frame.line, frame.caption].compactMap { $0 }.joined(separator: ". ")
    }
}

// MARK: - Paper

/// The day's light on the paper: a pale morning, the canary ply itself, a
/// richer midday and a honey afternoon (navy keeps 10.7:1 or more and
/// Carbon Copy 6.2:1 or more on all of them). At night, one carbon.
enum StripPaper {
    static let stops: [(hour: Double, rgb: UInt32)] = [(9, 0xF8F0C2), (11, 0xF6E9A0), (13, 0xF5E28C), (15.5, 0xF2D778)]

    static func color(at date: Date, dark: Bool, calendar: Calendar = .current) -> Color {
        if dark { return Color(red: 0.149, green: 0.153, blue: 0.180) }
        let c = calendar.dateComponents([.hour, .minute], from: date)
        let h = Double(c.hour ?? 12) + Double(c.minute ?? 0) / 60
        guard let first = stops.first, let last = stops.last else { return Paper.canary }
        if h <= first.hour { return rgb(first.rgb) }
        if h >= last.hour { return rgb(last.rgb) }
        for (a, b) in zip(stops, stops.dropFirst()) where h <= b.hour {
            let t = (h - a.hour) / (b.hour - a.hour)
            return mix(a.rgb, b.rgb, t)
        }
        return rgb(last.rgb)
    }

    private static func parts(_ v: UInt32) -> (Double, Double, Double) {
        (Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
    }

    private static func rgb(_ v: UInt32) -> Color {
        let (r, g, b) = parts(v)
        return Color(.sRGB, red: r, green: g, blue: b)
    }

    private static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> Color {
        let (r1, g1, b1) = parts(a), (r2, g2, b2) = parts(b)
        return Color(.sRGB, red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t)
    }
}

// MARK: - Layout

/// Where things sit in one frame, in points from its top-left corner.
struct StripLayout {
    var size: CGSize
    var ground: CGFloat
    /// The tally: first group's corner, groups per row, rows at most.
    var tallyOrigin = CGPoint(x: 13, y: 64)
    var perRow: Int
    var maxRows = 4
    /// Marks too many for the wall, shown as "+N earlier".
    var hidden: Int
    var shownFrom: Int
    /// Where the seasonal print must not go.
    var busy: [CGRect]
    /// The open sky the seasonal print may use.
    var sky: CGRect

    static let pitch: CGFloat = 26
    static let rowPitch: CGFloat = 28

    init(frame: StripFrame, size: CGSize, season: Season) {
        self.size = size
        ground = size.height - StripPanel.floor
        perRow = max(3, Int((size.width - 21) / Self.pitch))
        let capacity = perRow * 5 * maxRows
        shownFrom = frame.marks > capacity ? ((frame.marks - capacity + 4) / 5) * 5 : 0
        hidden = shownFrom
        let shown = frame.marks - shownFrom
        var busy: [CGRect] = []
        do {
            let boxWidth = 18 + CGFloat(frame.time.count) * 7.8 + 6
            busy.append(CGRect(x: 0, y: 0, width: boxWidth, height: hidden > 0 ? 60 : 40))
            busy.append(CGRect(x: 66, y: ground - 18 - 52, width: size.width - 66, height: 58))
            busy.append(CGRect(x: 6, y: ground - 54, width: 58, height: 54))
            if shown > 0 {
                let groups = (shown + 4) / 5
                let rows = (groups + perRow - 1) / perRow
                busy.append(CGRect(x: tallyOrigin.x - 5, y: tallyOrigin.y - 4,
                                   width: CGFloat(min(groups, perRow) - 1) * Self.pitch + 27,
                                   height: CGFloat(rows) * Self.rowPitch + 4))
            }
        }
        if season == .spring { busy.append(SeasonPrint.branchBox(width: size.width)) }
        self.busy = busy
        sky = CGRect(x: 6, y: 8, width: size.width - 12, height: max(0, ground - 86 - 8))
    }
}

// MARK: - Tally

/// The cat's count on the wall: groups of four strokes and a strike, a
/// little crooked, the same strokes in every frame.
enum Tally {
    static func draw(in g: inout GraphicsContext, layout: StripLayout, frame: StripFrame, time: Double?, ink: Color) {
        guard frame.marks > layout.shownFrom else { return }
        for m in layout.shownFrom..<frame.marks {
            let local = m - layout.shownFrom
            let group = local / 5, pos = local % 5
            let row = group / layout.perRow, col = group % layout.perRow
            let gx = layout.tallyOrigin.x + CGFloat(col) * StripLayout.pitch
            let gy = layout.tallyOrigin.y + CGFloat(row) * StripLayout.rowPitch
            let tilt = (unit(m, 1) - 0.5) * 6 * .pi / 180
            let jitter = CGFloat(unit(m, 2) - 0.5) * 2
            var from: CGPoint, to: CGPoint
            if pos < 4 {
                let x = gx + CGFloat(pos) * 4.5
                let length = 20 + jitter
                from = CGPoint(x: x + CGFloat(tan(tilt)) * length, y: gy)
                to = CGPoint(x: x, y: gy + length)
            } else {
                from = CGPoint(x: gx - 3, y: gy + 15 + jitter)
                to = CGPoint(x: gx + 17, y: gy + 4 + jitter)
            }
            // The newest stroke of the frame under way draws itself, in
            // eight steps, every 2.4 s (only a stroke of its own batch).
            if frame.live, m == frame.marks - 1, m >= frame.marksBefore, let t = time {
                let p = t.truncatingRemainder(dividingBy: 2.4) / 2.4
                let drawn = p < 0.3 ? (p / 0.3 * 8).rounded(.down) / 8 : 1
                to = CGPoint(x: from.x + (to.x - from.x) * drawn, y: from.y + (to.y - from.y) * drawn)
                if drawn == 0 { continue }
            }
            var path = Path()
            path.move(to: from)
            path.addLine(to: to)
            let faded = m < frame.marksBefore
            g.stroke(path, with: .color(ink.opacity(faded ? 0.38 : 1)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    /// A steady pseudo-random number in 0..<1 for mark `n`.
    static func unit(_ n: Int, _ salt: UInt64) -> Double {
        var x = UInt64(truncatingIfNeeded: n) &* 0x9E37_79B9_7F4A_7C15 &+ salt &* 0xBF58_476D_1CE4_E5B9
        x ^= x >> 31
        x = x &* 0x94D0_49BB_1331_11EB
        x ^= x >> 29
        return Double(x % 10_000) / 10_000
    }
}

// MARK: - Seasons

/// A seasonal pattern printed in the ink like a knitted one, on the 3 pt
/// pixel: snowflakes in winter; a blossoming branch, falling petals and
/// tulips in spring; butterflies and far-off birds in summer; falling and
/// fallen leaves in autumn. Kept clear of the tally, the time box and the
/// bubble; in the frame under way it moves, and it holds still elsewhere,
/// with Reduce Motion, or when ambient motion is off.
enum SeasonPrint {
    static let cell: CGFloat = 3

    static let flakeL = ["X.X.X", ".XXX.", "XXXXX", ".XXX.", "X.X.X"]
    static let flakeS = [".X.", "XXX", ".X."]
    static let blossom = [".XXX.", "XXXXX", "XX.XX", "XXXXX", ".XXX."]
    static let petal = ["XX.", "XXX", ".XX"]
    static let tulip = ["X.X.X", "XXXXX", ".XXX.", "..X..", "..X.."]
    static let butterfly = ["XX...XX", "XXX.XXX", ".XXXXX.", "XXX.XXX", "XX...XX"]
    static let bird = ["X...X", ".X.X.", "..X.."]
    static let leafL = ["..XXX", ".XXXX", "XXXX.", ".XX..", "X...."]
    static let leafS = [".XX", "XXX", "X.."]
    static let fallen = ["XX..", ".XXX"]

    static func air(_ season: Season) -> [[String]] {
        switch season {
        case .winter: return Array(repeating: flakeL, count: 3) + Array(repeating: flakeS, count: 4)
        case .spring: return Array(repeating: petal, count: 4)
        case .summer: return Array(repeating: butterfly, count: 3) + Array(repeating: bird, count: 3)
        case .autumn: return Array(repeating: leafL, count: 3) + Array(repeating: leafS, count: 3)
        }
    }

    static func onGround(_ season: Season) -> [String]? {
        switch season {
        case .spring: return tulip
        case .autumn: return fallen
        default: return nil
        }
    }

    static func draw(_ season: Season, in g: inout GraphicsContext, layout: StripLayout, seed: Int, time: Double?, ink: Color) {
        if season == .spring { drawBranch(in: &g, width: layout.size.width, ink: ink) }
        var rng = Lehmer(seed: seed)
        var placed: [CGRect] = []
        for (k, art) in air(season).enumerated() {
            let w = CGFloat(art[0].count) * cell, h = CGFloat(art.count) * cell
            for _ in 0..<400 {
                let x = layout.sky.minX + (layout.sky.width - w) * rng.next()
                let y = layout.sky.minY + (layout.sky.height - h) * rng.next()
                let box = CGRect(x: x - 5, y: y - 5, width: w + 10, height: h + 10)
                guard !(layout.busy + placed).contains(where: { $0.intersects(box) }) else { continue }
                placed.append(box)
                let (dx, dy, alpha) = motion(season, time: time, delay: Double(k) * 0.5)
                pixels(art, at: CGPoint(x: snap(x) + dx, y: snap(y) + dy), in: &g, color: ink.opacity(0.34 * alpha))
                break
            }
        }
        if let art = onGround(season) {
            let h = CGFloat(art.count) * cell
            for f in [0.47, 0.71, 0.88] {
                pixels(art, at: CGPoint(x: snap(layout.size.width * f), y: layout.ground - h), in: &g, color: ink.opacity(0.45))
            }
        }
    }

    /// How a shape moves in the frame under way: snow sinks and melts,
    /// petals drift down-left, butterflies flutter, leaves sway as they
    /// fall. Stepped, like the companion's own frames.
    static func motion(_ season: Season, time: Double?, delay: Double) -> (CGFloat, CGFloat, Double) {
        guard let time else { return (0, 0, 1) }
        func phase(_ period: Double, steps: Double) -> Double {
            let p = (time + delay).truncatingRemainder(dividingBy: period) / period
            return (p * steps).rounded(.down) / steps
        }
        func fade(_ p: Double, _ a: Double, _ b: Double) -> Double { p < a ? p / a : p > b ? (1 - p) / (1 - b) : 1 }
        switch season {
        case .winter:
            let p = phase(3.6, steps: 6)
            return (0, CGFloat(-4 + 12 * p), fade(p, 0.2, 0.7))
        case .spring:
            let p = phase(3.8, steps: 6)
            return (CGFloat(5 - 12 * p), CGFloat(-4 + 12 * p), fade(p, 0.2, 0.7))
        case .summer:
            return (0, phase(1.1, steps: 2) < 0.5 ? 0 : -3, 1)
        case .autumn:
            let p = phase(4.2, steps: 7)
            let (dx, dy) = p < 0.5 ? (5 * p / 0.5, -4 + 6 * p / 0.5) : (5 - 8 * (p - 0.5) / 0.5, 2 + 7 * (p - 0.5) / 0.5)
            return (CGFloat(dx), CGFloat(dy), fade(p, 0.2, 0.8))
        }
    }

    // MARK: the spring branch

    /// The branch reaches in from the top-right corner, like a woodblock
    /// print: the wood at 60% ink, its round blossoms at 40%.
    static func drawBranch(in g: inout GraphicsContext, width: CGFloat, ink: Color) {
        let shift = width - 198
        var wood = Set<Cell>()
        for (a, b) in [((66, 1), (34, 15)), ((66, 2), (54, 7)), ((56, 6), (50, 1)), ((46, 10), (42, 16)), ((62, 3), (60, 9))] {
            line(from: a, to: b).forEach { wood.insert($0) }
        }
        for c in wood {
            g.fill(Path(CGRect(x: CGFloat(c.x) * cell + shift, y: CGFloat(c.y) * cell, width: cell, height: cell)),
                   with: .color(ink.opacity(0.6)))
        }
        for (cx, cy) in [(34, 15), (50, 1), (42, 16), (60, 10), (55, 5)] {
            pixels(blossom, at: CGPoint(x: CGFloat(cx - 2) * cell + shift, y: CGFloat(cy - 2) * cell), in: &g, color: ink.opacity(0.4))
        }
    }

    static func branchBox(width: CGFloat) -> CGRect { CGRect(x: width - 106, y: 0, width: 106, height: 62) }

    private struct Cell: Hashable { var x: Int, y: Int }

    /// The cells of a pixel line between two cells.
    private static func line(from a: (Int, Int), to b: (Int, Int)) -> [Cell] {
        var (x0, y0) = a
        let (x1, y1) = b
        let dx = abs(x1 - x0), dy = -abs(y1 - y0)
        let sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1
        var err = dx + dy
        var cells: [Cell] = []
        while true {
            cells.append(Cell(x: x0, y: y0))
            if x0 == x1, y0 == y1 { return cells }
            let e2 = 2 * err
            if e2 >= dy { err += dy; x0 += sx }
            if e2 <= dx { err += dx; y0 += sy }
        }
    }

    private static func pixels(_ art: [String], at origin: CGPoint, in g: inout GraphicsContext, color: Color) {
        var path = Path()
        for (j, row) in art.enumerated() {
            for (i, ch) in row.enumerated() where ch == "X" {
                path.addRect(CGRect(x: origin.x + CGFloat(i) * cell, y: origin.y + CGFloat(j) * cell, width: cell, height: cell))
            }
        }
        g.fill(path, with: .color(color))
    }

    private static func snap(_ v: CGFloat) -> CGFloat { (v / cell).rounded() * cell }
}

/// The seasons' layout dice: the same numbers for the same seed, so a
/// frame's pattern stays put.
struct Lehmer {
    private var s: UInt64
    init(seed: Int) { s = UInt64(max(1, seed)) }
    mutating func next() -> CGFloat {
        s = s * 16807 % 2_147_483_647
        return CGFloat(Double(s) / 2_147_483_647)
    }
}

extension Season {
    /// Where the strip is read: south of the equator the seasons turn round.
    static func here(_ date: Date = Date(), calendar: Calendar = .current, locale: Locale = .current) -> Season {
        let south: Set<String> = ["AR", "AU", "BO", "BR", "BW", "CL", "FJ", "LS", "MG", "MU", "MZ", "NA", "NC", "NZ",
                                  "PE", "PF", "PY", "SZ", "UY", "ZA", "ZM", "ZW"]
        return at(date, calendar: calendar, southern: south.contains(locale.region?.identifier ?? ""))
    }
}
