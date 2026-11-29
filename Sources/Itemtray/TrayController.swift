import AppKit
import ItemtrayCore
import UniformTypeIdentifiers

/// Owns the menu bar items and the settings window.
final class TrayController: NSObject {
    private let model = TrayModel()
    private var bar: CollapseBar?
    private let shown = AppItems(group: "shown")
    /// Hidden-row apps. Created after the divider, so they start inside the collapsed area.
    private let hidden = AppItems(group: "hidden")
    private lazy var placer = ItemPlacer(items: shown) { [weak self] in self?.bar }
    private lazy var settings = SettingsWindow(model: model) { [weak self] in self?.addApp() }

    func start() {
        for items in [shown, hidden] {
            items.onClick = { [weak self] in self?.activate($0) }
            items.menu = { [weak self] in self?.menu(for: $0) ?? NSMenu() }
        }
        model.menuBarOrders = { [weak self] in
            guard let self, !placer.isBusy else { return [] }
            return [shown, hidden].compactMap { $0.visibleOrder() }
        }
        // The synthesized drag can push the settings window away; bring it back.
        placer.willDrag = { [weak self] in
            guard self?.settings.isOpen == true else { return {} }
            return { self?.settings.show() }
        }
        // Hidden-row items are off screen while collapsed, so only shown rows are reordered.
        model.onPlaced = { [weak self] behavior, order, id in
            if behavior != .hidden { self?.placer.reorder(order, moved: id) }
        }
        model.start()
        model.onChange = { [weak self] in self?.render() }
        render()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.bar?.restore() }
    }

    func stop() {
        model.adoptMenuBarOrder()
    }

    func showSettings() {
        model.adoptMenuBarOrder()
        settings.onVisibilityChange = { [weak self] in self?.bar?.holdOpen($0) }
        settings.show()
    }

    private func render() {
        let order = model.config.menuBarOrder(running: Set(model.running), badged: model.badgedIDs)
        let rows: [Behavior] = [.whenBadged, .whenRunning, .always]
        shown.show(apps(order), members: Set(rows.flatMap { model.config.bundleIDs(in: $0) }))
        // Creation order decides the first placement: shown apps, chevron and divider, hidden.
        if bar == nil { bar = makeBar() }
        let tucked = model.config.bundleIDs(in: .hidden)
        hidden.show(apps(tucked), members: Set(tucked))
        if !shown.appeared.isEmpty { placer.schedule() }
    }

    private func makeBar() -> CollapseBar {
        let bar = CollapseBar()
        bar.openSettings = { [weak self] in self?.showSettings() }
        return bar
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

    /// An app item's menu: quit or open the app, and the way to the settings.
    private func menu(for bundleID: String) -> NSMenu {
        let menu = NSMenu()
        // Like the Dock, offer no way to quit Finder.
        if let app = AppInfo(bundleID: bundleID), bundleID != "com.apple.finder" {
            let isRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
            let title = "\(isRunning ? "Quit" : "Open") \(app.name)"
            let action = isRunning ? #selector(quitApp(_:)) : #selector(openApp(_:))
            add(title, action, to: menu).representedObject = bundleID
            menu.addItem(.separator())
        }
        add("Settings…", #selector(openSettings), to: menu)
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

    @objc private func quitApp(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        NSRunningApplication.runningApplications(withBundleIdentifier: id).forEach { $0.terminate() }
    }

    @objc private func openApp(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String, let app = AppInfo(bundleID: id) else { return }
        NSWorkspace.shared.openApplication(at: app.url, configuration: NSWorkspace.OpenConfiguration())
    }

    private func addApp() {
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
