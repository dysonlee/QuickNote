import AppKit
import ApplicationServices
import SwitcherCore

/// Private but long-stable AX SPI that maps an AXUIElement window to its CGWindowID.
/// Used by every major window switcher; there is no public equivalent.
@_silgen_name("_AXUIElementGetWindow")
private func axUIElementGetWindow(_ element: AXUIElement, _ windowID: UnsafeMutablePointer<CGWindowID>) -> AXError

/// Brings a specific window to the front using the Accessibility API.
enum WindowFocuser {
    /// Unresponsive apps must not freeze the switcher.
    private static let messagingTimeoutSeconds: Float = 0.3
    private static let queue = DispatchQueue(label: "QuickTab.focus", qos: .userInteractive)

    /// Runs off the main thread so the panel can disappear immediately.
    static func focus(_ window: WindowInfo) {
        queue.async { focusSync(window) }
    }

    private static func focusSync(_ window: WindowInfo) {
        let app = AXUIElementCreateApplication(window.pid)
        AXUIElementSetMessagingTimeout(app, messagingTimeoutSeconds)

        // 1. Make the app frontmost (works for background agents, unlike NSRunningApplication.activate).
        let frontmostResult = AXUIElementSetAttributeValue(app, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
        if frontmostResult != .success {
            NSLog("QuickTab: AXFrontmost failed (\(frontmostResult.rawValue)) for pid \(window.pid); falling back")
            DispatchQueue.main.async {
                NSRunningApplication(processIdentifier: window.pid)?.activate(options: [])
            }
        }

        // 2. Raise the exact window.
        guard let axWindow = findWindow(in: app, id: window.id) else {
            NSLog("QuickTab: window \(window.id) of pid \(window.pid) not found via AX")
            return
        }
        AXUIElementSetAttributeValue(axWindow, kAXMainAttribute as CFString, kCFBooleanTrue)
        let raiseResult = AXUIElementPerformAction(axWindow, kAXRaiseAction as CFString)
        if raiseResult != .success {
            NSLog("QuickTab: AXRaise failed (\(raiseResult.rawValue)) for window \(window.id)")
        }
    }

    private static func findWindow(in app: AXUIElement, id: CGWindowID) -> AXUIElement? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value)
        guard result == .success, let windows = value as? [AXUIElement] else {
            NSLog("QuickTab: cannot read AX windows (\(result.rawValue))")
            return nil
        }
        return windows.first { element in
            var windowID: CGWindowID = 0
            return axUIElementGetWindow(element, &windowID) == .success && windowID == id
        }
    }
}
