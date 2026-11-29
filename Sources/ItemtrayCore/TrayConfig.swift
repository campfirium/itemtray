import Foundation

/// When an app's icon is in the menu bar. Case order is the row order in settings.
public enum Behavior: String, Codable, CaseIterable {
    case always
    case hidden
    case whenRunning
    case whenBadged
}

public struct TrayEntry: Codable, Equatable {
    public let bundleID: String
    public var behavior: Behavior

    public init(bundleID: String, behavior: Behavior) {
        self.bundleID = bundleID
        self.behavior = behavior
    }
}

/// The chosen apps. Apps of one behavior appear in the order they have in `entries`.
public struct TrayConfig: Equatable {
    public private(set) var entries: [TrayEntry]

    public init(entries: [TrayEntry] = []) {
        self.entries = entries
    }

    public func bundleIDs(in behavior: Behavior) -> [String] {
        entries.filter { $0.behavior == behavior }.map(\.bundleID)
    }

    public func contains(_ bundleID: String) -> Bool {
        entries.contains { $0.bundleID == bundleID }
    }

    /// Adds or moves an app into a row, before `target` or at the end of the row.
    public mutating func place(_ bundleID: String, in behavior: Behavior, before target: String? = nil) {
        guard bundleID != target else { return }
        remove(bundleID)
        let entry = TrayEntry(bundleID: bundleID, behavior: behavior)
        let index = entries.firstIndex { $0.bundleID == target && $0.behavior == behavior }
        entries.insert(entry, at: index ?? entries.endIndex)
    }

    public mutating func remove(_ bundleID: String) {
        entries.removeAll { $0.bundleID == bundleID }
    }

    /// Takes over the order seen in the menu bar. Within each row the visible apps are
    /// rearranged among their own places; apps not visible stay where they are.
    public mutating func adoptOrder(_ visible: [String]) {
        for behavior in Behavior.allCases {
            let places = entries.indices.filter {
                entries[$0].behavior == behavior && visible.contains(entries[$0].bundleID)
            }
            let ordered = visible.compactMap { id in places.first { entries[$0].bundleID == id } }
                .map { entries[$0] }
            for (place, entry) in zip(places, ordered) {
                entries[place] = entry
            }
        }
    }

    /// Bundle IDs to show in the menu bar, left to right. Hidden apps join at the left
    /// only while expanded.
    public func menuBarOrder(running: Set<String>, badged: Set<String>,
                             showingHidden: Bool = false) -> [String] {
        (showingHidden ? bundleIDs(in: .hidden) : [])
            + bundleIDs(in: .whenBadged).filter(badged.contains)
            + bundleIDs(in: .whenRunning).filter(running.contains)
            + bundleIDs(in: .always)
    }
}
