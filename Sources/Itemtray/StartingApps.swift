import AppKit
import ItemtrayCore

/// Launchers that were opened and whose program has no window yet. Each one is given up
/// after a while, since a failed start cannot be told apart from a slow one.
final class StartingApps {
    var onChange: () -> Void = {}
    private var timeouts: [String: DispatchWorkItem] = [:]
    private var watches: [String: Timer] = [:]
    private static let limit: TimeInterval = 180
    /// A running program may never show a window, so the wait for one is short.
    private static let windowLimit: TimeInterval = 15

    var keys: Set<String> { Set(timeouts.keys) }

    func begin(_ key: String) {
        guard timeouts[key] == nil else { return }
        let work = DispatchWorkItem { [weak self] in self?.end(key) }
        timeouts[key] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.limit, execute: work)
        onChange()
    }

    /// The program is running; it has started once a window of it is on screen. No notification
    /// covers that for every program, so the window list is read until then.
    func endWhenShown(_ key: String, program: String) {
        guard timeouts[key] != nil, watches[key] == nil else { return }
        let deadline = Date(timeIntervalSinceNow: Self.windowLimit)
        watches[key] = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            let pids = Set(AppKey.running(program).map(\.processIdentifier))
            let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            if Date() > deadline || AppWindows.contain(list as? [[String: Any]] ?? [], ownedBy: pids) {
                self?.end(key)
            }
        }
    }

    func end(_ key: String) {
        guard let work = timeouts.removeValue(forKey: key) else { return }
        work.cancel()
        watches.removeValue(forKey: key)?.invalidate()
        onChange()
    }
}
