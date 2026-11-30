import AppKit
import ItemtrayCore

/// Drags shown items where they belong: an item that just appeared left of the button goes
/// right of it (macOS puts new items inside the collapsed area), and after a change in
/// settings the items of that row take the row's order. Nothing else is moved, and the
/// first drag that is refused or brings nothing closer ends the whole run.
final class ItemPlacer {
    private struct Step {
        let source: NSWindow
        let target: NSWindow
        let from: CGFloat
        let to: CGFloat
        let isDone: () -> Bool
    }

    private let items: AppItems
    private let bar: () -> CollapseBar?
    private var scheduled: DispatchWorkItem?
    /// Called before the first drag; the returned closure runs after the last one.
    var willDrag: () -> () -> Void = { {} }
    /// True while something else is dragging.
    var isBlocked: () -> Bool = { false }
    private var didDrag: () -> Void = {}
    private(set) var isMoving = false
    /// A row's order from settings, left to right, still to be applied.
    private var wantedOrder: [String] = []
    private var movedApp: String?
    private var orderDrags = 0

    init(items: AppItems, bar: @escaping () -> CollapseBar?) {
        self.items = items
        self.bar = bar
    }

    /// True while the menu bar does not yet show what it should, so it must not be read back.
    var isBusy: Bool { isMoving || !wantedOrder.isEmpty || !items.appeared.isEmpty }

    func reorder(_ wanted: [String], moved: String) {
        wantedOrder = wanted
        movedApp = moved
        orderDrags = 0
        // A drop in settings should be answered at once; new items need time to appear.
        schedule(after: items.appeared.isEmpty ? 0.15 : 0.8)
    }

    func schedule(after delay: TimeInterval = 0.8) {
        scheduled?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.run() }
        scheduled = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func run() {
        guard !isMoving, !items.appeared.isEmpty || !wantedOrder.isEmpty else { return }
        guard AXIsProcessTrusted(), !strays().isEmpty || orderMove() != nil else { return clear() }
        guard !CommandDrag.userIsBusy, !isBlocked() else { return schedule(after: 1) }
        isMoving = true
        didDrag = willDrag()
        let didExpand = needsExpansion() && bar()?.suspendCollapse(for: .drag) == true
        // Give expanded items time to take and report their positions.
        later(didExpand ? 0.6 : 0) { $0.moveNext() }
    }

    /// Only items left of the button can be inside the collapsed area.
    private func needsExpansion() -> Bool {
        guard let anchor = bar()?.buttonWindow else { return false }
        return !strays().isEmpty
            || wantedOrder.compactMap(items.window(for:)).contains { $0.frame.minX < anchor.frame.minX }
    }

    /// New items still left of the button.
    private func strays() -> [(id: String, window: NSWindow)] {
        guard let anchor = bar()?.buttonWindow else { return [] }
        return items.appeared
            .compactMap { id in items.window(for: id).map { (id: id, window: $0) } }
            .filter { $0.window.frame.minX < anchor.frame.minX }
    }

    private func orderMove() -> ReorderMove? {
        // A drag can land one place off; allow a second one per app, then give up.
        guard orderDrags < wantedOrder.count * 2 else { return nil }
        let placed = wantedOrder.compactMap { id in items.window(for: id).map { (id, $0.frame.minX) } }
        let current = placed.sorted { $0.1 < $1.1 }.map(\.0)
        return ReorderMove.next(current: current, wanted: wantedOrder, moved: movedApp)
    }

    /// The next drag, only between items that are on screen right now.
    private func nextStep() -> Step? {
        let onScreen = { (window: NSWindow) in window.occlusionState.contains(.visible) }
        // The rightmost one first; moving from the right keeps the order.
        let stray = strays().filter { onScreen($0.window) }.max { $0.window.frame.minX < $1.window.frame.minX }
        if let stray, let anchor = bar()?.buttonWindow, onScreen(anchor) {
            return Step(source: stray.window, target: anchor, from: stray.window.frame.midX,
                        to: anchor.frame.maxX - 3) { stray.window.frame.minX > anchor.frame.minX }
        }
        guard let move = orderMove(), let source = items.window(for: move.item),
              let target = items.window(for: move.neighbor), onScreen(source), onScreen(target)
        else { return nil }
        let drop = move.side == .leftOf ? target.frame.minX + 3 : target.frame.maxX - 3
        return Step(source: source, target: target, from: source.frame.midX, to: drop) { [weak self] in self?.orderMove() != move }
    }

    private func moveNext() {
        guard !CommandDrag.userIsBusy, let first = nextStep() else { return finish() }
        later(0.15) { placer in
            // A position that is still changing cannot be dragged from.
            guard let step = placer.nextStep(), step.source === first.source,
                  step.from == first.from, step.to == first.to
            else { return placer.finish() }
            placer.drag(step)
        }
    }

    private func drag(_ step: Step) {
        if !wantedOrder.isEmpty { orderDrags += 1 }
        let start = CommandDrag.point(x: step.from, of: step.source)
        let end = CommandDrag.point(x: step.to, of: step.target)
        let before = step.source.frame.midX
        CommandDrag.perform(from: start, to: end) { [weak self] done in
            guard done else { self?.finish(); return }
            self?.later(0.5) {
                let isDone = step.isDone()
                let isCloser = DragProgress.isCloser(
                    before: before, after: step.source.frame.midX, goal: step.to)
                isDone || isCloser ? $0.moveNext() : $0.finish()
            }
        }
    }

    private func later(_ delay: TimeInterval, _ work: @escaping (ItemPlacer) -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self.map(work) }
    }

    private func finish() {
        bar()?.resumeCollapse(for: .drag)
        isMoving = false
        didDrag()
        clear()
    }

    private func clear() {
        items.appeared.removeAll()
        wantedOrder = []
    }
}
