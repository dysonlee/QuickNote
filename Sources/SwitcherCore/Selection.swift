/// The highlighted item in the switcher. Immutable: every move returns a new value.
public struct Selection: Equatable, Sendable {
    public let index: Int
    public let count: Int

    public init(index: Int, count: Int) {
        self.index = index
        self.count = count
    }

    /// Initial selection when the switcher opens.
    /// Forward (Option+Tab) jumps to the previously used window, index 1;
    /// reverse (Option+Shift+Tab) jumps to the oldest window.
    public static func start(count: Int, reverse: Bool) -> Selection? {
        guard count > 0 else { return nil }
        let index = reverse ? count - 1 : min(1, count - 1)
        return Selection(index: index, count: count)
    }

    public func next() -> Selection {
        Selection(index: (index + 1) % count, count: count)
    }

    public func previous() -> Selection {
        Selection(index: (index - 1 + count) % count, count: count)
    }

    /// Selects `newIndex` if it is valid, otherwise returns the selection unchanged.
    public func selecting(_ newIndex: Int) -> Selection {
        guard (0..<count).contains(newIndex) else { return self }
        return Selection(index: newIndex, count: count)
    }
}
