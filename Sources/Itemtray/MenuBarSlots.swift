import AppKit

/// Status items used as positions: apps are drawn into them from left to right, so
/// changing the order never recreates an item or needs to set its position.
final class MenuBarSlots: NSObject {
    var onClick: (_ bundleID: String) -> Void = { _ in }
    var menu: (_ bundleID: String) -> NSMenu = { _ in NSMenu() }

    private var slots: [NSStatusItem] = []
    private var content: [(app: AppInfo, badge: String?)] = []
    /// New or newly shown items report their position only after a moment.
    private var settling: DispatchWorkItem?

    func show(_ apps: [(app: AppInfo, badge: String?)]) {
        let changedCount = apps.count != content.count
        content = apps
        while slots.count < apps.count { slots.append(makeSlot(slots.count)) }
        for (index, slot) in slots.enumerated() { slot.isVisible = index < apps.count }
        draw()
        if changedCount { settle() }
    }

    /// The apps as they are arranged on screen now; nil when positions cannot be trusted.
    func visibleOrder() -> [String]? {
        guard settling == nil, !content.isEmpty else { return nil }
        let windows = slots.prefix(content.count).compactMap { $0.button?.window }
        guard windows.count == content.count,
              windows.allSatisfy({ $0.occlusionState.contains(.visible) }),
              Set(windows.map(\.frame.minX)).count == windows.count
        else { return nil }
        return orderedSlots().compactMap { $0.button?.identifier?.rawValue }
    }

    private func orderedSlots() -> [NSStatusItem] {
        slots.prefix(content.count).sorted {
            ($0.button?.window?.frame.minX ?? 0) < ($1.button?.window?.frame.minX ?? 0)
        }
    }

    private func settle() {
        settling?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.settling = nil
            self?.draw()
        }
        settling = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    private func draw() {
        for (slot, item) in zip(orderedSlots(), content) {
            guard let button = slot.button else { continue }
            // Touch the button only when what it shows has changed.
            if button.identifier?.rawValue != item.app.bundleID {
                button.identifier = NSUserInterfaceItemIdentifier(item.app.bundleID)
                button.image = item.app.icon(size: 18)
                button.setAccessibilityLabel(item.app.name)
            }
            let title = item.badge.map { " \($0)" } ?? ""
            if button.title != title { button.title = title }
        }
    }

    private func makeSlot(_ index: Int) -> NSStatusItem {
        let slot = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        slot.autosaveName = "slot-\(index)"
        slot.button?.imagePosition = .imageLeft
        slot.button?.target = self
        slot.button?.action = #selector(clicked(_:))
        slot.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        return slot
    }

    @objc private func clicked(_ button: NSStatusBarButton) {
        guard let id = button.identifier?.rawValue else { return }
        let event = NSApp.currentEvent
        guard event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true else {
            return onClick(id)
        }
        guard let slot = slots.first(where: { $0.button === button }) else { return }
        slot.menu = menu(id)
        button.performClick(nil)
        slot.menu = nil
    }
}
