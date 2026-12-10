import AppKit
import CoreText
@preconcurrency import StillHereCore
import SwiftUI

// MARK: - Paper and ink
//
// The interior is office paper printed in one ink. Three plies are the
// grounds (pink for the panel and Appearance, white for Overview, canary
// for Schedule); the ink is the accent the user picks, and prints every
// label, rule, pill, switch and icon; what the app fills in is typed in a
// near-black. In the dark appearance ("carbon") every ground turns carbon,
// the ink turns to a light tint of itself, and the typed text to near-white.

/// sRGB from `0xRRGGBB`.
private func srgb(_ v: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255, alpha: alpha)
}

/// Whether `appearance` is one of the dark ones.
private func isDark(_ appearance: NSAppearance) -> Bool {
    appearance.bestMatch(from: [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua])
        .map { $0 == .darkAqua || $0 == .accessibilityHighContrastDarkAqua } ?? false
}

enum Paper {
    /// A colour that follows light and dark: paper by day, carbon by night.
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> NSColor {
        NSColor(name: nil) { isDark($0) ? srgb(dark) : srgb(light) }
    }

    static let panelNS = dynamic(0xF5CBD3, 0x1D1E24)
    static let overviewNS = dynamic(0xF9F9F6, 0x1D1E24)
    static let scheduleNS = dynamic(0xF6E9A0, 0x1D1E24)
    static let bubbleNS = dynamic(0xF9F9F6, 0x2A2B33)
    static let typedNS = dynamic(0x20243A, 0xECEAEE)
    static let secondaryNS = dynamic(0x4D4859, 0xB7A9B1)

    /// The panel's pink ply; Appearance prints on it too.
    static let panel = Color(nsColor: panelNS)
    /// The white ply: Overview and the first launch.
    static let overview = Color(nsColor: overviewNS)
    /// The canary ply: Schedule.
    static let schedule = Color(nsColor: scheduleNS)
    /// The speech bubble.
    static let bubble = Color(nsColor: bubbleNS)
    /// Everything the app fills in: status, values, what the companion says.
    static let typed = Color(nsColor: typedNS)
    /// Detail lines, hints and shortcuts.
    static let secondary = Color(nsColor: secondaryNS)

    /// The scene's fixed colours: a canary sky with an ink sun by day, an
    /// ink sky with a pink moon and stars by night.
    static let canary = Color(nsColor: srgb(0xF6E9A0))
    static let pink = Color(nsColor: srgb(0xF5CBD3))
}

enum PrintInk {
    /// The ink for `accent`: the accent itself on paper, a light tint of it
    /// on carbon (72% of the way to white), so it keeps its hue at night.
    static func ns(_ accent: AccentColor) -> NSColor {
        let (r, g, b) = accent.rgb
        return NSColor(name: nil) { appearance in
            guard isDark(appearance) else { return NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
            let t = 0.72
            return NSColor(srgbRed: r + (1 - r) * t, green: g + (1 - g) * t, blue: b + (1 - b) * t, alpha: 1)
        }
    }

    static func color(_ accent: AccentColor) -> Color { Color(nsColor: ns(accent)) }

    /// The order the inks are offered in, with their names.
    static let order: [AccentColor] = [.peach, .blue, .lilac, .sage, .graphite]
}

extension AccentColor {
    /// The ink's name in Appearance.
    var inkName: String {
        switch self {
        case .peach: return "Red"
        case .blue: return "Blue"
        case .lilac: return "Violet"
        case .sage: return "Green"
        case .graphite: return "Black"
        }
    }
}

struct InkKey: EnvironmentKey {
    static let defaultValue: Color = PrintInk.color(.peach)
}

/// The ply a view is printed on; a chosen pill or a switch's knob takes it.
struct PaperKey: EnvironmentKey {
    static let defaultValue: Color = Paper.panel
}

extension EnvironmentValues {
    var ink: Color {
        get { self[InkKey.self] }
        set { self[InkKey.self] = newValue }
    }

    var paper: Color {
        get { self[PaperKey.self] }
        set { self[PaperKey.self] = newValue }
    }
}

extension View {
    /// Prints this view in `accent`'s ink on `paper`.
    func printed(_ accent: AccentColor, on paper: Color) -> some View {
        environment(\.ink, PrintInk.color(accent)).environment(\.paper, paper)
    }
}

// MARK: - Type

/// Archivo for printed words and Courier Prime for typed ones, both bundled
/// under the SIL Open Font License in Contents/Resources/Fonts. Without the
/// files (a plain `swift run`), SF Pro Compressed and Condensed and Apple's
/// Courier stand in.
enum Typeface {
    private static let wdth = 0x7764_7468 // 'wdth'
    private static let wght = 0x7767_6874 // 'wght'

    /// Registers the fonts in the app's Fonts folder, and in the folder
    /// `STILLHERE_FONTS` names (for `--self-check` runs outside the app).
    static func registerBundledFonts() {
        var dirs: [URL] = []
        if let resources = Bundle.main.resourceURL { dirs.append(resources.appendingPathComponent("Fonts")) }
        if let extra = ProcessInfo.processInfo.environment["STILLHERE_FONTS"] { dirs.append(URL(fileURLWithPath: extra)) }
        for dir in dirs {
            let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
            for url in files where ["ttf", "otf"].contains(url.pathExtension.lowercased()) {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }

    private static var cache: [String: NSFont] = [:]

    /// Archivo at a width (62…125) and weight (100…900), or nil without the font.
    static func archivo(_ size: CGFloat, width: CGFloat, weight: CGFloat) -> NSFont? {
        let key = "archivo.\(size).\(width).\(weight)"
        if let hit = cache[key] { return hit }
        let variation = NSFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        let descriptor = NSFontDescriptor(fontAttributes: [.family: "Archivo", variation: [wdth: width, wght: weight]])
        guard let font = NSFont(descriptor: descriptor, size: size), font.familyName == "Archivo" else { return nil }
        cache[key] = font
        return font
    }

    /// Courier Prime, else Apple's Courier.
    static func typedNS(_ size: CGFloat, bold: Bool = false) -> NSFont {
        NSFont(name: bold ? "CourierPrime-Bold" : "CourierPrime-Regular", size: size)
            ?? NSFont(name: bold ? "Courier-Bold" : "Courier", size: size)
            ?? NSFont.monospacedSystemFont(ofSize: size, weight: bold ? .bold : .regular)
    }

    /// The wordmark and printed titles: Archivo Condensed Black.
    static func wordmark(_ size: CGFloat) -> Font {
        if let f = archivo(size, width: 62, weight: 900) { return Font(f as CTFont) }
        return .system(size: size, weight: .black).width(.compressed)
    }

    /// Printed labels, pills and tabs: Archivo Condensed Bold, set in caps by the caller.
    static func printed(_ size: CGFloat, weight: CGFloat = 700) -> Font {
        if let f = archivo(size, width: 75, weight: weight) { return Font(f as CTFont) }
        return .system(size: size, weight: weight >= 800 ? .heavy : .bold).width(.condensed)
    }

    /// What the app fills in.
    static func typed(_ size: CGFloat, bold: Bool = false) -> Font {
        Font(typedNS(size, bold: bold) as CTFont)
    }
}

// MARK: - Building blocks

/// A thin rule in the ink, stronger with Increase Contrast.
struct PaperRule: View {
    @Environment(\.ink) private var ink
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Rectangle()
            .fill(ink.opacity(contrast == .increased ? 0.7 : 0.38))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// A printed caps label, with an SF Symbol in front when given.
struct PrintedLabel: View {
    var text: String
    var symbol: String? = nil
    var size: CGFloat = 11
    @Environment(\.ink) private var ink

    var body: some View {
        HStack(spacing: 5) {
            if let symbol {
                // Symbols differ in width; a fixed column keeps the words of
                // stacked labels on one edge.
                Image(systemName: symbol)
                    .font(.system(size: size, weight: .semibold))
                    .frame(width: (size * 1.45).rounded(), alignment: .center)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(Typeface.printed(size))
                .tracking(size * 0.1)
                .textCase(.uppercase)
        }
        .foregroundStyle(ink)
        .lineLimit(1)
        .fixedSize()
    }
}

/// A rounded pill for one choice among a few. Only the chosen one fills
/// with ink; the rest are outlined, and tint under the pointer.
struct Pill: View {
    var title: String
    var selected = false
    var hovered = false
    /// What VoiceOver reads when the short title isn't enough.
    var spoken: String? = nil
    /// A fixed width; nil shares the row equally.
    var width: CGFloat? = nil
    var height: CGFloat = 26
    var action: () -> Void
    @Environment(\.ink) private var ink
    @Environment(\.paper) private var paper

    var body: some View {
        Button { Motion.run(body: action) } label: {
            Text(title)
                .font(Typeface.printed(12))
                .tracking(0.72)
                .textCase(.uppercase)
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(selected ? paper : ink)
                .padding(.horizontal, 10)
                .frame(maxWidth: width == nil ? .infinity : nil)
                .frame(width: width, height: height)
                .background(Capsule().fill(selected ? ink : (hovered ? ink.opacity(0.11) : Color.clear)))
                .overlay(Capsule().strokeBorder(ink, lineWidth: 1.5))
                .animation(Motion.quick, value: hovered)
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .contentShape(.focusEffect, Capsule())
        .accessibilityLabel(spoken ?? title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The switch printed in ink: a filled track with a paper knob when on,
/// an outline with an ink knob when off. VoiceOver gets a real switch.
struct PrintedSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { PrintedSwitch(configuration: configuration) }
}

struct PrintedSwitch: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.ink) private var ink
    @Environment(\.paper) private var paper

    var body: some View {
        let on = configuration.isOn
        Button { Motion.run(Motion.snappy) { configuration.$isOn.wrappedValue.toggle() } } label: {
            ZStack(alignment: on ? .trailing : .leading) {
                Capsule().fill(on ? ink : Color.clear)
                Capsule().strokeBorder(ink, lineWidth: 1.5)
                Circle()
                    .fill(on ? paper : ink)
                    .frame(width: 13, height: 13)
                    .padding(3.5)
            }
            .frame(width: 34, height: 20)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .contentShape(.focusEffect, Capsule())
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

/// The main action as a solid ink capsule, any other as an outline.
struct PrintButton: View {
    var title: String
    var symbol: String? = nil
    var primary = true
    var action: () -> Void
    @Environment(\.ink) private var ink
    @Environment(\.paper) private var paper

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 11, weight: .bold)).accessibilityHidden(true)
                }
                Text(title).font(Typeface.printed(12.5)).tracking(1).textCase(.uppercase)
            }
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(primary ? paper : ink)
            .padding(.horizontal, 16)
            .frame(height: 32)
            .background(Capsule().fill(primary ? ink : Color.clear))
            .overlay(Capsule().strokeBorder(ink, lineWidth: 1.5))
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .contentShape(.focusEffect, Capsule())
    }
}

/// One fact: an icon and a printed label, the typed value on the right, a
/// thin rule under it. A long value truncates instead of wrapping.
struct FactRow<Value: View>: View {
    var label: String
    var symbol: String?
    @ViewBuilder var value: Value

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                PrintedLabel(text: label, symbol: symbol)
                Spacer(minLength: 8)
                value
                    .font(Typeface.typed(13))
                    .foregroundStyle(Paper.typed)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(.top, 7)
            .padding(.bottom, 6)
            PaperRule()
        }
        .accessibilityElement(children: .combine)
    }
}

extension FactRow where Value == Text {
    init(label: String, symbol: String?, value: String) {
        self.init(label: label, symbol: symbol) { Text(value) }
    }
}

/// Today's work hours as a printed rule: the start, a solid line for the
/// part behind us, a square for now, a dashed line for the rest, the end.
struct WorkdayRule: View {
    var progress: Double
    var start: String
    var end: String
    @Environment(\.ink) private var ink

    var body: some View {
        HStack(spacing: 8) {
            Text(start)
            GeometryReader { g in
                let p = CGFloat(min(1, max(0, progress)))
                let x = g.size.width * p
                ZStack(alignment: .leading) {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: 4))
                        path.addLine(to: CGPoint(x: g.size.width, y: 4))
                    }
                    .stroke(ink.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    Rectangle().fill(ink).frame(width: x, height: 2).offset(y: 0)
                    Rectangle().fill(ink).frame(width: 6, height: 6).offset(x: min(max(0, x - 3), g.size.width - 6))
                }
                .frame(height: 8)
            }
            .frame(height: 8)
            Text(end)
        }
        .font(Typeface.typed(11))
        .monospacedDigit()
        .foregroundStyle(Paper.typed)
        .motion(Motion.calm, value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Workday")
        .accessibilityValue("\(Int((progress * 100).rounded()))%, \(start) to \(end)")
    }
}

/// A speech bubble whose tail points left, near the bottom, at whoever is
/// talking.
struct SpeechBubble: Shape {
    var radius: CGFloat = 10
    var tail: CGFloat = 7
    /// Draws the outline this far inside the frame, for a stroke that
    /// stays within it.
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let left = r.minX + tail, right = r.maxX, top = r.minY, bottom = r.maxY
        let rad = min(radius, (bottom - top) / 2)
        var p = Path()
        p.move(to: CGPoint(x: left + rad, y: top))
        p.addArc(tangent1End: CGPoint(x: right, y: top), tangent2End: CGPoint(x: right, y: bottom), radius: rad)
        p.addArc(tangent1End: CGPoint(x: right, y: bottom), tangent2End: CGPoint(x: left, y: bottom), radius: rad)
        p.addArc(tangent1End: CGPoint(x: left, y: bottom), tangent2End: CGPoint(x: left, y: top), radius: rad)
        // The tail, on the left edge just above the bottom corner.
        p.addLine(to: CGPoint(x: left, y: bottom - 7))
        p.addLine(to: CGPoint(x: r.minX, y: bottom - 13))
        p.addLine(to: CGPoint(x: left, y: bottom - 19))
        p.addArc(tangent1End: CGPoint(x: left, y: top), tangent2End: CGPoint(x: right, y: top), radius: rad)
        p.closeSubpath()
        return p
    }
}

/// A line of typed text in a speech bubble, its tail on the left.
struct BubbleText: View {
    var line: String
    @Environment(\.ink) private var ink

    var body: some View {
        Text(line)
            .font(Typeface.typed(13))
            .lineSpacing(2)
            .foregroundStyle(Paper.typed)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, 17)
            .padding(.trailing, 10)
            .padding(.vertical, 7)
            .background(SpeechBubble().fill(Paper.bubble))
            .overlay(SpeechBubble(inset: 0.75).stroke(ink, lineWidth: 1.5))
    }
}

/// The companion and what it has to say, in a bubble beside it. The bubble
/// pops in when the line changes (each time the panel opens), and simply
/// appears with Reduce Motion.
struct CompanionSays: View {
    var style: IconStyle
    var active: Bool
    var line: String?
    var size: CGFloat = 48

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            MascotView(style: style, active: active, size: size)
            ZStack(alignment: .leading) {
                if let line {
                    BubbleText(line: line)
                        .id(line)
                        .transition(.asymmetric(insertion: .scale(scale: 0.86, anchor: .bottomLeading).combined(with: .opacity),
                                                removal: .opacity))
                }
            }
            .padding(.bottom, 16)
            .motion(Motion.snappy, value: line)
            .accessibilityHidden(true)
        }
    }
}

/// Text that types itself in, a character every 24 ms from `since`, the
/// way the status appears each time the panel opens. It stands complete
/// with Reduce Motion, once it has finished, and for VoiceOver throughout.
struct TypedIn: View {
    var text: String
    var since: Date
    static let perCharacter = 0.024
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let count = text.count
        Group {
            if reduceMotion {
                Text(text)
            } else {
                // One update per character; then the schedule runs out and the
                // view stops. An opening long past has every date behind it.
                TimelineView(.explicit(Self.ticks(count, from: since))) { ctx in
                    // A tick can land a moment early: count from its own date.
                    let now = max(ctx.date, Date())
                    let shown = min(count, max(0, Int(now.timeIntervalSince(since) / Self.perCharacter + 0.01)))
                    // The rest stays in the layout, clear, so the line never changes size.
                    Text(text.prefix(shown)) + Text(text.dropFirst(shown)).foregroundColor(.clear)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    /// One date per character, and one more just after the end, so a last
    /// tick that lands early can't leave the line a letter short.
    static func ticks(_ count: Int, from since: Date) -> [Date] {
        (0...count).map { since.addingTimeInterval(Double($0) * perCharacter) }
            + [since.addingTimeInterval(Double(count) * perCharacter + 0.1)]
    }
}

/// A short typed field on a rule, with a printed label in front: "OR 45m".
/// The rule turns dashed when what was typed can't be read.
struct TypedField: View {
    var label: String = "Or"
    var help: String
    var placeholder: String
    @Binding var text: String
    var invalid = false
    var width: CGFloat = 96
    var onSubmit: () -> Void
    @Environment(\.ink) private var ink

    var body: some View {
        HStack(spacing: 6) {
            PrintedLabel(text: label)
            ZStack(alignment: .leading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(Typeface.typed(15))
                        .foregroundStyle(Paper.secondary)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                TextField("", text: $text)
                    .textFieldStyle(.plain)
                    .font(Typeface.typed(15))
                    .foregroundStyle(Paper.typed)
                    .onSubmit(onSubmit)
                    .accessibilityLabel(help)
            }
        }
        .padding(.horizontal, 4)
        .frame(width: width, height: 28)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.clear)
                .frame(height: 1.5)
                .overlay(
                    Path { p in p.move(to: .zero); p.addLine(to: CGPoint(x: width, y: 0)) }
                        .stroke(ink, style: StrokeStyle(lineWidth: 1.5, dash: invalid ? [3, 2] : []))
                )
        }
        .help(help)
    }
}

/// A problem, printed in ink right under the control it is about.
struct PrintedError: View {
    var text: String
    @Environment(\.ink) private var ink

    var body: some View {
        Label(text, systemImage: "exclamationmark.circle")
            .font(.system(size: 12.5))
            .foregroundStyle(ink)
            .transition(.opacity.combined(with: .move(edge: .top)))
            .accessibilityLabel("Error: \(text)")
    }
}

/// A menu-style row at the bottom of the panel.
struct PaperMenuRow: View {
    var title: String
    var shortcut: String? = nil
    var hovered = false
    var action: () -> Void
    @Environment(\.ink) private var ink

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title).foregroundStyle(Paper.typed)
                Spacer(minLength: 8)
                if let shortcut {
                    Text(shortcut).foregroundStyle(Paper.secondary).accessibilityHidden(true)
                }
            }
            .font(.system(size: 13))
            .padding(.horizontal, 8)
            .frame(height: 24)
            .background(shape.fill(hovered ? ink.opacity(0.12) : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contentShape(.focusEffect, shape)
    }
}
