import AppKit
import ItemtrayCore

/// Name, icon and path of an installed app. Nil for apps that cannot be found.
struct AppInfo {
    let bundleID: String
    let url: URL

    init?(bundleID: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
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
