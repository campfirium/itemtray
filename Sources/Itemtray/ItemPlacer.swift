import AppKit

/// Moves shown items that appeared left of the button to its right. macOS puts a new item
/// leftmost, which is inside the collapsed area. Only items that have just appeared are
/// moved, so an arrangement the user makes later is left alone.
final class ItemPlacer {
    private let items: AppItems
    private let bar: () -> CollapseBar?
    private var scheduled: DispatchWorkItem?
    private(set) var isMoving = false
    /// Failed drags per app; after two the item is left where it is.
    private var failures: [String: Int] = [:]

    init(items: AppItems, bar: @escaping () -> CollapseBar?) {
        self.items = items
        self.bar = bar
    }

    func schedule(after delay: TimeInterval = 0.8) {
        scheduled?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.run() }
        scheduled = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func run() {
        guard !isMoving, AXIsProcessTrusted(), !items.appeared.isEmpty else { return }
        guard strayItem() != nil else { return items.appeared.removeAll() }
        guard !CommandDrag.userIsBusy else { return schedule(after: 1) }
        isMoving = true
        bar()?.suspendCollapse()
        // Give the expanded items a moment to report their positions.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.moveNext() }
    }

    /// The rightmost wanted item still left of the button; moving from the right keeps order.
    private func strayItem() -> (id: String, window: NSWindow)? {
        guard let anchor = bar()?.buttonWindow else { return nil }
        return items.appeared
            .compactMap { id in items.window(for: id).map { (id: id, window: $0) } }
            .filter { $0.window.frame.minX < anchor.frame.minX && failures[$0.id, default: 0] < 2 }
            .filter { $0.window.occlusionState.contains(.visible) }
            .max { $0.window.frame.minX < $1.window.frame.minX }
    }

    private func moveNext() {
        guard !CommandDrag.userIsBusy, let stray = strayItem(), let anchor = bar()?.buttonWindow else {
            return finish()
        }
        let start = CommandDrag.point(x: stray.window.frame.midX, of: stray.window)
        let end = CommandDrag.point(x: anchor.frame.maxX - 3, of: anchor)
        CommandDrag.perform(from: start, to: end) { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self?.check(stray.id) }
        }
    }

    private func check(_ id: String) {
        let moved = items.window(for: id).map { window in
            window.frame.minX > (bar()?.buttonWindow?.frame.minX ?? .infinity)
        } ?? false
        if moved { items.appeared.remove(id) } else { failures[id, default: 0] += 1 }
        moveNext()
    }

    private func finish() {
        bar()?.resumeCollapse()
        isMoving = false
        // Interrupted by the user: try again later.
        if strayItem() != nil { schedule(after: 1) } else { items.appeared.removeAll() }
    }
}
