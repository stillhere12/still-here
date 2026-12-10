import AppKit
@preconcurrency import StillHereCore
import SwiftUI

/// Frames drawn once per mascot, loop, frame, size and appearance.
@MainActor
enum MascotImages {
    private static var cache: [String: NSImage] = [:]

    static func image(_ style: IconStyle, active: Bool, frame: Int, size: CGFloat, dark: Bool, blink: Bool) -> NSImage {
        let key = "\(style.rawValue).\(active).\(frame).\(Int(size * 2)).\(dark).\(blink)"
        if let hit = cache[key] { return hit }
        let sprite = style.sprite(active: active)
        var palette = style.palette(dark: dark)
        if blink { palette = palette.blinking }
        let img = PixelArt.colorImage(sprite, frame: frame, palette: palette, points: size)
        if cache.count > 600 { cache.removeAll() }
        cache[key] = img
        return img
    }
}

/// The mascot in colour, with a blink now and then. Still under Reduce
/// Motion, when `animating` is false, or while its window can't be seen.
struct MascotView: View {
    var style: IconStyle
    var active: Bool
    var size: CGFloat
    var animating: Bool = true
    /// The frame shown while it holds still: a dozing companion holds the
    /// frame with its "z".
    var stillFrame: Int = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ambientMotion) private var ambient
    @Environment(\.colorScheme) private var scheme

    init(style: IconStyle, active: Bool, size: CGFloat, animating: Bool = true, stillFrame: Int = 0) {
        self.style = style
        self.active = active
        self.size = size
        self.animating = animating
        self.stillFrame = stillFrame
    }

    var body: some View {
        let sprite = style.sprite(active: active)
        let still = !animating || reduceMotion || !ambient || sprite.frames.count < 2
        TimelineView(.animation(minimumInterval: 1 / max(1, sprite.fps), paused: still)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let frame = still ? min(stillFrame, sprite.frames.count - 1) : Int(t * sprite.fps) % sprite.frames.count
            // A short blink every few seconds, offset per mascot.
            let phase = (t + Double(style.rawValue.count)).truncatingRemainder(dividingBy: 4.7)
            let blink = !still && phase < 0.16
            Image(nsImage: MascotImages.image(style, active: active, frame: frame, size: size,
                                              dark: scheme == .dark, blink: blink))
                .interpolation(.none)
                .resizable()
                .frame(width: size, height: size)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A tiny world for the mascot, printed in two colours: by day a canary
/// sky with a square ink sun that crosses it as the workday goes by
/// (`daylight` 0 = start, 1 = end), at night (`daylight` nil) an ink sky
/// with a pink moon and stars; the mascot stands on the ground line, and
/// says `line` in a bubble beside it. In the dark appearance the sky turns
/// carbon and the sun canary. Fills its frame; the caller clips and frames it.
struct MascotScene: View {
    var style: IconStyle
    var active: Bool
    var daylight: Double?
    var mascotSize: CGFloat
    var mascotX: CGFloat = 0.5
    var animating: Bool = true
    var line: String? = nil
    /// Raises the mascot off the ground line, in points (a hop).
    var lift: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ambientMotion) private var ambient
    @Environment(\.colorScheme) private var scheme
    @Environment(\.ink) private var ink

    init(style: IconStyle, active: Bool, daylight: Double?, mascotSize: CGFloat,
         mascotX: CGFloat = 0.5, animating: Bool = true, line: String? = nil, lift: CGFloat = 0) {
        self.style = style
        self.active = active
        self.daylight = daylight
        self.mascotSize = mascotSize
        self.mascotX = mascotX
        self.animating = animating
        self.line = line
        self.lift = lift
    }

    /// One pixel of the art, in points: everything in the scene snaps to it.
    private var cell: CGFloat { max(1, (mascotSize / 16).rounded(.down)) }
    private var night: Bool { daylight == nil }
    private var dark: Bool { scheme == .dark }
    private var still: Bool { !animating || reduceMotion || !ambient }

    private var skyColor: Color {
        if dark { return night ? Color(red: 0.078, green: 0.082, blue: 0.098) : Color(red: 0.149, green: 0.153, blue: 0.180) }
        return night ? ink : Paper.canary
    }
    private var groundColor: Color {
        if dark { return Color(red: 0.114, green: 0.118, blue: 0.141) }
        return night ? Paper.pink : Paper.canary
    }
    private var lineColor: Color { !dark && night ? Paper.pink : ink }
    private var sunColor: Color { dark ? Paper.canary : ink }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                skyColor
                sunOrMoon(in: geo.size)
                ground(in: geo.size)
                mascot(in: geo.size)
                if let line { bubble(line, in: geo.size) }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }

    // MARK: sun, moon, stars

    private func groundHeight(_ size: CGSize) -> CGFloat {
        max(cell * 3, (size.height * 0.12 / cell).rounded() * cell)
    }

    @ViewBuilder private func sunOrMoon(in size: CGSize) -> some View {
        let groundTop = size.height - groundHeight(size)
        if let d = daylight {
            let p = min(max(d, 0), 1)
            let x = cell * 4 + (size.width - cell * 14) * p
            let y = groundTop - cell * 5 - (groundTop - cell * 14) * sin(p * .pi)
            Rectangle()
                .fill(sunColor)
                .frame(width: cell * 6, height: cell * 6)
                .position(x: snap(x) + cell * 3, y: snap(y))
        } else {
            moon(at: CGPoint(x: snap(size.width * 0.2), y: snap(groundTop * 0.3)))
            stars(in: size, groundTop: groundTop)
        }
    }

    private func moon(at p: CGPoint) -> some View {
        ZStack {
            Rectangle().fill(Paper.pink).frame(width: cell * 5, height: cell * 5)
            Rectangle().fill(skyColor).frame(width: cell * 4, height: cell * 4).offset(x: cell * 1.5, y: -cell)
        }
        .position(p)
    }

    private func stars(in size: CGSize, groundTop: CGFloat) -> some View {
        let spots: [(CGFloat, CGFloat)] = [(0.42, 0.16), (0.6, 0.34), (0.76, 0.12), (0.88, 0.4), (0.34, 0.5), (0.93, 0.2)]
        return TimelineView(.animation(minimumInterval: 0.5, paused: still)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            ZStack(alignment: .topLeading) {
                ForEach(0..<spots.count, id: \.self) { i in
                    let twinkle = still ? 1.0 : 0.45 + 0.55 * abs(sin(t * 0.7 + Double(i) * 1.9))
                    Rectangle()
                        .fill(Paper.pink.opacity(twinkle))
                        .frame(width: cell, height: cell)
                        .position(x: snap(size.width * spots[i].0), y: snap(groundTop * spots[i].1))
                }
            }
        }
    }

    // MARK: ground, mascot and what it says

    private var watery: Bool { style == .palm || style == .duck }

    private func ground(in size: CGSize) -> some View {
        let h = groundHeight(size)
        return VStack(spacing: 0) {
            Rectangle().fill(lineColor).frame(height: 1.5)
            Rectangle().fill(groundColor)
        }
        .frame(width: size.width, height: h)
        .overlay(alignment: .bottomLeading) { if watery { water(width: size.width) } }
        .position(x: size.width / 2, y: size.height - h / 2)
    }

    /// A strip of sea along the bottom, printed in ink, its crests drifting.
    private func water(width: CGFloat) -> some View {
        TimelineView(.animation(minimumInterval: 0.25, paused: still)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let shift = still ? 0 : CGFloat(Int(t * 2) % 4) * cell
            ZStack(alignment: .topLeading) {
                Rectangle().fill(lineColor)
                HStack(spacing: cell * 3) {
                    ForEach(0..<Int(width / (cell * 4)) + 2, id: \.self) { _ in
                        Rectangle().fill(groundColor).frame(width: cell, height: cell)
                    }
                }
                .offset(x: shift - cell * 4)
            }
            .frame(width: width, height: cell * 2)
            .clipped()
        }
    }

    private func mascotCenterX(_ size: CGSize) -> CGFloat {
        min(max(size.width * mascotX, mascotSize / 2), size.width - mascotSize / 2)
    }

    private func mascot(in size: CGSize) -> some View {
        let sprite = style.sprite(active: active)
        // The art's lowest lit row stands on the ground line.
        let below = CGFloat(sprite.height - 1 - sprite.lowestLitRow) * (mascotSize / CGFloat(sprite.height))
        let y = size.height - groundHeight(size) - mascotSize / 2 + below + (watery && style == .duck ? cell : 0)
        return MascotView(style: style, active: active, size: mascotSize, animating: animating)
            .opacity(night && !active ? 0.95 : 1)
            .position(x: snap(mascotCenterX(size)), y: snap(y - lift))
    }

    /// The bubble to the right of the mascot, its tail at the mascot's head.
    private func bubble(_ line: String, in size: CGSize) -> some View {
        let left = mascotCenterX(size) + mascotSize / 2 + 12
        let width = max(80, size.width - left - 16)
        let fromBottom = groundHeight(size) + 18
        return VStack(spacing: 0) {
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                BubbleText(line: line).frame(width: width, alignment: .leading)
                Spacer(minLength: 0)
            }
            .padding(.leading, left)
            Color.clear.frame(height: fromBottom)
        }
        .frame(width: size.width, height: size.height)
    }

    private func snap(_ v: CGFloat) -> CGFloat { (v / cell).rounded() * cell }
}
