import AppKit
import SwiftUI

final class SettingsWindow {
    private let model: TrayModel
    private let addApp: () -> Void
    private var window: NSWindow?
    /// True when the window comes to the front, false when it closes or the user leaves the app.
    var onFrontChange: (Bool) -> Void = { _ in }

    init(model: TrayModel, addApp: @escaping () -> Void) {
        self.model = model
        self.addApp = addApp
    }

    var isOpen: Bool { window?.isVisible == true }

    func show() {
        let window = self.window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        onFrontChange(true)
    }

    private func makeWindow() -> NSWindow {
        let view = SettingsView(model: model, addApp: addApp, loginItem: LoginItem())
        let content = NSHostingController(rootView: view)
        // The window follows the content as rows gain and lose lines.
        content.sizingOptions = [.preferredContentSize]
        let window = NSWindow(contentViewController: content)
        window.title = "Itemtray Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        observe(NSWindow.willCloseNotification, of: window, isFront: false)
        observe(NSWindow.didBecomeKeyNotification, of: window, isFront: true)
        // Another app coming forward covers the window without closing it.
        observe(NSApplication.didResignActiveNotification, of: NSApp, isFront: false)
        return window
    }

    private func observe(_ name: Notification.Name, of object: Any, isFront: Bool) {
        NotificationCenter.default.addObserver(forName: name, object: object, queue: .main) {
            [weak self] _ in self?.onFrontChange(isFront)
        }
    }
}
