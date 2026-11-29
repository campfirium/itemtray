import AppKit
import ItemtrayCore

/// Drags shown items where they belong: an item that just appeared left of the button goes
/// right of it (macOS puts new items inside the collapsed area), and after a change in
/// settings the items of that row take the row's order. Nothing else is moved, so an
/// arrangement the user makes in the menu bar is left alone.
final class ItemPlacer {
    private let items: AppItems
    private let bar: () -> CollapseBar?
    private var scheduled: DispatchWorkItem?
    /// Called before the first drag; the returned closure runs after the last one.
    var willDrag: () -> () -> Void = { {} }
    private var didDrag: () -> Void = {}
    private var isMoving = false
    /// A row's order from settings, left to right, still to be applied.
    private var wantedOrder: [String] = []
    private var orderDrags = 0
    /// Failed drags per app; after two the item is left where it is.
    private var failures: [String: Int] = [:]

    init(items: AppItems, bar: @escaping () -> CollapseBar?) {
        self.items = items
        self.bar = bar
    }

    /// True while the menu bar does not yet show what it should, so it must not be read back.
    var isBusy: Bool { isMoving || !wantedOrder.isEmpty || !items.appeared.isEmpty }

    func reorder(_ wanted: [String]) {
        wantedOrder = wanted
        orderDrags = 0
        schedule()
    }

    func schedule(after delay: TimeInterval = 0.8) {
        scheduled?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.run() }
        scheduled = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func run() {
        guard !isMoving, !items.appeared.isEmpty || !wantedOrder.isEmpty else { return }
        guard AXIsProcessTrusted(), strayItem() != nil || orderMove() != nil else { return clear() }
        guard !CommandDrag.userIsBusy else { return schedule(after: 1) }
        isMoving = true
        didDrag = willDrag()
        if strayItem() != nil { bar()?.suspendCollapse() }
        // Give expanded items a moment to report their positions.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.moveNext() }
    }

    /// The rightmost new item still left of the button; moving from the right keeps order.
    private func strayItem() -> (id: String, window: NSWindow)? {
        guard let anchor = bar()?.buttonWindow else { return nil }
        return items.appeared
            .compactMap { id in items.window(for: id).map { (id: id, window: $0) } }
            .filter { $0.window.frame.minX < anchor.frame.minX && failures[$0.id, default: 0] < 2 }
            .filter { $0.window.occlusionState.contains(.visible) }
            .max { $0.window.frame.minX < $1.window.frame.minX }
    }

    private func orderMove() -> ReorderMove? {
        // A drag can land one place off; allow a second one per app, then give up.
        guard orderDrags < wantedOrder.count * 2 else { return nil }
        let placed = wantedOrder.compactMap { id in items.window(for: id).map { (id, $0.frame.minX) } }
        let current = placed.sorted { $0.1 < $1.1 }.map(\.0)
        return ReorderMove.next(current: current, wanted: wantedOrder)
    }

    private func moveNext() {
        guard !CommandDrag.userIsBusy, let anchor = bar()?.buttonWindow else { return finish() }
        if let stray = strayItem() {
            return drag(stray.window, to: anchor.frame.maxX - 3, of: anchor) { [weak self] in
                self?.check(stray.id)
            }
        }
        guard let move = orderMove(), let source = items.window(for: move.item),
              let target = items.window(for: move.before) else { return finish() }
        orderDrags += 1
        drag(source, to: target.frame.minX + 3, of: target) { [weak self] in self?.moveNext() }
    }

    private func drag(_ source: NSWindow, to x: CGFloat, of target: NSWindow, then: @escaping () -> Void) {
        let start = CommandDrag.point(x: source.frame.midX, of: source)
        CommandDrag.perform(from: start, to: CommandDrag.point(x: x, of: target)) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: then)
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
        didDrag()
        // Interrupted by the user: try again later.
        if strayItem() != nil || orderMove() != nil { schedule(after: 1) } else { clear() }
    }

    private func clear() {
        items.appeared.removeAll()
        wantedOrder = []
    }
}
