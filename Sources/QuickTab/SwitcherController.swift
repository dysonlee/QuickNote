import AppKit
import SwitcherCore

/// Ties keyboard commands, the window list, thumbnails and the panel together.
@MainActor
final class SwitcherController: HotkeyTapDelegate {
    private let panel = SwitcherPanel()
    private let thumbnails = ThumbnailStore()
    private let icons = AppIconCache()
    private var windows: [WindowInfo] = []
    private var selection: Selection?

    var isSwitcherVisible: Bool { selection != nil }

    init() {
        panel.onItemClicked = { [weak self] index in
            guard let self, let selection = self.selection else { return }
            self.selection = selection.selecting(index)
            self.commit()
        }
    }

    func handle(_ command: SwitcherCommand) {
        switch command {
        case .open(let reverse): open(reverse: reverse)
        case .next: move(selection?.next())
        case .previous: move(selection?.previous())
        case .commit: commit()
        case .cancel: close()
        }
    }

    /// Captures thumbnails ahead of time so the first Option+Tab already has images.
    func prewarm() {
        thumbnails.refresh(WindowSource.switchableWindows()) { _, _ in }
    }

    private func open(reverse: Bool) {
        let current = WindowSource.switchableWindows()
        guard let start = Selection.start(count: current.count, reverse: reverse) else { return }
        windows = current
        selection = start
        icons.retainOnly(pids: Set(current.map(\.pid)))

        // Show immediately with cached thumbnails (or app icons), then refresh in the background.
        panel.show(
            windows: current,
            icons: current.map { icons.icon(for: $0.pid) },
            thumbnails: current.map { thumbnails.image(for: $0.id) },
            selection: start.index
        )
        thumbnails.refresh(current) { [weak self] id, image in
            guard let self, self.isSwitcherVisible else { return }
            self.panel.updateThumbnail(image, for: id)
        }
    }

    private func move(_ newSelection: Selection?) {
        guard let newSelection else { return }
        selection = newSelection
        panel.select(newSelection.index)
    }

    private func commit() {
        guard let selection, windows.indices.contains(selection.index) else {
            close()
            return
        }
        let target = windows[selection.index]
        close()
        WindowFocuser.focus(target)
    }

    private func close() {
        selection = nil
        windows = []
        panel.hide()
    }
}
