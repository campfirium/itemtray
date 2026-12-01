import AppKit

/// Moves a status item the way the user would, with a synthesized Command-drag. Needs the
/// Accessibility permission. Points use Quartz coordinates (origin top left).
enum CommandDrag {
    private static let queue = DispatchQueue(label: "com.campfirium.itemtray.drag", qos: .userInitiated)

    /// True while the user holds a mouse button or a modifier; a drag then would clash.
    static var userIsBusy: Bool {
        let flags = CGEventSource.flagsState(.combinedSessionState)
        return CGEventSource.buttonState(.combinedSessionState, button: .left)
            || CGEventSource.buttonState(.combinedSessionState, button: .right)
            || !flags.intersection([.maskCommand, .maskShift, .maskControl, .maskAlternate]).isEmpty
    }

    static func point(x: CGFloat, of window: NSWindow) -> CGPoint {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return CGPoint(x: x, y: primaryHeight - window.frame.midY)
    }

    /// Drags from `start` to `end`, then puts the pointer back. Does nothing unless `start`
    /// holds an item of `owner`. Calls `completion` on main with whether it dragged.
    static func perform(from start: CGPoint, to end: CGPoint, owner: pid_t = getpid(),
                        completion: @escaping (Bool) -> Void) {
        let pointer = CGEvent(source: nil)?.location
        // Off the main thread: asking about our own items needs the main thread to answer.
        queue.async {
            guard isItem(of: owner, at: start) else { return DispatchQueue.main.async { completion(false) } }
            post(.mouseMoved, at: start)
            post(.leftMouseDown, at: start)
            for step in 1...8 {
                let part = CGFloat(step) / 8
                post(.leftMouseDragged, at: CGPoint(x: start.x + (end.x - start.x) * part, y: end.y))
            }
            post(.leftMouseUp, at: end)
            releaseCommand()
            if let pointer { CGWarpMouseCursorPosition(pointer) }
            DispatchQueue.main.async { completion(true) }
        }
    }

    /// A stale position would otherwise make the drag grab somebody else's icon.
    private static func isItem(of expected: pid_t, at point: CGPoint) -> Bool {
        var element: AXUIElement?
        var owner: pid_t = 0
        let found = AXUIElementCopyElementAtPosition(
            AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &element)
        if found == .success, let element { AXUIElementGetPid(element, &owner) }
        return owner == expected
    }

    /// Without a key up the system keeps reporting Command as held after the drag.
    private static func releaseCommand() {
        let event = CGEvent(keyboardEventSource: CGEventSource(stateID: .hidSystemState),
                            virtualKey: 55, keyDown: false)
        event?.flags = []
        event?.post(tap: .cghidEventTap)
        usleep(20_000)
    }

    private static func post(_ type: CGEventType, at point: CGPoint) {
        let event = CGEvent(mouseEventSource: CGEventSource(stateID: .hidSystemState),
                            mouseType: type, mouseCursorPosition: point, mouseButton: .left)
        event?.flags = type == .mouseMoved ? [] : .maskCommand
        event?.post(tap: .cghidEventTap)
        usleep(20_000)
    }
}
