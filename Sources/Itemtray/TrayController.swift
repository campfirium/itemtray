import AppKit
import ItemtrayCore
import UniformTypeIdentifiers

/// Owns the menu bar items and the settings window.
final class TrayController: NSObject {
    private let model = TrayModel()
    private var bar: CollapseBar?
    /// Right of the chevron, placed there explicitly.
    private lazy var shown = MenuBarSlots(name: "shown") { [weak self] in self?.bar?.positionRightOfChevron }
    /// Hidden-row apps. New items land leftmost, which is inside the collapsed area.
    private let hidden = MenuBarSlots(name: "hidden")
    private lazy var settings = SettingsWindow(model: model) { [weak self] in self?.addApp() }

    func start() {
        let bar = CollapseBar()
        bar.menu = { [weak self] in self?.menu(for: nil) ?? NSMenu() }
        self.bar = bar
        for slots in [shown, hidden] {
            slots.onClick = { [weak self] in self?.activate($0) }
            slots.menu = { [weak self] in self?.menu(for: $0) ?? NSMenu() }
        }
        model.menuBarOrders = { [weak self] in
            [self?.shown, self?.hidden].compactMap { $0?.visibleOrder() }
        }
        model.onChange = { [weak self] in self?.render() }
        // The chevron needs its position before app items can be placed beside it.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.model.start()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { bar.restore() }
        }
    }

    func stop() {
        model.adoptMenuBarOrder()
    }

    func showSettings() {
        model.adoptMenuBarOrder()
        settings.show()
    }

    private func render() {
        let order = model.config.menuBarOrder(running: Set(model.running), badged: model.badgedIDs)
        shown.show(apps(order))
        hidden.show(apps(model.config.bundleIDs(in: .hidden)))
    }

    private func apps(_ bundleIDs: [String]) -> [(app: AppInfo, badge: String?)] {
        bundleIDs.compactMap { id in AppInfo(bundleID: id).map { ($0, model.badge(for: $0)) } }
    }

    private func activate(_ bundleID: String) {
        guard let app = AppInfo(bundleID: bundleID) else { return }
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
        let frontmost = NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundleID
        switch ClickAction.resolve(isRunning: running != nil, isFrontmost: frontmost) {
        case .hide:
            running?.hide()
        case .open:
            NSWorkspace.shared.openApplication(at: app.url, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    /// The tray item's menu, or an app item's menu when `bundleID` is given.
    private func menu(for bundleID: String?) -> NSMenu {
        let menu = NSMenu()
        if let bundleID, let app = AppInfo(bundleID: bundleID) {
            add("Remove \(app.name)", #selector(removeApp(_:)), to: menu).representedObject = bundleID
        }
        add("Settings…", #selector(openSettings), to: menu)
        add("Add Application…", #selector(addApp), to: menu)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Itemtray", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        return menu
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        entry.target = self
        return entry
    }

    @objc private func openSettings() {
        showSettings()
    }

    @objc private func removeApp(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        // Redraw after the menu, which belongs to one of the items, has closed.
        DispatchQueue.main.async { [weak self] in self?.model.remove(id) }
    }

    @objc private func addApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        NSApp.activate()
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            guard let id = Bundle(url: url)?.bundleIdentifier, !model.config.contains(id) else { continue }
            model.place(id, in: .always)
        }
    }
}
