import AppKit
import SwitcherCore

/// Reads the current list of switchable windows. One CoreGraphics call, a few milliseconds.
enum WindowSource {
    static func switchableWindows() -> [WindowInfo] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let raw = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            NSLog("QuickTab: CGWindowListCopyWindowInfo returned nil")
            return []
        }
        let windows = raw.compactMap(WindowInfo.init(cgDictionary:))
        return WindowFilter.switchable(windows, ownPID: ProcessInfo.processInfo.processIdentifier)
    }
}

/// App icons are expensive to fetch and never change while an app runs, so cache them per process.
@MainActor
final class AppIconCache {
    private var icons: [pid_t: NSImage] = [:]

    func icon(for pid: pid_t) -> NSImage? {
        if let cached = icons[pid] {
            return cached
        }
        let icon = NSRunningApplication(processIdentifier: pid)?.icon
        icons[pid] = icon
        return icon
    }

    /// Drops icons of processes that no longer own windows.
    func retainOnly(pids: Set<pid_t>) {
        icons = icons.filter { pids.contains($0.key) }
    }
}
