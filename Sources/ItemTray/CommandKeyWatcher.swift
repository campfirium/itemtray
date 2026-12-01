import AppKit

/// Reports when the user is about to Command-drag in the menu bar: Command alone with the
/// pointer there. The report ends once Command and the mouse button are both up.
final class CommandKeyWatcher {
    var onChange: (_ isActive: Bool) -> Void = { _ in }
    /// True while events must not be read, as during a synthesized drag.
    var isSuppressed: () -> Bool = { false }

    private var monitors: [Any] = []
    private var movement: [Any] = []
    private var ending: DispatchWorkItem?
    private var isActive = false

    func start() {
        monitors = monitor(.flagsChanged)
    }

    /// Reads the keyboard and pointer as they are now.
    func update() {
        guard !isSuppressed() else { return }
        let keys = NSEvent.modifierFlags.intersection([.command, .shift, .option, .control])
        track(keys.contains(.command))
        if keys == .command, isInMenuBar(NSEvent.mouseLocation) {
            ending?.cancel()
            ending = nil
            guard !isActive else { return }
            isActive = true
            onChange(true)
        } else if isActive, !keys.contains(.command), ending == nil {
            endSoon()
        }
    }

    /// Pointer movement matters only while Command is down.
    private func track(_ isCommandDown: Bool) {
        if isCommandDown, movement.isEmpty {
            movement = monitor(.mouseMoved)
        } else if !isCommandDown {
            movement.forEach(NSEvent.removeMonitor)
            movement = []
        }
    }

    /// Global monitors miss this app's own events, so each one needs a local twin.
    private func monitor(_ mask: NSEvent.EventTypeMask) -> [Any] {
        let global = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] _ in self?.update() }
        let local = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            self?.update()
            return event
        }
        return [global, local].compactMap { $0 }
    }

    private func endSoon() {
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            ending = nil
            // A drag can outlast the key; wait for the button too.
            guard NSEvent.pressedMouseButtons == 0 else { return endSoon() }
            isActive = false
            onChange(false)
        }
        ending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    private func isInMenuBar(_ point: NSPoint) -> Bool {
        NSScreen.screens.contains { screen in
            let height = max(screen.frame.maxY - screen.visibleFrame.maxY, NSStatusBar.system.thickness)
            return point.x >= screen.frame.minX && point.x <= screen.frame.maxX
                && point.y >= screen.frame.maxY - height && point.y <= screen.frame.maxY
        }
    }
}
