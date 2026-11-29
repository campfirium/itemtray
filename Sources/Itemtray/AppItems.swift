import AppKit

/// One status item per app, kept under a name of its own so macOS can remember where the
/// user put it. Items that are not needed are only made invisible; an item is removed
/// when its app leaves the group.
final class AppItems: NSObject {
    var onClick: (_ bundleID: String) -> Void = { _ in }
    var menu: (_ bundleID: String) -> NSMenu = { _ in NSMenu() }

    private static let blinkKey = "starting"
    private let group: String
    private var items: [String: NSStatusItem] = [:]
    /// Apps whose item has appeared and has not been checked for its place yet.
    var appeared: Set<String> = []
    /// New or newly shown items report their position only after a moment.
    private var settling: DispatchWorkItem?

    init(group: String) {
        self.group = group
    }

    /// Shows `apps`, listed left to right. `members` are all apps of this group.
    func show(_ apps: [(app: AppInfo, badge: String?)], members: Set<String>) {
        for (id, item) in items where !members.contains(id) {
            NSStatusBar.system.removeStatusItem(item)
            items[id] = nil
        }
        let wanted = Set(apps.map(\.app.bundleID))
        for (id, item) in items where !wanted.contains(id) && item.isVisible {
            item.isVisible = false
        }
        var added = false
        // A new item lands left of the existing ones, so create from the right.
        for (app, badge) in apps.reversed() {
            if items[app.bundleID]?.isVisible != true {
                appeared.insert(app.bundleID)
                added = true
            }
            let item = items[app.bundleID] ?? makeItem(for: app)
            if !item.isVisible { item.isVisible = true }
            let title = badge.map { " \($0)" } ?? ""
            if item.button?.title != title { item.button?.title = title }
        }
        appeared.formIntersection(wanted)
        if added { settle() }
    }

    func window(for id: String) -> NSWindow? {
        items[id].flatMap { $0.isVisible ? $0.button?.window : nil }
    }

    /// Blinks the items of apps that are starting.
    func blink(_ starting: Set<String>) {
        for (id, item) in items {
            guard let button = item.button else { continue }
            button.wantsLayer = true
            guard starting.contains(id) else {
                button.layer?.removeAnimation(forKey: Self.blinkKey)
                continue
            }
            if button.layer?.animation(forKey: Self.blinkKey) != nil { continue }
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 1
            fade.toValue = 0.25
            fade.duration = 0.6
            fade.autoreverses = true
            fade.repeatCount = .infinity
            button.layer?.add(fade, forKey: Self.blinkKey)
        }
    }

    /// The apps as they are arranged on screen now; nil when positions cannot be trusted.
    func visibleOrder() -> [String]? {
        let visible = items.filter { $0.value.isVisible }
        let windows = visible.compactMap { id, item in item.button?.window.map { (id, $0) } }
        guard settling == nil, !windows.isEmpty, windows.count == visible.count,
              windows.allSatisfy({ $0.1.occlusionState.contains(.visible) }),
              Set(windows.map { $0.1.frame.minX }).count == windows.count
        else { return nil }
        return windows.sorted { $0.1.frame.minX < $1.1.frame.minX }.map(\.0)
    }

    private func settle() {
        settling?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.settling = nil }
        settling = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    private func makeItem(for app: AppInfo) -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "\(group).\(app.bundleID)"
        item.button?.identifier = NSUserInterfaceItemIdentifier(app.bundleID)
        item.button?.image = app.icon(size: 22)
        item.button?.setAccessibilityLabel(app.name)
        item.button?.imagePosition = .imageLeft
        item.button?.target = self
        item.button?.action = #selector(clicked(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        items[app.bundleID] = item
        return item
    }

    @objc private func clicked(_ button: NSStatusBarButton) {
        guard let id = button.identifier?.rawValue else { return }
        let event = NSApp.currentEvent
        guard event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true else {
            return onClick(id)
        }
        guard let item = items[id] else { return }
        item.menu = menu(id)
        button.performClick(nil)
        item.menu = nil
    }
}
