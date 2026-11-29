import AppKit
import ItemtrayCore

/// One app's status item.
final class TrayItem: NSObject {
    let bundleID: String
    private let appURL: URL
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let onSecondaryClick: (TrayItem, NSStatusItem) -> Void

    var name: String {
        FileManager.default.displayName(atPath: appURL.path)
    }

    var path: String {
        DockBadges.normalize(appURL.path)
    }

    init(bundleID: String, appURL: URL, onSecondaryClick: @escaping (TrayItem, NSStatusItem) -> Void) {
        self.bundleID = bundleID
        self.appURL = appURL
        self.onSecondaryClick = onSecondaryClick
        super.init()
        // Lets macOS restore the position the user dragged this item to.
        statusItem.autosaveName = bundleID
        configureButton()
    }

    func setBadge(_ badge: String?) {
        statusItem.button?.title = badge.map { " \($0)" } ?? ""
    }

    func remove() {
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        let icon = NSWorkspace.shared.icon(forFile: appURL.path)
        icon.size = NSSize(width: 18, height: 18)
        button.image = icon
        button.imagePosition = .imageLeft
        button.setAccessibilityLabel(name)
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            return onSecondaryClick(self, statusItem)
        }
        performPrimaryAction()
    }

    private func performPrimaryAction() {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
        let frontmost = NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundleID
        switch ClickAction.resolve(isRunning: running != nil, isFrontmost: frontmost) {
        case .hide:
            running?.hide()
        case .open:
            NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
        }
    }
}
