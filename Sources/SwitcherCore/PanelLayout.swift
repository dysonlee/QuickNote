import CoreGraphics

/// Sizes (in points) that drive the switcher layout.
public struct LayoutMetrics: Equatable, Sendable {
    public let thumbnailHeight: CGFloat
    public let minThumbnailWidth: CGFloat
    public let maxThumbnailWidth: CGFloat
    public let headerHeight: CGFloat
    public let itemPadding: CGFloat
    public let itemSpacing: CGFloat
    public let panelPadding: CGFloat

    public init(
        thumbnailHeight: CGFloat,
        minThumbnailWidth: CGFloat,
        maxThumbnailWidth: CGFloat,
        headerHeight: CGFloat,
        itemPadding: CGFloat,
        itemSpacing: CGFloat,
        panelPadding: CGFloat
    ) {
        self.thumbnailHeight = thumbnailHeight
        self.minThumbnailWidth = minThumbnailWidth
        self.maxThumbnailWidth = maxThumbnailWidth
        self.headerHeight = headerHeight
        self.itemPadding = itemPadding
        self.itemSpacing = itemSpacing
        self.panelPadding = panelPadding
    }

    var itemHeight: CGFloat { itemPadding + headerHeight + thumbnailHeight + itemPadding }

    func itemWidth(aspectRatio: CGFloat) -> CGFloat {
        let thumbnailWidth = min(max(thumbnailHeight * aspectRatio, minThumbnailWidth), maxThumbnailWidth)
        return thumbnailWidth + 2 * itemPadding
    }
}

/// Item frames in a top-left-origin (flipped) coordinate space, plus the panel size.
public struct PanelLayout: Equatable, Sendable {
    public let panelSize: CGSize
    public let itemFrames: [CGRect]
    public let metrics: LayoutMetrics

    /// Lays items out left-to-right, wrapping into rows that fit `maxPanelWidth`; each row is centered.
    public static func compute(aspectRatios: [CGFloat], maxPanelWidth: CGFloat, metrics: LayoutMetrics) -> PanelLayout {
        guard !aspectRatios.isEmpty else {
            return PanelLayout(panelSize: .zero, itemFrames: [], metrics: metrics)
        }
        let widths = aspectRatios.map(metrics.itemWidth(aspectRatio:))
        let rows = wrap(widths: widths, maxRowWidth: maxPanelWidth - 2 * metrics.panelPadding, spacing: metrics.itemSpacing)
        let rowWidths = rows.map { rowWidth($0.map { widths[$0] }, spacing: metrics.itemSpacing) }
        let panelWidth = (rowWidths.max() ?? 0) + 2 * metrics.panelPadding
        let panelHeight = CGFloat(rows.count) * metrics.itemHeight
            + CGFloat(rows.count - 1) * metrics.itemSpacing
            + 2 * metrics.panelPadding

        var frames = [CGRect](repeating: .zero, count: widths.count)
        for (rowIndex, row) in rows.enumerated() {
            var x = (panelWidth - rowWidths[rowIndex]) / 2
            let y = metrics.panelPadding + CGFloat(rowIndex) * (metrics.itemHeight + metrics.itemSpacing)
            for itemIndex in row {
                frames[itemIndex] = CGRect(x: x, y: y, width: widths[itemIndex], height: metrics.itemHeight)
                x += widths[itemIndex] + metrics.itemSpacing
            }
        }
        return PanelLayout(panelSize: CGSize(width: panelWidth, height: panelHeight), itemFrames: frames, metrics: metrics)
    }

    /// Icon + title strip at the top of an item, in the item's own flipped coordinates.
    public func headerFrame(inItemOfWidth width: CGFloat) -> CGRect {
        CGRect(x: metrics.itemPadding, y: metrics.itemPadding, width: width - 2 * metrics.itemPadding, height: metrics.headerHeight)
    }

    /// Thumbnail area below the header, in the item's own flipped coordinates.
    public func thumbnailFrame(inItemOfWidth width: CGFloat) -> CGRect {
        CGRect(
            x: metrics.itemPadding,
            y: metrics.itemPadding + metrics.headerHeight,
            width: width - 2 * metrics.itemPadding,
            height: metrics.thumbnailHeight
        )
    }

    /// Greedy row wrapping; every row holds at least one item.
    private static func wrap(widths: [CGFloat], maxRowWidth: CGFloat, spacing: CGFloat) -> [[Int]] {
        var rows: [[Int]] = [[]]
        var currentWidth: CGFloat = 0
        for (index, width) in widths.enumerated() {
            let needed = rows[rows.count - 1].isEmpty ? width : currentWidth + spacing + width
            if needed > maxRowWidth, !rows[rows.count - 1].isEmpty {
                rows.append([index])
                currentWidth = width
            } else {
                rows[rows.count - 1].append(index)
                currentWidth = needed
            }
        }
        return rows
    }

    private static func rowWidth(_ widths: [CGFloat], spacing: CGFloat) -> CGFloat {
        widths.reduce(0, +) + CGFloat(max(widths.count - 1, 0)) * spacing
    }
}
