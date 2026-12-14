/// Virtual key codes (kVK_*) the switcher reacts to.
public enum KeyCode: Int, Sendable {
    case tab = 48
    case returnKey = 36
    case escape = 53
    case leftArrow = 123
    case rightArrow = 124
}

public enum KeyEventKind: Sendable {
    case keyDown
    case keyUp
    case flagsChanged
}

public struct KeyModifiers: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let option = KeyModifiers(rawValue: 1 << 0)
    public static let shift = KeyModifiers(rawValue: 1 << 1)
    public static let command = KeyModifiers(rawValue: 1 << 2)
    public static let control = KeyModifiers(rawValue: 1 << 3)
}

public enum SwitcherCommand: Equatable, Sendable {
    case open(reverse: Bool)
    case next
    case previous
    case commit
    case cancel
}

/// What to do with one keyboard event: an optional command, and whether to hide the event from other apps.
public struct KeyDecision: Equatable, Sendable {
    public let command: SwitcherCommand?
    public let swallow: Bool

    public init(command: SwitcherCommand?, swallow: Bool) {
        self.command = command
        self.swallow = swallow
    }

    public static let passThrough = KeyDecision(command: nil, swallow: false)
}

/// Maps raw keyboard events to switcher commands. Pure, so the event tap stays trivial.
public enum KeyRouter {
    public static func route(kind: KeyEventKind, keyCode: Int, modifiers: KeyModifiers, isVisible: Bool) -> KeyDecision {
        let key = KeyCode(rawValue: keyCode)
        let isOptionTab = key == .tab
            && modifiers.contains(.option)
            && modifiers.isDisjoint(with: [.command, .control])

        switch kind {
        case .flagsChanged:
            // Releasing Option confirms the choice; the event itself must still reach other apps.
            return isVisible && !modifiers.contains(.option) ? KeyDecision(command: .commit, swallow: false) : .passThrough
        case .keyUp:
            return isOptionTab ? KeyDecision(command: nil, swallow: true) : .passThrough
        case .keyDown:
            if isVisible {
                return KeyDecision(command: visibleCommand(for: key, modifiers: modifiers), swallow: true)
            }
            return isOptionTab ? KeyDecision(command: .open(reverse: modifiers.contains(.shift)), swallow: true) : .passThrough
        }
    }

    private static func visibleCommand(for key: KeyCode?, modifiers: KeyModifiers) -> SwitcherCommand? {
        switch key {
        case .tab: return modifiers.contains(.shift) ? .previous : .next
        case .rightArrow: return .next
        case .leftArrow: return .previous
        case .escape: return .cancel
        case .returnKey: return .commit
        case nil: return nil
        }
    }
}
