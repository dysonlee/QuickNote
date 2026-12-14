import Testing
@testable import SwitcherCore

@Test func forwardStartSelectsPreviousWindow() {
    #expect(Selection.start(count: 5, reverse: false)?.index == 1)
}

@Test func reverseStartSelectsLastWindow() {
    #expect(Selection.start(count: 5, reverse: true)?.index == 4)
}

@Test func singleWindowStartsAtZero() {
    #expect(Selection.start(count: 1, reverse: false)?.index == 0)
}

@Test func emptyListHasNoSelection() {
    #expect(Selection.start(count: 0, reverse: false) == nil)
}

@Test func nextAndPreviousWrapAround() throws {
    let last = Selection(index: 2, count: 3)
    #expect(last.next().index == 0)
    #expect(Selection(index: 0, count: 3).previous().index == 2)
}

@Test func movingReturnsNewValueAndLeavesOriginalUntouched() {
    let original = Selection(index: 1, count: 3)
    let moved = original.next()
    #expect(original.index == 1)
    #expect(moved.index == 2)
}

@Test func selectingOutOfRangeIndexIsIgnored() {
    let selection = Selection(index: 1, count: 3)
    #expect(selection.selecting(7) == selection)
    #expect(selection.selecting(0).index == 0)
}
