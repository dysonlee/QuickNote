import AppKit
import SwitcherCore

/// One window tile: icon + title on top, thumbnail below. Drawn with plain CALayers for speed.
final class SwitcherItemView: NSView {
    let windowID: CGWindowID
    var onClick: (() -> Void)?

    private let selectionLayer = CALayer()
    private let iconLayer = CALayer()
    private let thumbnailLayer = CALayer()
    private let placeholderLayer = CALayer()
    private let titleField = NSTextField(labelWithString: "")
    private let appIcon: NSImage?

    override var isFlipped: Bool { true }

    init(window: WindowInfo, icon: NSImage?, thumbnail: CGImage?, frame: CGRect, layout: PanelLayout) {
        windowID = window.id
        appIcon = icon
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        buildLayers(layout: layout, title: window.displayTitle)
        setThumbnail(thumbnail)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var isSelected = false {
        didSet {
            guard isSelected != oldValue else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            selectionLayer.isHidden = !isSelected
            CATransaction.commit()
        }
    }

    /// Shows the captured image, or a large app icon as a placeholder until the capture arrives.
    func setThumbnail(_ image: CGImage?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        thumbnailLayer.contents = image
        placeholderLayer.isHidden = image != nil
        CATransaction.commit()
    }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func buildLayers(layout: PanelLayout, title: String) {
        guard let root = layer else { return }
        let scale = NSScreen.main?.backingScaleFactor ?? 2

        selectionLayer.frame = bounds
        selectionLayer.backgroundColor = Theme.selectionColor.cgColor
        selectionLayer.cornerRadius = Theme.itemCornerRadius
        selectionLayer.cornerCurve = .continuous
        selectionLayer.isHidden = true
        root.addSublayer(selectionLayer)

        let header = layout.headerFrame(inItemOfWidth: bounds.width)
        iconLayer.frame = CGRect(
            x: header.minX,
            y: header.midY - Theme.iconSize / 2,
            width: Theme.iconSize,
            height: Theme.iconSize
        )
        iconLayer.contents = appIcon
        iconLayer.contentsGravity = .resizeAspect
        iconLayer.contentsScale = scale
        root.addSublayer(iconLayer)

        thumbnailLayer.frame = layout.thumbnailFrame(inItemOfWidth: bounds.width)
        thumbnailLayer.cornerRadius = Theme.thumbnailCornerRadius
        thumbnailLayer.masksToBounds = true
        thumbnailLayer.contentsGravity = .resizeAspect
        root.addSublayer(thumbnailLayer)

        let thumbnail = thumbnailLayer.frame
        placeholderLayer.frame = CGRect(
            x: thumbnail.midX - Theme.placeholderIconSize / 2,
            y: thumbnail.midY - Theme.placeholderIconSize / 2,
            width: Theme.placeholderIconSize,
            height: Theme.placeholderIconSize
        )
        placeholderLayer.contents = appIcon
        placeholderLayer.contentsGravity = .resizeAspect
        placeholderLayer.contentsScale = scale
        root.addSublayer(placeholderLayer)

        titleField.stringValue = title
        titleField.font = Theme.titleFont
        titleField.textColor = Theme.titleColor
        titleField.lineBreakMode = .byTruncatingTail
        titleField.maximumNumberOfLines = 1
        titleField.sizeToFit()
        let titleX = header.minX + Theme.iconSize + Theme.iconTitleGap
        let titleHeight = titleField.frame.height
        titleField.frame = CGRect(
            x: titleX,
            y: header.midY - titleHeight / 2,
            width: header.maxX - titleX,
            height: titleHeight
        )
        addSubview(titleField)
    }
}
