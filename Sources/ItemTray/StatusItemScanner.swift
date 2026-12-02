import AppKit

/// Another app's status item, as Accessibility reports it. Coordinates are Quartz ones.
struct ForeignItem {
    let key: String
    let name: String
    let pid: pid_t
    let frame: CGRect
}

/// Reads other apps' status items. Items in the collapsed area are not reported, so a
/// result is complete only while the bar is expanded.
enum StatusItemScanner {
    private static let queue = DispatchQueue(label: "com.campfirium.itemtray.scan", qos: .userInitiated)
    private static let systemServer = "com.apple.systemuiserver"

    static func scan(completion: @escaping ([ForeignItem]) -> Void) {
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.processIdentifier != getpid() && $0.bundleIdentifier != Bundle.main.bundleIdentifier
                && !isSystemAgent($0)
        }
        queue.async {
            var found: [ForeignItem] = []
            let lock = NSLock()
            DispatchQueue.concurrentPerform(iterations: apps.count) { index in
                guard let item = item(of: apps[index]) else { return }
                lock.lock()
                found.append(item)
                lock.unlock()
            }
            let sorted = found.sorted { $0.frame.minX < $1.frame.minX }
            DispatchQueue.main.async { completion(sorted) }
        }
    }

    /// System agents (Control Center, input menu, ...) live under /System/Library and have no
    /// readable name or icon. The one exception is SystemUIServer, which hosts Time Machine.
    private static func isSystemAgent(_ app: NSRunningApplication) -> Bool {
        app.bundleIdentifier != systemServer
            && app.bundleURL?.path.hasPrefix("/System/Library/") == true
    }

    /// An app's first item; apps with several are rare.
    private static func item(of app: NSRunningApplication) -> ForeignItem? {
        guard let id = app.bundleIdentifier else { return nil }
        let root = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(root, 0.3)
        guard let extras = value(root, "AXExtrasMenuBar"),
              let children = value(extras as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement],
              let first = children.first, let frame = frame(of: first)
        else { return nil }
        if id != systemServer {
            return ForeignItem(key: id, name: app.localizedName ?? id, pid: app.processIdentifier, frame: frame)
        }
        // System items carry no text; one can be named only when it is the only one.
        guard children.count == 1, isOnlyTimeMachine else { return nil }
        return ForeignItem(key: "timemachine", name: "Time Machine", pid: app.processIdentifier, frame: frame)
    }

    private static var isOnlyTimeMachine: Bool {
        let extras = UserDefaults(suiteName: systemServer)?.stringArray(forKey: "menuExtras") ?? []
        return extras.count == 1 && extras[0].hasSuffix("TimeMachine.menu")
    }

    private static func frame(of element: AXUIElement) -> CGRect? {
        var point = CGPoint.zero
        var size = CGSize.zero
        guard let position = value(element, kAXPositionAttribute), let extent = value(element, kAXSizeAttribute)
        else { return nil }
        AXValueGetValue(position as! AXValue, .cgPoint, &point)
        AXValueGetValue(extent as! AXValue, .cgSize, &size)
        return size.width > 0 ? CGRect(origin: point, size: size) : nil
    }

    private static func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var result: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &result)
        return result
    }
}
