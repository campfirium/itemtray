import AppKit
import ItemtrayCore

/// What clicking an app's status item does, and its menu.
final class AppActions: NSObject {
    private let model: TrayModel
    private let showSettings: () -> Void

    init(model: TrayModel, showSettings: @escaping () -> Void) {
        self.model = model
        self.showSettings = showSettings
    }

    func click(_ key: String) {
        let running = process(for: key)
        // A starting program may be in front before it has a window; hiding it then would be wrong.
        let frontmost = running != nil && running == NSWorkspace.shared.frontmostApplication
            && !model.starting.keys.contains(key)
        switch ClickAction.resolve(isRunning: running != nil, isFrontmost: frontmost) {
        case .hide:
            running?.hide()
        case .open:
            // A launcher's program and a bare executable cannot be opened as apps.
            if let running, model.config.target(of: key) != nil || key.hasPrefix("/") {
                running.unhide()
                running.activate()
            } else {
                open(key)
            }
        }
    }

    /// Quit or open the app, what a launcher tracks, and the way to the settings.
    func menu(for key: String) -> NSMenu {
        let menu = NSMenu()
        // Like the Dock, offer no way to quit Finder.
        if let app = AppInfo(bundleID: key), key != "com.apple.finder" {
            let isRunning = process(for: key) != nil
            let title = "\(isRunning ? "Quit" : "Open") \(app.name)"
            let action = isRunning ? #selector(quitApp(_:)) : #selector(openApp(_:))
            add(title, action, to: menu).representedObject = key
            menu.addItem(.separator())
        }
        if Launcher.isLauncher(key: key) { addTracking(key, to: menu) }
        add("Settings…", #selector(openSettings), to: menu)
        return menu
    }

    private func addTracking(_ key: String, to menu: NSMenu) {
        if let target = model.config.target(of: key) {
            let name = AppInfo(bundleID: target)?.name ?? (target as NSString).lastPathComponent
            menu.addItem(withTitle: "Tracking: \(name)", action: nil, keyEquivalent: "")
            add("Stop Tracking", #selector(stopTracking(_:)), to: menu).representedObject = key
        }
        let choices = NSMenu()
        for id in model.running where id != key && !model.config.contains(id) {
            guard let app = AppInfo(bundleID: id), id != Bundle.main.bundleIdentifier else { continue }
            let entry = add(app.name, #selector(trackApp(_:)), to: choices)
            entry.representedObject = [key, id]
            entry.image = app.icon(size: 16)
        }
        menu.addItem(withTitle: "Track a Running App", action: nil, keyEquivalent: "").submenu = choices
        menu.addItem(.separator())
    }

    private func process(for key: String) -> NSRunningApplication? {
        AppKey.running(model.config.target(of: key) ?? key).first
    }

    private func open(_ key: String) {
        // Opening a bare executable would run it in Terminal.
        guard let app = AppInfo(bundleID: key), !key.hasPrefix("/") || Launcher.isLauncher(key: key)
        else { return NSSound.beep() }
        // A launcher can take long to show anything, and opening it again would start it twice.
        let isLauncher = Launcher.isLauncher(key: key)
        if isLauncher, model.starting.keys.contains(key) { return }
        if isLauncher { model.starting.begin(key) }
        NSWorkspace.shared.openApplication(at: app.url, configuration: NSWorkspace.OpenConfiguration()) {
            [weak model] _, error in
            if error != nil { DispatchQueue.main.async { model?.starting.end(key) } }
        }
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
        guard let key = sender.representedObject as? String else { return }
        AppKey.running(model.config.target(of: key) ?? key).forEach { $0.terminate() }
    }

    @objc private func openApp(_ sender: NSMenuItem) {
        if let key = sender.representedObject as? String { open(key) }
    }

    @objc private func stopTracking(_ sender: NSMenuItem) {
        if let key = sender.representedObject as? String { model.track(nil, for: key) }
    }

    @objc private func trackApp(_ sender: NSMenuItem) {
        guard let pair = sender.representedObject as? [String], pair.count == 2 else { return }
        model.track(pair[1], for: pair[0])
    }
}
