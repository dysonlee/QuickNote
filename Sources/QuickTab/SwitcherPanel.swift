import AppKit
import SwitcherCore

/// Borderless, non-activating floating panel with a blurred dark background and small rounded corners.
/// Created once and reused; it never steals focus from the app you are switching away from.
@MainActor
final class SwitcherPanel {
    var onItemClicked: ((Int) -> Void)?

    private let panel: NSPanel
    private let backgroundView = NSVisualEffectView()
    private let tintView = NSView()
    private let contentView = FlippedView()
    private var itemViews: [SwitcherItemView] = []
    private var selectedIndex: Int?

    var isVisible: Bool { panel.isVisible }

    init() {
        panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.appearance = NSAppearance(named: .darkAqua)

        backgroundView.material = .hudWindow
        backgroundView.blendingMode = .behindWindow
        backgroundView.state = .active
        backgroundView.maskImage = Self.roundedMask(radius: Theme.panelCornerRadius)
        backgroundView.autoresizingMask = [.width, .height]

        // The effect view's mask does not clip subviews, so the tint carries its own matching corners.
        tintView.wantsLayer = true
        tintView.layer?.backgroundColor = Theme.panelTintColor.cgColor
        tintView.layer?.cornerRadius = Theme.panelCornerRadius
        tintView.layer?.borderColor = Theme.panelBorderColor.cgColor
        tintView.layer?.borderWidth = Theme.panelBorderWidth
        tintView.autoresizingMask = [.width, .height]
        backgroundView.addSubview(tintView)

        contentView.autoresizingMask = [.width, .height]
        backgroundView.addSubview(contentView)
        panel.contentView = backgroundView
    }

    /// Lays out and shows one tile per window, centered on the screen under the mouse.
    func show(windows: [WindowInfo], icons: [NSImage?], thumbnails: [CGImage?], selection: Int) {
        let screen = Self.screenUnderMouse()
        let visible = screen.visibleFrame
        let layout = PanelLayout.compute(
            aspectRatios: windows.map(\.aspectRatio),
            maxPanelWidth: visible.width * Theme.maxPanelWidthRatio,
            metrics: Theme.metrics
        )

        itemViews.forEach { $0.removeFromSuperview() }
        itemViews = windows.indices.map { index in
            let view = SwitcherItemView(
                window: windows[index],
                icon: icons[index],
                thumbnail: thumbnails[index],
                frame: layout.itemFrames[index],
                layout: layout
            )
            view.onClick = { [weak self] in self?.onItemClicked?(index) }
            contentView.addSubview(view)
            return view
        }
        selectedIndex = nil
        select(selection)

        let size = layout.panelSize
        let origin = CGPoint(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2)
        panel.setFrame(CGRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
        panel.invalidateShadow()
    }

    func select(_ index: Int) {
        if let selectedIndex, itemViews.indices.contains(selectedIndex) {
            itemViews[selectedIndex].isSelected = false
        }
        guard itemViews.indices.contains(index) else { return }
        itemViews[index].isSelected = true
        selectedIndex = index
    }

    func updateThumbnail(_ image: CGImage, for windowID: CGWindowID) {
        itemViews.first { $0.windowID == windowID }?.setThumbnail(image)
    }

    func hide() {
        panel.orderOut(nil)
        itemViews.forEach { $0.removeFromSuperview() }
        itemViews = []
        selectedIndex = nil
    }

    private static func screenUnderMouse() -> NSScreen {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]
    }

    /// Stretchable rounded-rect mask; this is how NSVisualEffectView gets real rounded corners.
    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}

/// Top-left-origin container so `PanelLayout` frames can be used as-is.
private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
