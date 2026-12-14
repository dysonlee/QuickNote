import Testing
@testable import SwitcherCore

private func route(
    _ kind: KeyEventKind,
    _ key: KeyCode? = nil,
    _ modifiers: KeyModifiers = [],
    visible: Bool = false
) -> KeyDecision {
    KeyRouter.route(kind: kind, keyCode: key?.rawValue ?? -1, modifiers: modifiers, isVisible: visible)
}

@Test func optionTabOpensSwitcher() {
    #expect(route(.keyDown, .tab, [.option]) == KeyDecision(command: .open(reverse: false), swallow: true))
}

@Test func optionShiftTabOpensInReverse() {
    #expect(route(.keyDown, .tab, [.option, .shift]) == KeyDecision(command: .open(reverse: true), swallow: true))
}

@Test func plainTabAndCommandOptionTabPassThrough() {
    #expect(route(.keyDown, .tab) == .passThrough)
    #expect(route(.keyDown, .tab, [.option, .command]) == .passThrough)
    #expect(route(.keyDown, .tab, [.option, .control]) == .passThrough)
}

@Test func tabWhileVisibleCyclesBothWays() {
    #expect(route(.keyDown, .tab, [.option], visible: true) == KeyDecision(command: .next, swallow: true))
    #expect(route(.keyDown, .tab, [.option, .shift], visible: true) == KeyDecision(command: .previous, swallow: true))
}

@Test func arrowsEscapeAndReturnWhileVisible() {
    #expect(route(.keyDown, .rightArrow, [.option], visible: true).command == .next)
    #expect(route(.keyDown, .leftArrow, [.option], visible: true).command == .previous)
    #expect(route(.keyDown, .escape, [.option], visible: true).command == .cancel)
    #expect(route(.keyDown, .returnKey, [.option], visible: true).command == .commit)
}

@Test func otherKeysAreSwallowedWhileVisible() {
    #expect(route(.keyDown, nil, [.option], visible: true) == KeyDecision(command: nil, swallow: true))
}

@Test func releasingOptionCommitsButLetsTheEventThrough() {
    #expect(route(.flagsChanged, nil, [], visible: true) == KeyDecision(command: .commit, swallow: false))
    #expect(route(.flagsChanged, nil, [.option, .shift], visible: true) == .passThrough)
    #expect(route(.flagsChanged, nil, [], visible: false) == .passThrough)
}

@Test func tabKeyUpWithOptionIsSwallowed() {
    #expect(route(.keyUp, .tab, [.option]) == KeyDecision(command: nil, swallow: true))
    #expect(route(.keyUp, .tab) == .passThrough)
}
