import Foundation

/// The apps the user put in the tray, by bundle identifier, in the order they were added.
public struct TrayAppList {
    private static let key = "trayApps"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public var bundleIDs: [String] {
        defaults.stringArray(forKey: Self.key) ?? []
    }

    /// Returns false when the app is already listed.
    @discardableResult
    public func add(_ bundleID: String) -> Bool {
        guard !bundleIDs.contains(bundleID) else { return false }
        defaults.set(bundleIDs + [bundleID], forKey: Self.key)
        return true
    }

    public func remove(_ bundleID: String) {
        defaults.set(bundleIDs.filter { $0 != bundleID }, forKey: Self.key)
    }
}
