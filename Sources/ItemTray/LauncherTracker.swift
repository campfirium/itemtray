import AppKit
import ItemTrayCore

/// Learns what a launcher starts: after the launcher itself launches, the first program
/// that can be its own is taken. Waits as long as needed, since a launcher may build first.
final class LauncherTracker {
    var config: () -> TrayConfig = { TrayConfig() }
    var onFound: (_ target: String, _ launcher: String) -> Void = { _, _ in }
    private var waiting: Set<String> = []

    /// A tracked program may have moved while ItemTray was not running.
    func followRunning() {
        NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.forEach(followMoved)
    }

    /// Takes over the new path of a tracked program whose old one is not running.
    private func followMoved(_ app: NSRunningApplication) {
        guard let key = candidate(app) else { return }
        let config = config()
        for entry in config.entries {
            guard let target = config.target(of: entry.bundleID), Launcher.isMoved(target: target, to: key),
                  AppKey.running(target).isEmpty else { continue }
            return found(key, for: entry.bundleID)
        }
    }

    func launched(_ app: NSRunningApplication) {
        if app.activationPolicy == .regular { followMoved(app) }
        guard let key = AppKey.of(app) else { return }
        let config = config()
        if Launcher.isLauncher(key: key), config.contains(key) {
            guard config.target(of: key) == nil else { return }
            waiting.insert(key)
            // The program may be running already; only its name can tell then.
            for other in NSWorkspace.shared.runningApplications where other.activationPolicy == .regular {
                guard let target = candidate(other), Launcher.isSimilar(name(other), name(of: key))
                else { continue }
                return found(target, for: key)
            }
            return
        }
        guard app.activationPolicy == .regular, let target = candidate(app) else { return }
        let match = waiting.first { launcher in
            config.target(of: launcher) == nil && Launcher.canTrack(
                name: name(app), hasIdentifier: app.bundleIdentifier != nil, launcherName: name(of: launcher))
        }
        if let match { found(target, for: match) }
    }

    /// Apps already in a row, and ItemTray itself, are not what a launcher starts.
    private func candidate(_ app: NSRunningApplication) -> String? {
        guard app != NSRunningApplication.current, let key = AppKey.of(app), !config().contains(key)
        else { return nil }
        return key
    }

    private func found(_ target: String, for launcher: String) {
        waiting.remove(launcher)
        onFound(target, launcher)
    }

    private func name(_ app: NSRunningApplication) -> String {
        app.localizedName ?? ""
    }

    private func name(of launcher: String) -> String {
        URL(fileURLWithPath: launcher).deletingPathExtension().lastPathComponent
    }
}
