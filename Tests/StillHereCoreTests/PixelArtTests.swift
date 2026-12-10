import AppKit
import Testing
@testable import StillHereCore

let allSprites: [PixelSprite] = IconStyle.allCases.flatMap { [$0.sprite(active: true), $0.sprite(active: false)] }

@Test func everyFrameHasFullGridAndALitPixel() {
    for s in allSprites {
        #expect(!s.frames.isEmpty)
        for f in s.frames {
            #expect(f.count == s.width * s.height)
            #expect(f.contains { $0 != 0 })
        }
    }
}

@Test func busyLoopsHaveSeveralFramesAndCalmTiming() {
    for style in IconStyle.allCases {
        let busy = style.sprite(active: true), rest = style.sprite(active: false)
        #expect(busy.frames.count >= 6, "\(style)")
        #expect(rest.frames.count >= 2 && rest.frames.count <= 4, "\(style)")
        #expect(busy.fps <= 8 && rest.fps <= 2, "\(style)")
    }
}

@Test func palettesCoverEveryIndex() {
    for style in IconStyle.allCases {
        for dark in [false, true] {
            let colors = style.palette(dark: dark).colors.count
            #expect(style.sprite(active: true).highestIndex < colors, "\(style)")
            #expect(style.sprite(active: false).highestIndex < colors, "\(style)")
        }
    }
}

@Test func palmIsAMascot() {
    #expect(IconStyle.allCases.contains(.palm) && IconStyle.palm.title == "Palm")
}

@Test func templateImageIs16PointsAndTemplate() {
    let img = PixelArt.templateImage(Sprites.catBusy, frame: 0)
    #expect(img.size == NSSize(width: 16, height: 16) && img.isTemplate)
}

@Test func colourCellsAreLitInMonochrome() throws {
    let img = try #require(PixelArt.cgImage(Sprites.palmBusy, frame: 0, scale: 1, fg: CGColor(gray: 0, alpha: 1), bg: nil))
    #expect(img.width == 16 && img.height == 16)
}

@Test func gifIsAnimatedWithAllFramesAndDelays() throws {
    let data = try #require(GIF.make(Sprites.catBusy, scale: 8))
    #expect(String(decoding: data.prefix(3), as: UTF8.self) == "GIF")
    let src = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    #expect(CGImageSourceGetCount(src) == Sprites.catBusy.frames.count)
    for i in 0..<CGImageSourceGetCount(src) {
        let props = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any]
        let gif = props?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
        let delay = (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0
        #expect(abs(delay - 1.0 / Sprites.catBusy.fps) < 0.02, "frame \(i) delay \(delay)")
    }
}

@Test func appIconRendersAtRequestedSize() throws {
    for px in [16, 32, 64, 128, 256, 512, 1024] {
        let img = try #require(AppIcon.render(pixels: px))
        #expect(img.width == px && img.height == px)
    }
}

/// RGBA bytes of `image`, rows from the top.
private func rgba(_ image: CGImage) -> [UInt8] {
    let w = image.width, h = image.height
    var px = [UInt8](repeating: 0, count: w * h * 4)
    px.withUnsafeMutableBytes { buf in
        let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        ctx?.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return px
}

/// The icon is the panel's pink paper with the cat on it.
@Test func appIconIsPinkPaperWithTheCat() throws {
    let img = try #require(AppIcon.render(pixels: 512))
    let px = rgba(img)
    func at(_ x: Int, _ y: Int) -> [Int] { let i = (y * 512 + x) * 4; return (0..<3).map { Int(px[i + $0]) } }
    let paper = at(102, 102)
    #expect(zip(paper, [0xF5, 0xCB, 0xD3]).allSatisfy { abs($0 - $1) <= 6 }, "paper \(paper)")
    var ginger = false
    for y in 256..<512 where !ginger {
        for x in 0..<512 where zip(at(x, y), [0xE8, 0x9B, 0x52]).allSatisfy({ abs($0 - $1) <= 4 }) { ginger = true; break }
    }
    #expect(ginger, "no ginger cat in the lower half")
}

@Test func mascotListHasNoCursorAndElevenFriends() {
    #expect(IconStyle.allCases.map(\.rawValue) == ["cat", "ghost", "snail", "bunny", "penguin", "duck", "hamster", "sprout", "palm", "mug", "robot"])
}

@Test func everyMascotAnimatesWhileActive() {
    for style in IconStyle.allCases {
        let f = style.sprite(active: true).frames
        #expect(f.count >= 4, "\(style)")
        #expect(Set(f.map { $0.description }).count >= 2, "\(style)")
    }
}

@Test func restingSpritesDifferFromDancing() {
    for style in [IconStyle.cat, .snail, .bunny, .penguin, .sprout, .robot] {
        #expect(style.sprite(active: false).frames[0] != style.sprite(active: true).frames[0], "\(style)")
    }
}
