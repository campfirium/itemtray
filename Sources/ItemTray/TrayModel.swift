import AppKit
import ItemTrayCore

/// The state behind the menu bar and the settings window.
final class TrayModel: ObservableObject {
    @Published private(set) var config: TrayConfig
    @Published private(set) var running: [String] = []
    /// Badge text by normalized bundle path; nil while the Dock cannot be read.
    @Published private(set) var badges: [String: String]?

    /// Reads the order the user arranged in the menu bar, so a change does not undo it.
    var menuBarOrders: () -> [[String]] = { [] }
    var onChange: () -> Void = {}
    /// The user placed an app in a row; passes that row's order, left to right, and the app.
    var onPlaced: (Behavior, [String], String) -> Void = { _, _, _ in }

    private let store = TrayConfigStore(defaults: .standard)
    private let poller = BadgePoller()
    private let runningApps = RunningApps()
    private let launches = LauncherTracker()
    let starting = StartingApps()

    init() {
        config = store.load()
    }

    func start() {
        runningApps.onChange = { [weak self] in
            guard let self else { return }
            self.update { self.running = self.runningApps.bundleIDs }
            self.endStarted()
        }
        starting.onChange = { [weak self] in self?.onChange() }
        launches.config = { [weak self] in self?.config ?? TrayConfig() }
        launches.onFound = { [weak self] target, launcher in self?.track(target, for: launcher) }
        runningApps.onLaunch = { [weak self] in self?.launches.launched($0) }
        runningApps.start()
        launches.followRunning()
        poller.onChange = { [weak self] badges in self?.update { self?.badges = badges } }
        poller.start()
        onChange()
    }

    /// Read again whenever the badges change, which they do once access is granted or revoked.
    var needsAccess: Bool {
        badges == nil && !AXIsProcessTrusted()
    }

    private func badge(for app: AppInfo) -> String? {
        badges?[app.path]
    }

    /// A launcher's badge is the one of the program it starts.
    func badge(for key: String) -> String? {
        AppInfo(bundleID: config.target(of: key) ?? key).flatMap(badge)
    }

    var runningKeys: Set<String> {
        config.running(Set(running))
    }

    var badgedIDs: Set<String> {
        Set(config.entries.map(\.bundleID).filter { badge(for: $0) != nil })
    }

    func track(_ target: String?, for key: String) {
        update { config.track(target, for: key) }
        endStarted()
    }

    func place(_ bundleID: String, in behavior: Behavior, before target: String? = nil) {
        guard bundleID != Bundle.main.bundleIdentifier, AppInfo(bundleID: bundleID) != nil else { return }
        update { config.place(bundleID, in: behavior, before: target) }
        onPlaced(behavior, config.bundleIDs(in: behavior), bundleID)
    }

    func remove(_ bundleID: String) {
        update { config.remove(bundleID) }
        starting.end(bundleID)
    }

    /// Waits for the window of each tracked program that is running now.
    private func endStarted() {
        for key in starting.keys {
            if let target = config.target(of: key), !AppKey.running(target).isEmpty {
                starting.endWhenShown(key, program: target)
            }
        }
    }

    func adoptMenuBarOrder() {
        var adopted = config
        menuBarOrders().forEach { adopted.adoptOrder($0) }
        guard adopted != config else { return }
        config = adopted
        store.save(config)
    }

    private func update(_ change: () -> Void) {
        adoptMenuBarOrder()
        let before = config
        change()
        if config != before { store.save(config) }
        onChange()
    }
}
