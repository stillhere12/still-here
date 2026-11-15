import AppKit
import Testing
@testable import StillHereCore

let allSprites: [PixelSprite] = IconStyle.allCases.flatMap { [$0.sprite(active: true), $0.sprite(active: false)] }

@Test func everyFrameHasFullGridAndALitPixel() {
    for s in allSprites {
        #expect(!s.frames.isEmpty)
        for f in s.frames {
            #expect(f.count == s.width * s.height)
            #expect(f.contains(1))
        }
    }
}

@Test func animationsAreSlow() { for s in allSprites { #expect(s.fps <= 4) } }

@Test func catDanceFramesDiffer() {
    let f = Sprites.catDance.frames
    #expect(f.count == 4 && Set(f.map { $0.description }).count == 4)
}

@Test func dotBreathRisesThenFalls() {
    let lit = Sprites.dotBreath.frames.map { $0.reduce(0) { $0 + Int($1) } }
    let peak = lit.firstIndex(of: lit.max()!)!
    #expect(peak > 0 && peak < lit.count - 1)
    #expect(lit.first! < lit[peak] && lit.last! < lit[peak])
}

@Test func everyStyleHasActiveAndIdleSprites() {
    for style in IconStyle.allCases {
        #expect(!style.sprite(active: true).frames.isEmpty && !style.sprite(active: false).frames.isEmpty)
    }
    #expect(IconStyle.cat.sprite(active: false) == Sprites.catSleep)
}

@Test func templateImageIs16PointsAndTemplate() {
    let img = PixelArt.templateImage(Sprites.catDance, frame: 0)
    #expect(img.size == NSSize(width: 16, height: 16) && img.isTemplate)
}

@Test func gifIsAnimatedWithAllFramesAndDelays() throws {
    let data = try #require(GIF.make(Sprites.catDance, scale: 8))
    #expect(String(decoding: data.prefix(3), as: UTF8.self) == "GIF")
    let src = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    #expect(CGImageSourceGetCount(src) == Sprites.catDance.frames.count)
    for i in 0..<CGImageSourceGetCount(src) {
        let props = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any]
        let gif = props?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
        let delay = (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0
        #expect(abs(delay - 1.0 / Sprites.catDance.fps) < 0.02, "frame \(i) delay \(delay)")
    }
}

@Test func appIconRendersAtRequestedSize() throws {
    let img = try #require(AppIcon.render(pixels: 256))
    #expect(img.width == 256 && img.height == 256)
}

@Test func mascotListHasNoCursorAndFourNewFriends() {
    #expect(IconStyle.allCases.map(\.rawValue) == ["cat", "ghost", "frog", "bunny", "owl", "sprout", "dot"])
}

@Test func everyMascotAnimatesWhileActive() {
    for style in IconStyle.allCases {
        let f = style.sprite(active: true).frames
        #expect(f.count >= 4, "\(style)")
        #expect(Set(f.map { $0.description }).count >= 2, "\(style)")
    }
}

@Test func restingSpritesDifferFromDancing() {
    for style in [IconStyle.cat, .frog, .bunny, .sprout, .dot] {
        #expect(style.sprite(active: false).frames[0] != style.sprite(active: true).frames[0], "\(style)")
    }
}
