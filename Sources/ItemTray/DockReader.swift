import AppKit
import ApplicationServices
import ItemTrayCore

/// Reads application entries and their badges from the Dock through the Accessibility API.
enum DockReader {
    /// Nil when the Dock cannot be read: no permission, or the Dock is restarting.
    static func read() -> [DockEntry]? {
        guard AXIsProcessTrusted(),
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        else { return nil }
        let lists = children(AXUIElementCreateApplication(dock.processIdentifier))
        guard !lists.isEmpty else { return nil }
        return lists.flatMap(children).compactMap(entry)
    }

    private static func entry(_ item: AXUIElement) -> DockEntry? {
        guard value(item, kAXSubroleAttribute) as? String == "AXApplicationDockItem",
              let url = value(item, kAXURLAttribute) as? URL
        else { return nil }
        return DockEntry(path: url.path, badge: value(item, "AXStatusLabel") as? String)
    }

    private static func children(_ element: AXUIElement) -> [AXUIElement] {
        value(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    private static func value(_ element: AXUIElement, _ name: String) -> AnyObject? {
        var result: AnyObject?
        return AXUIElementCopyAttributeValue(element, name as CFString, &result) == .success ? result : nil
    }
}
