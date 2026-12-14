import CoreGraphics

/// An immutable snapshot of one on-screen window, as reported by `CGWindowListCopyWindowInfo`.
public struct WindowInfo: Equatable, Sendable {
    public let id: CGWindowID
    public let pid: pid_t
    public let appName: String
    public let title: String
    public let layer: Int
    public let alpha: Double
    public let bounds: CGRect

    public init(id: CGWindowID, pid: pid_t, appName: String, title: String, layer: Int, alpha: Double, bounds: CGRect) {
        self.id = id
        self.pid = pid
        self.appName = appName
        self.title = title
        self.layer = layer
        self.alpha = alpha
        self.bounds = bounds
    }

    /// Parses one entry of `CGWindowListCopyWindowInfo`. Returns nil when a required key is missing.
    public init?(cgDictionary dict: [String: Any]) {
        guard
            let id = dict[kCGWindowNumber as String] as? Int,
            let pid = dict[kCGWindowOwnerPID as String] as? Int,
            let layer = dict[kCGWindowLayer as String] as? Int,
            let boundsDict = dict[kCGWindowBounds as String] as? [String: Any],
            let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary)
        else {
            return nil
        }
        self.init(
            id: CGWindowID(id),
            pid: pid_t(pid),
            appName: dict[kCGWindowOwnerName as String] as? String ?? "",
            title: dict[kCGWindowName as String] as? String ?? "",
            layer: layer,
            alpha: dict[kCGWindowAlpha as String] as? Double ?? 1,
            bounds: bounds
        )
    }

    /// The window title, or the app name when the window has no title
    /// (or when Screen Recording permission is missing, which hides titles).
    public var displayTitle: String {
        title.isEmpty ? appName : title
    }

    /// Width / height of the window, never zero.
    public var aspectRatio: CGFloat {
        guard bounds.height > 0 else { return 1 }
        return bounds.width / bounds.height
    }
}
