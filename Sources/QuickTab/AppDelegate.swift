import AppKit
import ApplicationServices

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let tapRetryInterval: TimeInterval = 2
    private static let statusTitle = "⌥⇥"
    private static let quitTitle = "Quit QuickTab"
    private static let accessibilityMissing = "QuickTab: waiting for Accessibility permission"

    private let controller = SwitcherController()
    private let hotkeyTap = HotkeyTap()
    private var statusItem: NSStatusItem?
    private var retryTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        installStatusItem()
        requestPermissions()
        hotkeyTap.delegate = controller
        startTapOrRetry()
        controller.prewarm()
    }

    private func requestPermissions() {
        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([promptKey: true] as CFDictionary)
        if !CGPreflightScreenCaptureAccess() {
            _ = CGRequestScreenCaptureAccess()
        }
    }

    /// The event tap only works once Accessibility is granted, so keep checking quietly until it is.
    /// `AXIsProcessTrusted()` never prompts; creating the tap without trust would raise a new system prompt each time.
    private func startTapOrRetry() {
        if AXIsProcessTrusted(), hotkeyTap.start() {
            retryTimer?.invalidate()
            retryTimer = nil
            return
        }
        NSLog(Self.accessibilityMissing)
        guard retryTimer == nil else { return }
        retryTimer = Timer.scheduledTimer(withTimeInterval: Self.tapRetryInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.startTapOrRetry() }
        }
    }

    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = Self.statusTitle
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: Self.quitTitle, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }
}
