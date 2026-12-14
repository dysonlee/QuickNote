import CoreGraphics

/// Decides which windows appear in the switcher.
public enum WindowFilter {
    /// Layer 0 holds normal app windows; menus, the Dock, status items etc. live on other layers.
    static let normalWindowLayer = 0
    /// Windows smaller than this (in points, either side) are helper/utility windows.
    public static let defaultMinimumSide: CGFloat = 50

    /// Keeps normal, visible, reasonably sized windows that do not belong to `ownPID`.
    /// Input order (front-to-back z-order from CoreGraphics) is preserved, which
    /// makes the result "most recently used first" for free.
    public static func switchable(
        _ windows: [WindowInfo],
        ownPID: pid_t,
        minimumSide: CGFloat = defaultMinimumSide
    ) -> [WindowInfo] {
        windows.filter { window in
            window.layer == normalWindowLayer
                && window.alpha > 0
                && window.pid != ownPID
                && window.bounds.width >= minimumSide
                && window.bounds.height >= minimumSide
        }
    }
}
