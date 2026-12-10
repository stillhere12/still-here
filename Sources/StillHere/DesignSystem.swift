import AppKit
@preconcurrency import StillHereCore
import SwiftUI

// MARK: - Tokens
//
// System colours and fonts throughout, so the app follows light and dark
// mode, the user's accent and text size, and looks at home next to System
// Settings. One accent colour, picked in Appearance, marks what is on,
// chosen or the main action; everything else stays neutral. Liquid Glass
// marks the same things on macOS 26 and later: the chosen chip, the days
// that are on, the knob you drag, the main button.

enum Metrics {
    // Spacing: one scale on a 4 pt grid. Every gap and inset in the app is
    // one of these steps, or a named token below built from them.
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32

    // Radii. A rounded shape inset by `p` inside another uses the outer
    // radius minus `p`, so nested corners stay concentric.
    /// Menu rows in the panel.
    static let rowHighlightRadius: CGFloat = xs
    /// Groups, the banner's glass plate, mascot tiles, the panel's scene tile.
    static let groupRadius: CGFloat = s
    /// Modules in the menu bar panel, like Control Center's.
    static let moduleRadius: CGFloat = m
    /// The Overview banner.
    static let heroRadius: CGFloat = l
    /// The banner's plate sits this far in from its edge.
    static let heroInset: CGFloat = xs
    /// Concentric with the banner: 20 − 8 = 12, the group radius.
    static let plateRadius: CGFloat = heroRadius - heroInset
    /// The old name for tiles; the same as a group.
    static let tileRadius: CGFloat = groupRadius
    /// Icon tiles round their corners by this share of their side, like
    /// the tiles in System Settings.
    static let tileCornerRatio: CGFloat = 0.25
    /// The symbol on an icon tile, as a share of the tile.
    static let tileGlyphRatio: CGFloat = 0.56

    // Lines.
    static let hairline: CGFloat = 0.5
    static let selectionStroke: CGFloat = 2
    static let errorStroke: CGFloat = 1.5
    static let focusRing: CGFloat = 3

    // Window and page.
    /// A unified toolbar row, where the page title sits. The Settings
    /// window measures its real height (`SettingsNav.titleBarHeight`).
    static let titleBar: CGFloat = 52
    static let sidebarWidth: CGFloat = 200
    /// The collapsed sidebar: one column of section icons.
    static let railItem: CGFloat = 36
    static let railTile: CGFloat = 24
    static let railWidth: CGFloat = railItem + s * 2
    static let sidebarInset: CGFloat = m
    static let windowMinWidth: CGFloat = 720
    static let windowMinHeight: CGFloat = 520
    static let pagePadding: CGFloat = xl
    /// From the title bar row to the first thing on a page.
    static let pageTop: CGFloat = xs
    /// The widest a settings page gets, padding included: it fills the
    /// window at the usual sizes and is centred in a wider one.
    static let pageWidth: CGFloat = 880
    static let sectionGap: CGFloat = xl

    // Rows.
    static let rowPadding: CGFloat = s
    static let rowPaddingV: CGFloat = xs
    static let rowHeight: CGFloat = 44
    static let rowTile: CGFloat = xl
    static let sidebarTile: CGFloat = l
    /// Between a row title and the hint under it.
    static let lineGap: CGFloat = 2
    /// Where row titles start: row padding, the tile column, a gap.
    static let textInset: CGFloat = rowPadding + rowTile + s

    // Controls.
    /// Chips, fields and time chips.
    static let controlHeight: CGFloat = 28
    static let chipPadding: CGFloat = s
    static let fieldWidth: CGFloat = 80
    static let day: CGFloat = 36
    static let knob: CGFloat = 24
    static let knobGlyph: CGFloat = 12
    static let rail: CGFloat = 4
    /// The timeline's hour labels.
    static let scale: CGFloat = 12
    static let bar: CGFloat = 4
    static let dot: CGFloat = 8
    static let orb: CGFloat = 20
    static let orbRim: CGFloat = 4
    static let orbDot: CGFloat = 8
    /// How far a pressed control shrinks; large tiles shrink less, so both
    /// move about the same few points.
    static let pressScale: CGFloat = 0.96
    static let tilePressScale: CGFloat = 0.98
    /// A knob grows this much while it is dragged (without Liquid Glass,
    /// which lifts by itself).
    static let liftScale: CGFloat = 1.15

    // The Overview banner.
    static let heroHeight: CGFloat = 168
    /// The open stretch of scene beside the plate, where the mascot stands.
    static let heroStage: CGFloat = 128
    static let heroMascot: CGFloat = 64
    static let heroPadding: CGFloat = m
    static let heroButton: CGFloat = 64

    // Appearance.
    /// The mascot in a companion tile: its 16 px art at three points a pixel.
    static let mascotTile: CGFloat = 48
    /// The narrowest a companion tile gets; six fit across a full page.
    static let mascotTileWidth: CGFloat = 88
    /// Tiles laid out inside a group's padding.
    static let cellRadius: CGFloat = xs
    /// The app icon in the sidebar and in About. The artwork has a margin,
    /// so the visible square is about 32 pt.
    static let appIcon: CGFloat = 40

    // The menu bar panel, measured off the system's Wi-Fi menu: row
    // highlights sit 6 pt in from the edge, text 8 pt further in (14 pt
    // in all), 28 pt round icons, 24 pt plain rows.
    static let panelWidth: CGFloat = 300
    static let menuInset: CGFloat = 6
    static let menuTextInset: CGFloat = xs
    static let menuEdge: CGFloat = menuInset + menuTextInset
    static let menuTitleHeight: CGFloat = 36
    static let menuIcon: CGFloat = 28
    static let menuGlyph: CGFloat = 13
    static let menuIconRowHeight: CGFloat = 44
    static let menuRowHeight: CGFloat = 24
    static let menuSeparatorGap: CGFloat = 5
}

/// Text styles, after System Settings: a bold title in the title bar row,
/// bold group titles, 13 pt rows, 11 pt hints.
extension Font {
    static var pageTitle: Font { .title3.bold() }
    static var groupTitle: Font { .headline }
    /// Hints under row titles, group footers, small status text.
    static var hint: Font { .subheadline }
    /// A section label in the menu bar panel, as in a menu.
    static var panelSection: Font { .subheadline.weight(.semibold) }
    /// The status line on the Overview banner.
    static var heroTitle: Font { .system(.title2, design: .rounded, weight: .semibold) }
    /// Words on chips.
    static var chip: Font { .callout.weight(.medium) }
}

enum Motion {
    /// Quick, slightly springy: toggles, chips, selection.
    static let snappy = Animation.spring(response: 0.32, dampingFraction: 0.82)
    /// Calm: state changes, things appearing.
    static let calm = Animation.spring(response: 0.45, dampingFraction: 0.9)
    /// Hover highlights: a short colour fade with no travel, so it stays
    /// under Reduce Motion (which swaps movement for fades).
    static let quick = Animation.easeOut(duration: 0.12)
    /// Page changes: a short cross-fade. The sidebar is navigation, so
    /// nothing slides in.
    static let page = Animation.easeInOut(duration: 0.18)
    /// How long "Access granted" stays before it folds away.
    static let successHold: TimeInterval = 2.4

    static var reduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    /// `animation`, or none when the user asked for reduced motion.
    static func run(_ animation: Animation = snappy, body: () -> Void) {
        if reduced { body() } else { withAnimation(animation, body) }
    }

    /// For `.animation(_:value:)`: `animation`, or nil under reduced motion.
    static func unlessReduced(_ animation: Animation) -> Animation? {
        reduced ? nil : animation
    }
}

extension View {
    /// `.animation(_:value:)` that stands still with Reduce Motion, and
    /// follows the setting live while the view is open.
    func motion<V: Equatable>(_ animation: Animation, value: V) -> some View {
        modifier(MotionAnimation(animation: animation, value: value))
    }
}

struct MotionAnimation<V: Equatable>: ViewModifier {
    var animation: Animation
    var value: V
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

/// False while nobody can see the view (popover closed, window covered or
/// minimised), so looping animations stop and cost nothing.
struct AmbientMotionKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var ambientMotion: Bool {
        get { self[AmbientMotionKey.self] }
        set { self[AmbientMotionKey.self] = newValue }
    }
}

/// Whether Liquid Glass may be drawn. True by default; the snapshot tool
/// sets it false when it has to draw off screen, where glass doesn't render.
/// Every glass helper below then draws its flat look instead.
struct GlassEnabledKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var glassEnabled: Bool {
        get { self[GlassEnabledKey.self] }
        set { self[GlassEnabledKey.self] = newValue }
    }
}

/// The colour of the page a row sits on; row tiles take it unless they ask
/// for another. Settings sets it per section.
struct SectionTintKey: EnvironmentKey {
    static let defaultValue: Color = TileColor.general
}

extension EnvironmentValues {
    var sectionTint: Color {
        get { self[SectionTintKey.self] }
        set { self[SectionTintKey.self] = newValue }
    }
}

/// Whether this build and this system draw Liquid Glass: macOS 26 or later,
/// built with a compiler that knows the API.
enum LiquidGlass {
    static let available: Bool = {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) { return true }
        #endif
        return false
    }()
}

/// Whether the popover or the Settings window is on screen. AppKit code
/// sets it; the root view passes it down as `ambientMotion`.
final class Onscreen: ObservableObject {
    @Published var visible = false {
        didSet {
            if visible, !oldValue {
                shows += 1
                shownAt = Date()
            }
        }
    }
    /// How many times it has come on screen. Quips use it, so each opening
    /// of the panel brings a new line.
    private(set) var shows = 0
    /// When it last came on screen: the panel's status types in from here.
    private(set) var shownAt = Date.distantPast
}

/// VoiceOver announcements, for results that appear away from the control
/// the user is on (a timer set, a typing error). Silent without VoiceOver.
enum A11y {
    @MainActor static func announce(_ text: String) {
        guard NSWorkspace.shared.isVoiceOverEnabled else { return }
        NSAccessibility.post(element: NSApplication.shared, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
}

extension AccentColor {
    var color: Color {
        let (r, g, b) = rgb
        return Color(.sRGB, red: r, green: g, blue: b)
    }

    var title: String {
        switch self {
        case .blue: return "Blue"
        case .lilac: return "Lilac"
        case .sage: return "Sage"
        case .peach: return "Peach"
        case .graphite: return "Graphite"
        }
    }
}

extension IconStyle {
    var displayName: String { title.prefix(1).uppercased() + title.dropFirst() }
}

/// Icon tile colours, after System Settings: one per Settings section. Rows
/// take their page's colour, grey for general settings, and orange or green
/// only for a problem and its fix.
enum TileColor {
    static let overview = Color(nsColor: .systemBlue)
    static let schedule = Color(nsColor: .systemOrange)
    static let activity = Color(nsColor: .systemGreen)
    static let appearance = Color(nsColor: .systemPurple)
    static let messages = Color(nsColor: .systemTeal)
    static let general = Color(nsColor: .systemGray)
    static let attention = Color(nsColor: .systemOrange)
    static let done = Color(nsColor: .systemGreen)
}

/// Faint fills that work in light and dark mode. Lines get stronger with
/// Increase Contrast.
enum Surface {
    static let group = Color.primary.opacity(0.045)
    static let groupStroke = Ink.shade(0.068, high: 0.3)
    static let control = Color.primary.opacity(0.07)
    /// `control` under the pointer.
    static let controlHover = Color.primary.opacity(0.11)
    /// Inside a text field: a little lighter than what's around it in both
    /// modes, like AppKit's fields (textBackgroundColor is near black in
    /// dark mode and reads as a hole next to the chips).
    static let field = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(white: 1, alpha: 0.08)
            : NSColor(white: 1, alpha: 0.9)
    })
    /// Text field outline; 3:1 or more on both sides with Increase Contrast.
    static let fieldStroke = Ink.shade(0.12, high: 0.5)
    /// A slider knob without Liquid Glass: white, light grey in dark mode.
    static let knob = Ink.adaptive { dark, _ in NSColor(white: dark ? 0.8 : 1, alpha: 1) }
    /// A control drawn on an accent fill, like the power circle when on.
    static let onAccent = Color.white.opacity(0.2)
    /// The Overview banner's plate without Liquid Glass: the window colour,
    /// nearly opaque, so its text stays readable over the scene.
    static let plate = Color(nsColor: .windowBackgroundColor).opacity(0.9)
    /// Icon tiles: light from above, and a brighter top edge.
    static let tileSheen = Color.white.opacity(0.24)
    static let tileRim = Color.white.opacity(0.5)

    /// A chip-like control: the accent when chosen, faint grey otherwise, a
    /// shade deeper under the pointer. The chosen one keeps its full accent,
    /// as a selected segment does, so white text on it stays above 4.5:1.
    static func controlFill(selected: Bool, hovered: Bool, accent: Color) -> Color {
        if selected { return accent }
        return hovered ? controlHover : control
    }

    /// A chosen tile: a light wash of the accent.
    static func selectedTint(_ accent: Color) -> Color { accent.opacity(0.12) }

    /// The old Overview hero wash; kept for callers.
    static func hero(_ accent: Color, active: Bool) -> LinearGradient {
        LinearGradient(colors: active ? [accent.opacity(0.14), accent.opacity(0.03)] : [group, group],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// Text colours that keep WCAG AA contrast (4.5:1) on every fill the app
/// draws, in light and dark mode, and grow stronger with Increase Contrast.
/// The system `.secondary` is 50% black in light mode: 3.8:1 on a group.
enum Ink {
    /// Secondary text: 4.6:1 or more on the window, groups and chips (5:1 in
    /// light mode).
    static let secondary = shade(0.6, high: 0.8)
    /// Error text and outlines: system orange is 1.7:1 on a light group, so
    /// light mode uses a deeper orange (4.9:1).
    static let warning = adaptive { dark, high in
        if dark { return NSColor(srgbRed: 1, green: high ? 0.72 : 0.624, blue: high ? 0.3 : 0.039, alpha: 1) }
        return NSColor(srgbRed: high ? 0.52 : 0.639, green: high ? 0.2 : 0.259, blue: 0, alpha: 1)
    }

    /// Black in light mode and white in dark mode at `alpha`, or at `high`
    /// with Increase Contrast.
    static func shade(_ alpha: CGFloat, high: CGFloat) -> Color {
        adaptive { dark, contrast in NSColor(white: dark ? 1 : 0, alpha: contrast ? high : alpha) }
    }

    /// A colour that AppKit resolves for each appearance, including the
    /// high-contrast ones that Increase Contrast switches to.
    static func adaptive(_ pick: @escaping @Sendable (_ dark: Bool, _ high: Bool) -> NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua])
            return pick(match == .darkAqua || match == .accessibilityHighContrastDarkAqua,
                        match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua)
        })
    }
}

extension View {
    /// Outlines a custom control when Increase Contrast or Differentiate
    /// Without Color is on, so its edge and its selected state don't rest on
    /// a faint fill or on colour alone.
    func controlOutline<S: InsettableShape>(_ shape: S, selected: Bool = false) -> some View {
        modifier(ControlOutline(shape: shape, selected: selected))
    }
}

struct ControlOutline<S: InsettableShape>: ViewModifier {
    var shape: S
    var selected: Bool
    @Environment(\.colorSchemeContrast) var contrast
    @Environment(\.accessibilityDifferentiateWithoutColor) var differentiate

    @ViewBuilder func body(content: Content) -> some View {
        if contrast == .increased || differentiate {
            content.overlay(shape.strokeBorder(Color.primary.opacity(selected ? 0.85 : 0.45),
                                               lineWidth: selected ? Metrics.selectionStroke : 1))
        } else {
            content
        }
    }
}

// MARK: - Shared view state
//
// Views here can't keep @State, so small shared objects hold what they need
// to remember: what is under the pointer, which timer chip is running, the
// "Access granted" moment.

/// Which control is under the pointer, by id. A window keeps one of these:
/// the menu bar panel its own, Settings the shared `settings` one, which
/// outlives its pages being rebuilt.
final class HoverState: ObservableObject {
    static let settings = HoverState()
    static let panel = HoverState()
    @Published var id: String?

    /// For `.onHover`: `id` is hovered while the pointer is inside it.
    func track(_ id: String) -> (Bool) -> Void {
        { inside in
            if inside {
                if self.id != id { self.id = id }
            } else if self.id == id {
                self.id = nil
            }
        }
    }
}

/// The "Stop after" preset that started the running timer, so its chip
/// stays lit while the countdown runs, in Settings and in the panel alike.
final class TimerChoice: ObservableObject {
    static let shared = TimerChoice()
    @Published private(set) var secs: Int?
    private var chosenAt = Date.distantPast

    /// A preset was picked; nil for a typed time or a cancelled timer.
    func choose(_ secs: Int?) {
        chosenAt = Date()
        if self.secs != secs { self.secs = secs }
    }

    /// The preset to light: the one picked, while its timer runs. It lights
    /// at once, before the engine first reports the countdown, and not for
    /// a longer timer set some other way.
    func lit(_ stopIn: Double?) -> Int? {
        guard let secs else { return nil }
        if let stopIn { return stopIn <= Double(secs) + 2 ? secs : nil }
        return Date().timeIntervalSince(chosenAt) < 2 ? secs : nil
    }
}

/// A short "Access granted" beat after the Accessibility callout goes away,
/// shown where the callout was, then folded away.
final class AccessBeat: ObservableObject {
    static let shared = AccessBeat()
    @Published private(set) var showing = false
    private var generation = 0

    /// Holds the beat on or off without its timer, for the self-check's
    /// screenshots.
    func hold(_ on: Bool) {
        generation += 1
        if showing != on { showing = on }
    }

    func celebrate() {
        generation += 1
        let mine = generation
        Motion.run(Motion.calm) { showing = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + Motion.successHold) { [weak self] in
            guard let self, self.generation == mine else { return }
            Motion.run(Motion.calm) { self.showing = false }
        }
    }
}

/// Lets one selection highlight move from the old choice to the new one
/// among a group of chips, tiles or swatches.
struct SelectionGroup {
    var id: String
    var namespace: Namespace.ID
}

extension View {
    /// Marks this as `group`'s selection highlight, so it slides to the new
    /// choice when the selection changes inside `Motion.run`.
    @ViewBuilder func selectionHighlight(_ group: SelectionGroup?) -> some View {
        if let group {
            self.matchedGeometryEffect(id: group.id, in: group.namespace)
        } else {
            self
        }
    }
}

// MARK: - Liquid Glass
//
// Every use of glass goes through these helpers. Each one draws real system
// glass on macOS 26 and later (so it follows the Liquid Glass slider in
// System Settings), and a flat look before that or when `glassEnabled` is
// off. The glass calls sit in `#if compiler(>=6.2)` blocks, so older
// toolchains still build.

/// How a piece of glass looks.
struct GlassLook {
    /// Tints the glass, for what is on or chosen.
    var tint: Color? = nil
    /// Answers the pointer, for glass that is itself a control.
    var interactive = false
    /// The clearer variant, for small rims over colour.
    var clear = false
}

extension View {
    /// Liquid Glass in `shape` behind this view, or `fallback` filling the
    /// shape (with a hairline `edge`) where glass isn't drawn.
    func glassSurface<S: InsettableShape, F: ShapeStyle>(_ look: GlassLook = GlassLook(), in shape: S, fallback: F,
                                                          edge: Color? = Surface.groupStroke) -> some View {
        modifier(GlassSurface(look: look, shape: shape, fallback: AnyShapeStyle(fallback), edge: edge))
    }

    /// The main action: a prominent glass button on macOS 26, a filled one
    /// before that.
    func primaryButton() -> some View { modifier(PrimaryButton()) }

    /// A secondary action: a glass button on macOS 26, the standard push
    /// button before that.
    func secondaryButton() -> some View { modifier(SecondaryButton()) }

    /// Pins `band` over the top of this view. On macOS 26 the content
    /// scrolls under it with the system scroll edge effect; before that the
    /// band sits above the content.
    func titleBand<Band: View>(_ band: Band) -> some View { modifier(TitleBand(band: band)) }
}

struct GlassSurface<S: InsettableShape>: ViewModifier {
    var look: GlassLook
    var shape: S
    var fallback: AnyShapeStyle
    var edge: Color?
    @Environment(\.glassEnabled) var glassEnabled

    @ViewBuilder func body(content: Content) -> some View {
        if glassEnabled {
            glass(content)
        } else {
            flat(content)
        }
    }

    func flat(_ content: Content) -> some View {
        content
            .background(shape.fill(fallback))
            .overlay {
                if let edge { shape.strokeBorder(edge, lineWidth: Metrics.hairline) }
            }
    }
}

/// Lets the glass shapes inside it render together and flow into each other
/// (a GlassEffectContainer); just the content where glass isn't drawn.
/// Shapes closer than `spacing` start to merge.
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat?
    @ViewBuilder var content: Content
    @Environment(\.glassEnabled) var glassEnabled

    var body: some View {
        if glassEnabled {
            container
        } else {
            content
        }
    }
}

/// The chosen one among chips or tiles: an accent shape that slides to the
/// new choice. Solid, not glass: glass drawn behind a label inside a glass
/// container covered the label.
struct SelectionThumb<S: InsettableShape>: View {
    var shape: S
    var accent: Color
    var group: SelectionGroup? = nil
    /// Filled with the accent (chips); a light accent wash for tiles, whose
    /// accent ring the tile draws itself.
    var tinted = true

    var body: some View {
        shape.fill(tinted ? accent : Surface.selectedTint(accent)).selectionHighlight(group)
    }
}

struct PrimaryButton: ViewModifier {
    @Environment(\.glassEnabled) var glassEnabled

    @ViewBuilder func body(content: Content) -> some View {
        if glassEnabled {
            glass(content)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

struct SecondaryButton: ViewModifier {
    @Environment(\.glassEnabled) var glassEnabled

    @ViewBuilder func body(content: Content) -> some View {
        if glassEnabled {
            glass(content)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

struct TitleBand<Band: View>: ViewModifier {
    var band: Band

    func body(content: Content) -> some View { pinned(content) }

    func stacked(_ content: Content) -> some View {
        VStack(spacing: 0) {
            band
            content
        }
    }
}

#if compiler(>=6.2)
@available(macOS 26.0, *)
extension GlassLook {
    var glass: Glass {
        let base: Glass = clear ? Glass.clear : Glass.regular
        return base.tint(tint).interactive(interactive)
    }
}

extension GlassSurface {
    @ViewBuilder func glass(_ content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(look.glass, in: shape)
        } else {
            flat(content)
        }
    }
}

extension GlassGroup {
    @ViewBuilder var container: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}

extension PrimaryButton {
    @ViewBuilder func glass(_ content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

extension SecondaryButton {
    @ViewBuilder func glass(_ content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glass)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

extension TitleBand {
    @ViewBuilder func pinned(_ content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.safeAreaBar(edge: .top, spacing: 0) { band }
        } else {
            stacked(content)
        }
    }
}
#else
extension GlassSurface {
    func glass(_ content: Content) -> some View { flat(content) }
}

extension GlassGroup {
    var container: some View { content }
}

extension PrimaryButton {
    func glass(_ content: Content) -> some View { content.buttonStyle(.borderedProminent) }
}

extension SecondaryButton {
    func glass(_ content: Content) -> some View { content.buttonStyle(.bordered) }
}

extension TitleBand {
    func pinned(_ content: Content) -> some View { stacked(content) }
}
#endif

// MARK: - Version-gated polish
//
// The app supports macOS 13. Newer effects (SF Symbol animations, rolling
// numbers) switch on where the system has them. Each one stands still with
// Reduce Motion; the pulse also stops while nobody can see it.

extension View {
    /// Repeating pulse on an SF Symbol while `active` (macOS 14+).
    @ViewBuilder func symbolPulse(_ active: Bool) -> some View {
        if #available(macOS 14.0, *) {
            modifier(SymbolPulse(active: active))
        } else {
            self
        }
    }

    /// One bounce of an SF Symbol whenever `value` changes (macOS 14+), none
    /// under reduced motion (the value it watches then never changes).
    @ViewBuilder func symbolBounce<V: Equatable>(on value: V) -> some View {
        if #available(macOS 14.0, *) {
            modifier(SymbolBounce(value: value))
        } else {
            self
        }
    }

    /// Cross-fades one SF Symbol into another (macOS 14+).
    func symbolReplace() -> some View { modifier(SymbolReplace()) }

    /// Digits roll when a number changes (macOS 14+).
    func rollingNumbers() -> some View { modifier(RollingNumbers()) }
}

@available(macOS 14.0, *)
struct SymbolPulse: ViewModifier {
    var active: Bool
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.ambientMotion) var ambient

    func body(content: Content) -> some View {
        content.symbolEffect(.pulse, options: .repeating, isActive: active && ambient && !reduceMotion)
    }
}

@available(macOS 14.0, *)
struct SymbolBounce<V: Equatable>: ViewModifier {
    var value: V
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    func body(content: Content) -> some View {
        // With Reduce Motion the trigger never changes, so it never bounces.
        let trigger: V? = reduceMotion ? nil : value
        return content.symbolEffect(.bounce, value: trigger)
    }
}

struct SymbolReplace: ViewModifier {
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    @ViewBuilder func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            if #available(macOS 14.0, *) {
                content.contentTransition(.symbolEffect(.replace))
            } else {
                content
            }
        }
    }
}

struct RollingNumbers: ViewModifier {
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    @ViewBuilder func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            if #available(macOS 14.0, *) {
                content.contentTransition(.numericText())
            } else {
                content
            }
        }
    }
}

// MARK: - Building blocks

/// A System Settings style icon: a white SF Symbol on a rounded colour
/// tile, lit softly from above with a brighter top edge.
struct IconTile: View {
    var symbol: String
    var color: Color
    var size: CGFloat = Metrics.rowTile
    /// The symbol bounces once whenever this changes (macOS 14+).
    var bounce = 0

    var body: some View {
        Image(systemName: symbol)
            .symbolRenderingMode(.monochrome)
            .font(.system(size: size * Metrics.tileGlyphRatio, weight: .semibold))
            .foregroundStyle(Color.white)
            .symbolBounce(on: bounce)
            .frame(width: size, height: size)
            .background(TileFace(color: color, size: size))
            .accessibilityHidden(true)
    }
}

/// The face of an icon tile: the colour, a sheen from the top, a lit rim.
struct TileFace: View {
    var color: Color
    var size: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * Metrics.tileCornerRatio, style: .continuous)
        ZStack {
            shape.fill(color)
            shape.fill(LinearGradient(colors: [Surface.tileSheen, Color.clear], startPoint: .top, endPoint: .bottom))
            shape.strokeBorder(LinearGradient(colors: [Surface.tileRim, Color.clear], startPoint: .top, endPoint: .center),
                               lineWidth: Metrics.hairline)
        }
    }
}

/// A titled group of rows on a soft rounded background. The title is bold
/// and primary, like a section header in System Settings. `bare` drops the
/// background, for content that brings its own (a grid of tiles).
struct SettingsGroup<Content: View>: View {
    var title: String?
    var footer: String?
    var bare = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.xs) {
            if let title {
                Text(title)
                    .font(.groupTitle)
                    .padding(.leading, Metrics.xxs)
                    .accessibilityAddTraits(.isHeader)
            }
            if bare {
                VStack(alignment: .leading, spacing: 0) { content }
            } else {
                VStack(alignment: .leading, spacing: 0) { content }
                    .background(RoundedRectangle(cornerRadius: Metrics.groupRadius, style: .continuous).fill(Surface.group))
                    .overlay(RoundedRectangle(cornerRadius: Metrics.groupRadius, style: .continuous)
                        .strokeBorder(Surface.groupStroke, lineWidth: Metrics.hairline))
            }
            if let footer {
                Text(footer)
                    .font(.hint)
                    .foregroundStyle(Ink.secondary)
                    .padding(.horizontal, Metrics.xxs)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// One line inside a group: an icon tile, title, hint, trailing control.
/// Tiles sit in one column, titles in the next, trailing controls on the
/// right edge, all centred on the row.
struct SettingsRow<Trailing: View>: View {
    var symbol: String?
    /// Tile colour. By default the page's colour (`sectionTint`); pass one
    /// for grey general settings or an orange warning.
    var tint: Color? = nil
    var title: String
    var hint: String?
    /// The trailing control carries `title` as its own label (a switch), so
    /// VoiceOver reads the row once, as that control.
    var labelsControl = false
    /// Without a symbol, start the title in the text column anyway, under
    /// the titles of the rows around it.
    var indent = false
    @ViewBuilder var trailing: Trailing
    @Environment(\.sectionTint) var sectionTint

    var body: some View {
        HStack(alignment: .center, spacing: Metrics.s) {
            leading
            labels
            Spacer(minLength: Metrics.s)
            trailing
        }
        .padding(.horizontal, Metrics.rowPadding)
        .padding(.vertical, Metrics.rowPaddingV)
        .frame(minHeight: Metrics.rowHeight)
    }

    @ViewBuilder private var leading: some View {
        if let symbol {
            IconTile(symbol: symbol, color: tint ?? sectionTint)
        } else if indent {
            Color.clear
                .frame(width: Metrics.rowTile, height: Metrics.rowTile)
                .accessibilityHidden(true)
        }
    }

    private var labels: some View {
        VStack(alignment: .leading, spacing: Metrics.lineGap) {
            Text(title).font(.body)
            if let hint {
                Text(hint)
                    .font(.hint)
                    .foregroundStyle(Ink.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHidden(labelsControl)
    }
}

extension SettingsRow where Trailing == EmptyView {
    init(symbol: String? = nil, tint: Color? = nil, title: String, hint: String? = nil, indent: Bool = false) {
        self.init(symbol: symbol, tint: tint, title: title, hint: hint, indent: indent) { EmptyView() }
    }
}

/// A hairline between rows, starting at the text column.
struct RowDivider: View {
    var inset: CGFloat = Metrics.textInset
    var body: some View {
        Rectangle().fill(Surface.groupStroke).frame(height: Metrics.hairline).padding(.leading, inset)
    }
}

/// Padding wrapper for free content inside a group. Pass
/// `inset: Metrics.textInset` to line it up with the row titles, and
/// `top: 0` when it continues the row above it.
struct GroupContent<Content: View>: View {
    var inset: CGFloat = Metrics.rowPadding
    var top: CGFloat = Metrics.s
    var bottom: CGFloat = Metrics.s
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.leading, inset)
            .padding(.trailing, Metrics.rowPadding)
            .padding(.top, top)
            .padding(.bottom, bottom)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A rounded pill for quick choices. The chosen one is an accent pill that
/// slides to the next choice.
struct Chip: View {
    var title: String
    var selected = false
    var accent: Color
    /// What VoiceOver reads, when the short title isn't enough.
    var spoken: String? = nil
    /// Share the row's width equally with the other chips.
    var fill = false
    /// Under the pointer; the caller tracks it with a `HoverState`.
    var hovered = false
    /// Chips that pick one value share a group, so the selection moves.
    var group: SelectionGroup? = nil
    var action: () -> Void

    var body: some View {
        Button { Motion.run(body: action) } label: { label }
            .buttonStyle(PressableStyle())
            .contentShape(.focusEffect, Capsule())
            .accessibilityLabel(spoken ?? title)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityInputLabels(inputLabels)
    }

    private var label: some View {
        Text(title)
            .font(.chip)
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(selected ? Color.white : Color.primary)
            .padding(.horizontal, Metrics.chipPadding)
            .frame(maxWidth: fill ? .infinity : nil)
            .frame(height: Metrics.controlHeight)
            .background { chipFace }
            .animation(Motion.quick, value: hovered)
            .controlOutline(Capsule(), selected: selected)
            .contentShape(Capsule())
    }

    @ViewBuilder private var chipFace: some View {
        if selected {
            SelectionThumb(shape: Capsule(), accent: accent, group: group)
        } else {
            Capsule().fill(Surface.controlFill(selected: false, hovered: hovered, accent: accent))
        }
    }

    /// Voice Control answers to the words on the chip and to the longer name.
    private var inputLabels: [Text] {
        [Text(verbatim: title)] + (spoken.map { [Text(verbatim: $0)] } ?? [])
    }
}

/// Shrinks a little while pressed. Large tiles pass a smaller change, so
/// the motion stays about the same few points.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = Metrics.pressScale

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !Motion.reduced ? scale : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Motion.unlessReduced(Motion.snappy), value: configuration.isPressed)
    }
}

/// A small text field shaped like the chips next to it: a glass capsule on
/// macOS 26. `label` names it for VoiceOver; `hint` explains the format in
/// the tooltip and to VoiceOver.
struct InlineField: View {
    var label: String
    var hint: String
    var placeholder: String
    @Binding var text: String
    var width: CGFloat = Metrics.fieldWidth
    var invalid = false
    var onSubmit: () -> Void

    var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.plain)
            .font(.callout)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.xs)
            .frame(width: width, height: Metrics.controlHeight)
            .glassSurface(GlassLook(interactive: true), in: Capsule(), fallback: Surface.field, edge: Surface.fieldStroke)
            .overlay(Capsule().strokeBorder(invalid ? Ink.warning : Color.clear, lineWidth: Metrics.errorStroke))
            .onSubmit(onSubmit)
            .accessibilityLabel(label)
            .accessibilityHint(hint)
            .help(hint)
    }
}

/// A short problem message shown right under the control it is about.
struct InlineError: View {
    var text: String
    var body: some View {
        Label(text, systemImage: "exclamationmark.circle.fill")
            .font(.hint)
            .foregroundStyle(Ink.warning)
            .padding(.leading, Metrics.textInset)
            .padding(.trailing, Metrics.rowPadding)
            .padding(.bottom, Metrics.s)
            .transition(.opacity.combined(with: .move(edge: .top)))
            .accessibilityLabel("Error: \(text)")
    }
}

/// The pixel mascot, animated, drawn in any colour. It holds still with
/// Reduce Motion and while nobody can see it.
struct SpriteView: View {
    var sprite: PixelSprite
    var size: CGFloat = Metrics.xxl
    var color: Color = .primary
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.ambientMotion) var ambient

    var body: some View {
        let still = sprite.frames.count < 2 || reduceMotion || !ambient
        TimelineView(.animation(minimumInterval: 1 / sprite.fps, paused: still)) { ctx in
            let i = still ? 0 : Int(ctx.date.timeIntervalSinceReferenceDate * sprite.fps) % sprite.frames.count
            Image(nsImage: PixelArt.templateImage(sprite, frame: i, points: size))
                .renderingMode(.template)
                .interpolation(.none)
                .foregroundStyle(color)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The one-colour mascot on an accent rounded square, like an app icon.
/// The coloured MascotView and MascotScene have taken its places; it stays
/// for anything that still wants the old badge.
struct MascotBadge: View {
    var sprite: PixelSprite
    var accent: Color
    var active: Bool
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * Metrics.tileCornerRatio, style: .continuous)
                .fill(active ? accent : Color.secondary.opacity(0.45))
            SpriteView(sprite: sprite, size: size * 0.62, color: .white)
        }
        .frame(width: size, height: size)
        .motion(Motion.calm, value: active)
    }
}

/// A small coloured dot that softly pulses while `active`.
struct StatusDot: View {
    var color: Color
    var active: Bool

    var body: some View {
        Image(systemName: "circle.fill")
            .font(.system(size: Metrics.dot))
            .foregroundStyle(active ? color : Color.secondary.opacity(0.5))
            .symbolPulse(active)
            .accessibilityHidden(true)
    }
}

/// Today's work hours: a thin rail, the start and end under it, and an
/// optional one-line caption between them. Used by the Overview banner and
/// the menu bar panel, so both read the same. Callers label it for
/// VoiceOver.
struct WorkdayBar: View {
    var progress: Double
    var start: String
    var end: String
    var accent: Color
    var caption: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.xxs) {
            ProgressRail(progress: progress, accent: accent)
            HStack(spacing: Metrics.xs) {
                Text(start)
                Spacer(minLength: 0)
                if let caption { QuipText(text: caption) }
                Spacer(minLength: 0)
                Text(end)
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(Ink.secondary)
        }
    }
}

/// A thin capsule rail filled with the accent up to `progress` (0…1).
struct ProgressRail: View {
    var progress: Double
    var accent: Color

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Surface.control)
                Capsule()
                    .fill(accent)
                    .frame(width: max(Metrics.bar, g.size.width * CGFloat(min(1, max(0, progress)))))
            }
        }
        .frame(height: Metrics.bar)
        .motion(Motion.calm, value: progress)
        .accessibilityHidden(true)
    }
}

/// A rotating aside (see Quips) in the surrounding small print. A new line
/// cross-fades in place; VoiceOver skips it, since it's only flavour.
struct QuipText: View {
    var text: String

    var body: some View {
        ZStack {
            Text(text)
                .lineLimit(1)
                .id(text)
                .transition(.opacity)
        }
        .motion(Motion.calm, value: text)
        .accessibilityHidden(true)
    }
}

/// The app icon, drawn once by the same code that makes the bundle's icon.
enum AppIconImage {
    static let small: CGImage? = AppIcon.render(pixels: 128)
}

/// The app icon at a given size. The artwork has the standard macOS margin
/// around the rounded square, so it reads a little smaller than `size`.
struct AppIconView: View {
    var size: CGFloat = 40

    var body: some View {
        if let icon = AppIconImage.small {
            Image(decorative: icon, scale: 2)
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}

/// A row at the bottom of the menu bar panel that looks and acts like a
/// menu item: full width, highlighted under the pointer, shortcut on the right.
struct MenuRow: View {
    var title: String
    var shortcut: String? = nil
    var hovered = false
    var action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.rowHighlightRadius, style: .continuous)
        Button(action: action) {
            HStack(spacing: Metrics.xs) {
                Text(title)
                Spacer(minLength: Metrics.xs)
                if let shortcut {
                    Text(shortcut)
                        .foregroundStyle(Ink.secondary)
                        .accessibilityHidden(true)
                }
            }
            .font(.body)
            .padding(.horizontal, Metrics.xs)
            .frame(height: Metrics.menuRowHeight)
            .background(shape.fill(hovered ? Surface.controlHover : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contentShape(.focusEffect, shape)
    }
}

/// Wraps an AppKit sidebar material for the settings window.
struct VisualEffect: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .sidebar

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = .behindWindow
        v.state = .followsWindowActiveState
        return v
    }

    func updateNSView(_ v: NSVisualEffectView, context: Context) { v.material = material }
}
