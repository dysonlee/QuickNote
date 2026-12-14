import CoreGraphics
import Testing
@testable import SwitcherCore

private func rawWindow(
    id: Int = 1,
    pid: Int = 100,
    owner: String = "App",
    title: String? = "Doc",
    layer: Int = 0,
    alpha: Double = 1,
    width: Double = 800,
    height: Double = 600
) -> [String: Any] {
    var dict: [String: Any] = [
        kCGWindowNumber as String: id,
        kCGWindowOwnerPID as String: pid,
        kCGWindowOwnerName as String: owner,
        kCGWindowLayer as String: layer,
        kCGWindowAlpha as String: alpha,
        kCGWindowBounds as String: ["X": 0.0, "Y": 0.0, "Width": width, "Height": height],
    ]
    if let title { dict[kCGWindowName as String] = title }
    return dict
}

@Test func parsesWindowInfoFromCoreGraphicsDictionary() throws {
    let info = try #require(WindowInfo(cgDictionary: rawWindow(id: 42, pid: 7, owner: "Safari", title: "Apple")))
    #expect(info.id == 42)
    #expect(info.pid == 7)
    #expect(info.appName == "Safari")
    #expect(info.title == "Apple")
    #expect(info.bounds.size == CGSize(width: 800, height: 600))
}

@Test func rejectsDictionaryMissingRequiredKeys() {
    #expect(WindowInfo(cgDictionary: [kCGWindowNumber as String: 1]) == nil)
}

@Test func keepsOnlyNormalVisibleWindowsOfOtherApps() {
    let raw = [
        rawWindow(id: 1, pid: 10),                         // normal window: kept
        rawWindow(id: 2, pid: 10, layer: 25),              // menu bar / status layer: dropped
        rawWindow(id: 3, pid: 11, alpha: 0),               // invisible: dropped
        rawWindow(id: 4, pid: 12, width: 20, height: 20),  // tiny helper window: dropped
        rawWindow(id: 5, pid: 99),                         // our own window: dropped
        rawWindow(id: 6, pid: 13, title: nil),             // untitled but normal: kept
    ]
    let result = WindowFilter.switchable(raw.compactMap(WindowInfo.init(cgDictionary:)), ownPID: 99)
    #expect(result.map(\.id) == [1, 6])
}

@Test func displayTitleFallsBackToAppName() throws {
    let untitled = try #require(WindowInfo(cgDictionary: rawWindow(owner: "Finder", title: "")))
    #expect(untitled.displayTitle == "Finder")
}
