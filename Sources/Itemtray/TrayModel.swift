import AppKit
import ItemtrayCore

/// The state behind the menu bar and the settings window.
final class TrayModel: ObservableObject {
    @Published private(set) var config: TrayConfig
    @Published private(set) var running: [String] = []
    /// Badge text by normalized bundle path; nil while the Dock cannot be read.
    @Published private(set) var badges: [String: String]?

    /// Reads the order the user arranged in the menu bar, so a change does not undo it.
    var menuBarOrder: () -> [String]? = { nil }
    var onChange: () -> Void = {}

    private let store = TrayConfigStore(defaults: .standard)
    private let poller = BadgePoller()
    private let runningApps = RunningApps()

    init() {
        config = store.load()
    }

    func start() {
        runningApps.onChange = { [weak self] in
            guard let self else { return }
            self.update { self.running = self.runningApps.bundleIDs }
        }
        runningApps.start()
        poller.onChange = { [weak self] badges in self?.update { self?.badges = badges } }
        poller.start()
        onChange()
    }

    func badge(for app: AppInfo) -> String? {
        badges?[app.path]
    }

    var badgedIDs: Set<String> {
        Set(config.entries.map(\.bundleID).filter { id in
            AppInfo(bundleID: id).flatMap(badge) != nil
        })
    }

    func place(_ bundleID: String, in behavior: Behavior, before target: String? = nil) {
        guard bundleID != Bundle.main.bundleIdentifier, AppInfo(bundleID: bundleID) != nil else { return }
        update { config.place(bundleID, in: behavior, before: target) }
    }

    func remove(_ bundleID: String) {
        update { config.remove(bundleID) }
    }

    func adoptMenuBarOrder() {
        guard let order = menuBarOrder() else { return }
        var adopted = config
        adopted.adoptOrder(order)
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
