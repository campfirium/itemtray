import AppKit
import ItemtrayCore

/// How an app is known: by bundle identifier, or by path when it has none.
enum AppKey {
    static func of(_ url: URL) -> String {
        Bundle(url: url)?.bundleIdentifier ?? DockBadges.normalize(url.path)
    }

    static func of(_ app: NSRunningApplication) -> String? {
        app.bundleIdentifier ?? (app.bundleURL ?? app.executableURL).map { DockBadges.normalize($0.path) }
    }

    static func running(_ key: String) -> [NSRunningApplication] {
        NSWorkspace.shared.runningApplications.filter { of($0) == key }
    }
}

/// Name, icon and path of an app. Nil for apps that cannot be found.
struct AppInfo {
    let bundleID: String
    let url: URL

    init?(bundleID: String) {
        let file = bundleID.hasPrefix("/") && FileManager.default.fileExists(atPath: bundleID)
        guard let url = file ? URL(fileURLWithPath: bundleID)
            : NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        self.bundleID = bundleID
        self.url = url
    }

    var name: String { FileManager.default.displayName(atPath: url.path) }
    var path: String { DockBadges.normalize(url.path) }

    func icon(size: CGFloat) -> NSImage {
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: size, height: size)
        return icon
    }
}
