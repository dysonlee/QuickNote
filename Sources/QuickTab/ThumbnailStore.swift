import AppKit
import ScreenCaptureKit
import SwitcherCore

/// Captures window thumbnails with ScreenCaptureKit and keeps the latest one per window,
/// so the switcher can show something instantly and refresh it in the background.
@MainActor
final class ThumbnailStore {
    private var images: [CGWindowID: CGImage] = [:]
    private var refreshTask: Task<Void, Never>?

    func image(for windowID: CGWindowID) -> CGImage? {
        images[windowID]
    }

    /// Re-captures every given window concurrently. `onImage` fires on the main actor per finished capture.
    func refresh(_ windows: [WindowInfo], onImage: @escaping @MainActor (CGWindowID, CGImage) -> Void) {
        refreshTask?.cancel()
        let liveIDs = Set(windows.map(\.id))
        images = images.filter { liveIDs.contains($0.key) }

        // Without Screen Recording, ScreenCaptureKit raises a system prompt on every call:
        // show app icons instead and ask only once, at launch.
        guard CGPreflightScreenCaptureAccess() else { return }

        refreshTask = Task { [weak self] in
            let shareable: SCShareableContent
            do {
                shareable = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
            } catch {
                NSLog("QuickTab: cannot list shareable windows (Screen Recording permission?): \(error)")
                return
            }
            let scWindows = Dictionary(shareable.windows.map { ($0.windowID, $0) }, uniquingKeysWith: { first, _ in first })

            await withTaskGroup(of: (CGWindowID, CGImage?).self) { group in
                for window in windows {
                    guard let scWindow = scWindows[window.id] else { continue }
                    group.addTask { (window.id, await Self.capture(scWindow, aspectRatio: window.aspectRatio)) }
                }
                for await (id, image) in group {
                    guard let image, !Task.isCancelled, let self else { continue }
                    self.images[id] = image
                    onImage(id, image)
                }
            }
        }
    }

    private nonisolated static func capture(_ window: SCWindow, aspectRatio: CGFloat) async -> CGImage? {
        let metrics = Theme.metrics
        let pointWidth = min(max(metrics.thumbnailHeight * aspectRatio, metrics.minThumbnailWidth), metrics.maxThumbnailWidth)
        let configuration = SCStreamConfiguration()
        configuration.width = Int(pointWidth * Theme.thumbnailCaptureScale)
        configuration.height = Int(pointWidth / max(aspectRatio, 0.01) * Theme.thumbnailCaptureScale)
        configuration.showsCursor = false
        configuration.ignoreShadowsSingleWindow = true
        configuration.scalesToFit = true

        do {
            let filter = SCContentFilter(desktopIndependentWindow: window)
            return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
        } catch {
            NSLog("QuickTab: capture failed for window \(window.windowID): \(error)")
            return nil
        }
    }
}
