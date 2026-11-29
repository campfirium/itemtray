import AppKit
import ItemtrayCore
import UniformTypeIdentifiers

/// Owns the status items and keeps them in step with the app list and badges.
final class TrayController: NSObject {
    private let list = TrayAppList(defaults: .standard)
    private let poller = BadgePoller()
    private var items: [TrayItem] = []
    private var placeholder: NSStatusItem?
    private var badges: [String: String]?

    func start() {
        // macOS puts each new status item to the left. Creating in the order apps were added
        // gives the same row after a relaunch as when they were added, newest leftmost.
        list.bundleIDs.forEach(show)
        updatePlaceholder()
        poller.onChange = { [weak self] in self?.apply($0) }
        poller.start()
    }

    private func show(_ bundleID: String) {
        // An app that is currently missing stays listed and returns on the next launch.
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }
        let item = TrayItem(bundleID: bundleID, appURL: url) { [weak self] item, statusItem in
            self?.popUp(self?.menu(for: item), from: statusItem)
        }
        item.setBadge(badges?[item.path])
        items.append(item)
    }

    private func apply(_ badges: [String: String]?) {
        self.badges = badges
        items.forEach { $0.setBadge(badges?[$0.path]) }
    }

    /// Keeps a way back into the app while no app item is shown.
    private func updatePlaceholder() {
        if items.isEmpty, placeholder == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.button?.image = NSImage(systemSymbolName: "tray", accessibilityDescription: "Itemtray")
            item.menu = menu(for: nil)
            placeholder = item
        } else if !items.isEmpty, let item = placeholder {
            NSStatusBar.system.removeStatusItem(item)
            placeholder = nil
        }
    }

    private func popUp(_ menu: NSMenu?, from statusItem: NSStatusItem) {
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }
}

// MARK: - Menu

private final class TrayMenu: NSMenu {
    weak var item: TrayItem?
}

extension TrayController: NSMenuDelegate {
    private func menu(for item: TrayItem?) -> NSMenu {
        let menu = TrayMenu()
        menu.delegate = self
        menu.item = item
        rebuild(menu)
        return menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuild(menu)
    }

    private func rebuild(_ menu: NSMenu) {
        menu.removeAllItems()
        if let item = (menu as? TrayMenu)?.item {
            add("Remove \(item.name)", #selector(removeApp(_:)), to: menu).representedObject = item
        }
        add("Add Application…", #selector(addApp), to: menu)
        if !AXIsProcessTrusted() {
            add("Allow Badge Reading…", #selector(requestPermission), to: menu)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Itemtray", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        entry.target = self
        return entry
    }

    @objc private func removeApp(_ sender: NSMenuItem) {
        guard let item = sender.representedObject as? TrayItem else { return }
        list.remove(item.bundleID)
        items.removeAll { $0 === item }
        // The menu belongs to this item, so remove it after the menu has closed.
        DispatchQueue.main.async { [weak self] in
            item.remove()
            self?.updatePlaceholder()
        }
    }

    @objc private func addApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        NSApp.activate()
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier, list.add(id) { show(id) }
        }
        updatePlaceholder()
    }

    @objc private func requestPermission() {
        let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(prompt)
    }
}
