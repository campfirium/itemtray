import Foundation

/// One application entry read from the Dock.
public struct DockEntry: Equatable {
    public let path: String
    public let badge: String?

    public init(path: String, badge: String?) {
        self.path = path
        self.badge = badge
    }
}

public enum DockBadges {
    /// Badge text per bundle path. Paths are compared without symlinks or trailing slashes.
    public static func byPath(_ entries: [DockEntry]) -> [String: String] {
        var badges: [String: String] = [:]
        for entry in entries {
            guard let badge = entry.badge, !badge.isEmpty else { continue }
            badges[normalize(entry.path)] = badge
        }
        return badges
    }

    public static func normalize(_ path: String) -> String {
        URL(fileURLWithPath: path).resolvingSymlinksInPath().standardizedFileURL.path
    }
}
