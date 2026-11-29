import AppKit

/// Apps with a Dock icon that are running, most recently used first. The system does not
/// expose the Command-Tab order, so recency is only known from the time Itemtray starts.
final class RunningApps: NSObject {
    var onChange: (() -> Void)?
    var onLaunch: ((NSRunningApplication) -> Void)?
    private(set) var bundleIDs: [String] = []

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(launched(_:)),
                           name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(refresh),
                           name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(activated(_:)),
                           name: NSWorkspace.didActivateApplicationNotification, object: nil)
        refresh()
    }

    @objc private func refresh() {
        let current = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(AppKey.of)
        var seen = Set<String>()
        bundleIDs = (bundleIDs.filter(current.contains) + current).filter { seen.insert($0).inserted }
        onChange?()
    }

    @objc private func launched(_ note: Notification) {
        refresh()
        if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
            onLaunch?(app)
        }
    }

    @objc private func activated(_ note: Notification) {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if let app, app.activationPolicy == .regular, let id = AppKey.of(app) {
            bundleIDs.removeAll { $0 == id }
            bundleIDs.insert(id, at: 0)
        }
        refresh()
    }
}
