import AppKit
import SwitcherCore

/// All visual constants in one place.
enum Theme {
    static let metrics = LayoutMetrics(
        thumbnailHeight: 150,
        minThumbnailWidth: 100,
        maxThumbnailWidth: 280,
        headerHeight: 26,
        itemPadding: 8,
        itemSpacing: 6,
        panelPadding: 14
    )

    /// Corner radius of the blurred background panel (kept small on purpose).
    static let panelCornerRadius: CGFloat = 10
    static let itemCornerRadius: CGFloat = 8
    static let thumbnailCornerRadius: CGFloat = 3

    /// The panel never grows wider than this fraction of the screen.
    static let maxPanelWidthRatio: CGFloat = 0.92

    static let iconSize: CGFloat = 18
    static let iconTitleGap: CGFloat = 6
    static let placeholderIconSize: CGFloat = 48
    static let titleFont = NSFont.systemFont(ofSize: 13, weight: .medium)
    static let titleColor = NSColor.white
    /// Black layered over the blur: keeps the desktop's colours showing through, but dark ("frosted black glass").
    static let panelTintColor = NSColor.black.withAlphaComponent(0.5)
    /// Hairline edge so the dark panel still reads against dark wallpapers.
    static let panelBorderColor = NSColor.white.withAlphaComponent(0.12)
    static let panelBorderWidth: CGFloat = 1
    /// Light translucent highlight, readable on the dark glass.
    static let selectionColor = NSColor.white.withAlphaComponent(0.16)

    /// Thumbnails are captured at this multiple of their on-screen point size (Retina).
    static let thumbnailCaptureScale: CGFloat = 2
}
