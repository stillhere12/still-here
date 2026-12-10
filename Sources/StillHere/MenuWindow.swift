import AppKit
import SwiftUI

/// The chrome behind the menu bar panel, shared with the self-check's
/// snapshots: a sheet of the pink paper (carbon in the dark appearance)
/// with the rounded corners of the system's own menus and no arrow. The
/// window draws the shadow from the sheet's shape.
@MainActor
enum PanelChrome {
    /// Close to the corners of the Wi-Fi and Control Center menus.
    static let radius: CGFloat = 12

    static func background(_ content: NSView, size: NSSize) -> NSView {
        let frame = NSRect(origin: .zero, size: size)
        content.frame = frame
        content.autoresizingMask = [.width, .height]
        let sheet = PaperSheetView(frame: frame)
        sheet.autoresizingMask = [.width, .height]
        sheet.addSubview(content)
        return sheet
    }

    static func roundedMask(_ radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let mask = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        mask.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        mask.resizingMode = .stretch
        return mask
    }
}

/// The panel's sheet of paper: the pink ply, carbon in the dark appearance,
/// rounded like a system menu. The colour is resolved for the view's own
/// appearance whenever it changes.
final class PaperSheetView: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = PanelChrome.radius
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = Paper.panelNS.cgColor
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

/// A borderless panel that opens under the status item like a system menu:
/// no popover arrow, closes on a click elsewhere, on Esc, or when another
/// app comes forward. It can take key, so the switch and the rows work with
/// the keyboard, without making Still Here the active app's window.
final class MenuPanelWindow: NSPanel {
    var onCancel: (() -> Void)?

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: Metrics.panelWidth, height: 200),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        animationBehavior = .none
        collectionBehavior = [.transient, .ignoresCycle, .moveToActiveSpace, .fullScreenAuxiliary]
        isMovable = false
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { onCancel?() }
}

/// Hosts the panel's SwiftUI content and tells the window when the content
/// wants another height (a timer row appearing, the access row going, a
/// two-line aside). SwiftUI lays the new content out a moment after a
/// change, so every layout pass asks for a fresh measure, not only an
/// invalidated intrinsic size.
final class PanelHostingView: NSHostingView<PanelRoot> {
    var onResize: (() -> Void)?

    override func invalidateIntrinsicContentSize() {
        super.invalidateIntrinsicContentSize()
        let resize = onResize
        DispatchQueue.main.async { resize?() }
    }

    override func layout() {
        super.layout()
        let resize = onResize
        DispatchQueue.main.async { resize?() }
    }
}

/// Opens, places, sizes and closes the panel window.
@MainActor
final class MenuPanelPresenter: NSObject, NSWindowDelegate {
    private let window = MenuPanelWindow()
    private let host: PanelHostingView
    private var monitors: [Any] = []
    private weak var button: NSStatusBarButton?
    private var onShow: () -> Void
    private var onClose: () -> Void

    var isShown: Bool { window.isVisible }

    init(root: PanelRoot, onShow: @escaping () -> Void, onClose: @escaping () -> Void) {
        host = PanelHostingView(rootView: root)
        self.onShow = onShow
        self.onClose = onClose
        super.init()
        let size = fittingSize()
        window.contentView = PanelChrome.background(host, size: size)
        window.setContentSize(size)
        window.delegate = self
        window.onCancel = { [weak self] in self?.close() }
        host.onResize = { [weak self] in self?.resize() }
    }

    func show(under button: NSStatusBarButton) {
        self.button = button
        onShow()
        let size = fittingSize()
        window.setContentSize(size)
        window.setFrameOrigin(origin(for: size, under: button))
        button.highlight(true)
        NSApp.activate(ignoringOtherApps: true)
        window.alphaValue = 0
        window.makeKeyAndOrderFront(nil)
        window.invalidateShadow()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            window.animator().alphaValue = 1
        }
        watchClicks()
        // The content was last laid out when the panel closed, in that
        // moment's state (off, say, with no Stop after or Coffee break rows).
        // It catches up once the window is on screen: measure again then,
        // while the panel is still fading in, keeping its top edge in place.
        DispatchQueue.main.async { [weak self] in self?.resize() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in self?.resize() }
    }

    func close() {
        guard window.isVisible else { return }
        stopWatching()
        button?.highlight(false)
        window.orderOut(nil)
        window.alphaValue = 1
        onClose()
    }

    func windowDidResignKey(_ notification: Notification) { close() }

    // MARK: layout

    private func fittingSize() -> NSSize {
        host.layoutSubtreeIfNeeded()
        let h = host.fittingSize.height
        return NSSize(width: Metrics.panelWidth, height: h > 40 && h < 1200 ? ceil(h) : 320)
    }

    /// Keeps the top edge where it is, as a menu grows downwards.
    private func resize() {
        guard window.isVisible else { return }
        let size = fittingSize()
        var frame = window.frame
        guard abs(frame.height - size.height) > 0.5 else { return }
        frame.origin.y += frame.height - size.height
        frame.size = size
        window.setFrame(frame, display: true, animate: false)
        window.invalidateShadow()
    }

    /// Just under the menu bar, its left edge lined up with the item, kept
    /// on the item's screen.
    private func origin(for size: NSSize, under button: NSStatusBarButton) -> NSPoint {
        guard let bw = button.window else { return .zero }
        let item = bw.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = bw.screen ?? NSScreen.main
        let visible = screen?.visibleFrame ?? item
        let gap: CGFloat = 4
        var x = item.minX
        x = min(x, visible.maxX - size.width - gap)
        x = max(x, visible.minX + gap)
        let y = min(item.minY, visible.maxY) - gap - size.height
        return NSPoint(x: round(x), y: round(y))
    }

    // MARK: clicks elsewhere

    private func watchClicks() {
        stopWatching()
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            Task { @MainActor in self?.close() }
        }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            guard let self else { return event }
            // The status item's own click toggles the panel; let it through.
            if event.window !== self.window, event.window !== self.button?.window {
                self.close()
            }
            return event
        }) { monitors.append(local) }
    }

    private func stopWatching() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
    }
}
