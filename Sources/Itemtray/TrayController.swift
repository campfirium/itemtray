import AppKit
import ItemtrayCore
import UniformTypeIdentifiers

/// Owns the menu bar items and the settings window.
final class TrayController: NSObject {
    private let model = TrayModel()
    private let slots = MenuBarSlots()
    private var trayItem: NSStatusItem?
    private var showingHidden = false
    private lazy var settings = SettingsWindow(model: model) { [weak self] in self?.addApp() }

    func start() {
        // Created first so it starts to the right of the app items.
        trayItem = makeTrayItem()
        slots.onClick = { [weak self] in self?.activate($0) }
        slots.menu = { [weak self] in self?.menu(for: $0) ?? NSMenu() }
        model.menuBarOrder = { [weak self] in self?.slots.visibleOrder() }
        model.onChange = { [weak self] in self?.render() }
        model.start()
    }

    func stop() {
        model.adoptMenuBarOrder()
    }

    func showSettings() {
        model.adoptMenuBarOrder()
        settings.show()
    }

    private func render() {
        updateTrayIcon()
        let order = model.config.menuBarOrder(running: Set(model.running), badged: model.badgedIDs,
                                              showingHidden: showingHidden)
        slots.show(order.compactMap { id in
            AppInfo(bundleID: id).map { ($0, model.badge(for: $0)) }
        })
    }

    private func makeTrayItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "itemtray"
        item.isVisible = true
        item.button?.target = self
        item.button?.action = #selector(trayClicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        return item
    }

    private var hasHiddenApps: Bool {
        !model.config.bundleIDs(in: .hidden).isEmpty
    }

    /// A chevron while there are hidden apps to expand, the tray symbol otherwise.
    private func updateTrayIcon() {
        if !hasHiddenApps { showingHidden = false }
        let symbol = !hasHiddenApps ? "tray" : showingHidden ? "chevron.right" : "chevron.left"
        trayItem?.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Itemtray")
    }

    /// Left click expands or collapses hidden apps. Right click, or any click while
    /// nothing is hidden, opens the menu.
    @objc private func trayClicked() {
        let event = NSApp.currentEvent
        let secondary = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        if hasHiddenApps && !secondary {
            model.adoptMenuBarOrder()
            showingHidden.toggle()
            return render()
        }
        trayItem?.menu = menu(for: nil)
        trayItem?.button?.performClick(nil)
        trayItem?.menu = nil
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
