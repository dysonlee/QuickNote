import CoreGraphics
import Foundation
import SwitcherCore

@MainActor
protocol HotkeyTapDelegate: AnyObject {
    var isSwitcherVisible: Bool { get }
    func handle(_ command: SwitcherCommand)
}

/// A CGEventTap that turns Option+Tab (and friends) into switcher commands and hides those keys from other apps.
/// Requires Accessibility permission.
@MainActor
final class HotkeyTap {
    weak var delegate: HotkeyTapDelegate?
    private var machPort: CFMachPort?

    /// Returns false when the tap cannot be created (usually: Accessibility not granted yet).
    func start() -> Bool {
        guard machPort == nil else { return true }
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: hotkeyTapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        machPort = port
        return true
    }

    fileprivate func process(type: CGEventType, event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            NSLog("QuickTab: event tap disabled (type \(type.rawValue)); re-enabling")
            if let machPort { CGEvent.tapEnable(tap: machPort, enable: true) }
            return false
        }
        guard let kind = Self.kind(of: type) else { return false }

        let decision = KeyRouter.route(
            kind: kind,
            keyCode: Int(event.getIntegerValueField(.keyboardEventKeycode)),
            modifiers: Self.modifiers(of: event.flags),
            isVisible: delegate?.isSwitcherVisible ?? false
        )
        if let command = decision.command {
            delegate?.handle(command)
        }
        return decision.swallow
    }

    private static func kind(of type: CGEventType) -> KeyEventKind? {
        switch type {
        case .keyDown: return .keyDown
        case .keyUp: return .keyUp
        case .flagsChanged: return .flagsChanged
        default: return nil
        }
    }

    private static func modifiers(of flags: CGEventFlags) -> KeyModifiers {
        var modifiers: KeyModifiers = []
        if flags.contains(.maskAlternate) { modifiers.insert(.option) }
        if flags.contains(.maskShift) { modifiers.insert(.shift) }
        if flags.contains(.maskCommand) { modifiers.insert(.command) }
        if flags.contains(.maskControl) { modifiers.insert(.control) }
        return modifiers
    }
}

/// C callback. The tap's run-loop source lives on the main run loop, so this always runs on the main thread.
private func hotkeyTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let tap = Unmanaged<HotkeyTap>.fromOpaque(userInfo).takeUnretainedValue()
    let swallow = MainActor.assumeIsolated { tap.process(type: type, event: event) }
    return swallow ? nil : Unmanaged.passUnretained(event)
}
