import Foundation

/// Launchers that were opened and whose program has not appeared yet. Each one is given up
/// after a while, since a failed start cannot be told apart from a slow one.
final class StartingApps {
    var onChange: () -> Void = {}
    private var timeouts: [String: DispatchWorkItem] = [:]
    private static let limit: TimeInterval = 180

    var keys: Set<String> { Set(timeouts.keys) }

    func begin(_ key: String) {
        guard timeouts[key] == nil else { return }
        let work = DispatchWorkItem { [weak self] in self?.end(key) }
        timeouts[key] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.limit, execute: work)
        onChange()
    }

    func end(_ key: String) {
        guard let work = timeouts.removeValue(forKey: key) else { return }
        work.cancel()
        onChange()
    }
}
