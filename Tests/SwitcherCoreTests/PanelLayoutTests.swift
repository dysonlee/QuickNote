import CoreGraphics
import Testing
@testable import SwitcherCore

private let metrics = LayoutMetrics(
    thumbnailHeight: 100,
    minThumbnailWidth: 60,
    maxThumbnailWidth: 200,
    headerHeight: 20,
    itemPadding: 10,
    itemSpacing: 5,
    panelPadding: 15
)

// One item is 10 + 20 + 100 + 10 = 140 tall; width = thumbnail width + 20.

@Test func singleItemIsPaddedInsidePanel() {
    let layout = PanelLayout.compute(aspectRatios: [1.5], maxPanelWidth: 1000, metrics: metrics)
    #expect(layout.itemFrames == [CGRect(x: 15, y: 15, width: 170, height: 140)])
    #expect(layout.panelSize == CGSize(width: 200, height: 170))
}

@Test func thumbnailWidthIsClampedToMinAndMax() {
    let layout = PanelLayout.compute(aspectRatios: [0.1, 10], maxPanelWidth: 1000, metrics: metrics)
    #expect(layout.itemFrames.map(\.width) == [80, 220])
}

@Test func itemsWrapIntoCenteredRows() {
    // Each item is 120 wide. Max content width = 300 - 2*15 = 270 → two per row (120+5+120 = 245).
    let layout = PanelLayout.compute(aspectRatios: [1, 1, 1], maxPanelWidth: 300, metrics: metrics)
    #expect(layout.panelSize == CGSize(width: 275, height: 15 + 140 + 5 + 140 + 15))
    #expect(layout.itemFrames[0].origin == CGPoint(x: 15, y: 15))
    #expect(layout.itemFrames[1].origin == CGPoint(x: 140, y: 15))
    // Second row has one item, centered: (275 - 120) / 2 = 77.5
    #expect(layout.itemFrames[2].origin == CGPoint(x: 77.5, y: 160))
}

@Test func thumbnailFrameSitsBelowHeaderInsideItem() {
    let layout = PanelLayout.compute(aspectRatios: [1.5], maxPanelWidth: 1000, metrics: metrics)
    #expect(layout.thumbnailFrame(inItemOfWidth: 170) == CGRect(x: 10, y: 30, width: 150, height: 100))
    #expect(layout.headerFrame(inItemOfWidth: 170) == CGRect(x: 10, y: 10, width: 150, height: 20))
}

@Test func emptyInputGivesEmptyLayout() {
    let layout = PanelLayout.compute(aspectRatios: [], maxPanelWidth: 1000, metrics: metrics)
    #expect(layout.itemFrames.isEmpty)
    #expect(layout.panelSize == .zero)
}
