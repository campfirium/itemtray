import Foundation

public struct TrayConfigStore {
    private static let key = "entries"
    /// The first increment stored bare bundle IDs.
    private static let oldKey = "trayApps"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> TrayConfig {
        if let data = defaults.data(forKey: Self.key),
           let entries = try? JSONDecoder().decode([TrayEntry].self, from: data) {
            return TrayConfig(entries: entries)
        }
        let old = defaults.stringArray(forKey: Self.oldKey) ?? []
        return TrayConfig(entries: old.map { TrayEntry(bundleID: $0, behavior: .always) })
    }

    public func save(_ config: TrayConfig) {
        guard let data = try? JSONEncoder().encode(config.entries) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
