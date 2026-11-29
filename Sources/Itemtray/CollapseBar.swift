import AppKit

/// "┊ ›": the divider, drawn as a faint dashed line, and the button. Collapsing widens
/// the divider so that everything left of the line is pushed off the screen.
final class CollapseBar: NSObject {
    var openSettings: () -> Void = {}
    private static let collapsedKey = "collapsed"
    private static let mark: NSImage = {
        let image = NSImage(size: NSSize(width: 4, height: 16), flipped: false) { rect in
            let line = NSBezierPath()
            line.move(to: NSPoint(x: rect.midX, y: 1))
            line.line(to: NSPoint(x: rect.midX, y: rect.maxY - 1))
            line.lineWidth = 1.5
            line.setLineDash([2.5, 3], count: 2, phase: 0)
            NSColor.black.withAlphaComponent(0.5).setStroke()
            line.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Itemtray boundary"
        return image
    }()

    // The chevron is created first so the divider starts to its left.
    private let chevron = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let divider = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var isCollapsed = false
    // One item cannot be wider than half the screen, so a second one backs up the divider:
    // together they never fit, whatever room the front app's menus leave.
    private var spare: NSStatusItem?
    private var isHeldOpen = false

    override init() {
        super.init()
        chevron.autosaveName = "itemtray"
        chevron.isVisible = true
        listen(to: chevron)
        divider.autosaveName = "divider"
        divider.isVisible = true
        listen(to: divider)
        // Created after the divider, so that on first use it starts left of it.
        let spare = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        spare.autosaveName = "spare"
        spare.isVisible = true
        self.spare = spare
        apply()
        NotificationCenter.default.addObserver(
            self, selector: #selector(apply),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    var buttonWindow: NSWindow? { chevron.button?.window }

    private func listen(to item: NSStatusItem) {
        item.button?.target = self
        item.button?.action = #selector(clicked(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    /// Expands for a moment without changing the remembered state; true when it did.
    @discardableResult
    func suspendCollapse() -> Bool {
        guard isCollapsed else { return false }
        isCollapsed = false
        apply()
        return true
    }

    func resumeCollapse() {
        if !isHeldOpen, UserDefaults.standard.bool(forKey: Self.collapsedKey) { setCollapsed(true) }
    }

    /// Stays expanded while settings are in front, so everything can be seen and arranged.
    func holdOpen(_ hold: Bool) {
        isHeldOpen = hold
        if hold { suspendCollapse() } else { resumeCollapse() }
    }

    /// Restores the state of the last run, once the items have their positions.
    func restore() {
        resumeCollapse()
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
        // Length 0 keeps the spare's place and takes only the system's item spacing.
        let wide = (narrowest / 2).rounded(.down) - 16
        divider.button?.image = isCollapsed ? nil : Self.mark
        divider.length = isCollapsed ? wide : NSStatusItem.variableLength
        spare?.length = isCollapsed ? wide : 0
        chevron.button?.image = NSImage(systemSymbolName: isCollapsed ? "chevron.left" : "chevron.right",
                                        accessibilityDescription: "Itemtray")
    }

    /// Left click collapses or expands; right click opens the settings.
    @objc private func clicked(_ button: NSStatusBarButton) {
        // The widened line is empty space; clicking it does nothing.
        if isCollapsed, button === divider.button { return }
        let event = NSApp.currentEvent
        guard event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true else {
            return setCollapsed(!isCollapsed)
        }
        openSettings()
    }
}
