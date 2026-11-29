import AppKit

/// The chevron and the divider left of it. Collapsing widens the divider so that
/// everything further left is pushed off the screen.
final class CollapseBar: NSObject {
    var menu: () -> NSMenu = { NSMenu() }
    private static let collapsedKey = "collapsed"

    // The chevron is created first so the divider starts to its left.
    private let chevron = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let divider = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var isCollapsed = false

    override init() {
        super.init()
        chevron.autosaveName = "itemtray"
        chevron.isVisible = true
        chevron.button?.target = self
        chevron.button?.action = #selector(clicked)
        chevron.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        divider.autosaveName = "divider"
        divider.isVisible = true
        apply()
        NotificationCenter.default.addObserver(
            self, selector: #selector(apply),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    /// Distance from the right screen edge at which a new item lands right of the chevron.
    /// Nil until the chevron has been laid out.
    var positionRightOfChevron: Double? {
        guard let window = chevron.button?.window, let screen = window.screen else { return nil }
        return max(Double(screen.frame.maxX - window.frame.maxX) - 1, 0)
    }

    /// Restores the state of the last run, once the items have their positions.
    func restore() {
        if UserDefaults.standard.bool(forKey: Self.collapsedKey) { setCollapsed(true) }
    }

    private func setCollapsed(_ collapsed: Bool) {
        // With the chevron left of the divider, collapsing would push away the way back.
        isCollapsed = collapsed && chevronIsRightOfDivider
        UserDefaults.standard.set(isCollapsed, forKey: Self.collapsedKey)
        apply()
    }

    private var chevronIsRightOfDivider: Bool {
        guard let own = chevron.button?.window, let other = divider.button?.window else { return false }
        return own.frame.minX > other.frame.minX
    }

    @objc private func apply() {
        // Measured on macOS 27: the item is 16 pt wider than requested, and one wider
        // than half the screen disappears without hiding anything.
        let narrowest = NSScreen.screens.map(\.frame.width).min() ?? 1440
        divider.length = isCollapsed ? (narrowest / 2).rounded(.down) - 16 : NSStatusItem.variableLength
        divider.button?.title = isCollapsed ? "" : "｜"
        chevron.button?.image = NSImage(systemSymbolName: isCollapsed ? "chevron.left" : "chevron.right",
                                        accessibilityDescription: "Itemtray")
    }

    /// Left click collapses or expands; right click opens the menu.
    @objc private func clicked() {
        let event = NSApp.currentEvent
        guard event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true else {
            return setCollapsed(!isCollapsed)
        }
        chevron.menu = menu()
        chevron.button?.performClick(nil)
        chevron.menu = nil
    }
}
