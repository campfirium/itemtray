import AppKit
import SwiftUI

final class SettingsWindow {
    private let model: TrayModel
    private let addApp: () -> Void
    private var window: NSWindow?
    var onVisibilityChange: (Bool) -> Void = { _ in }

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
        onVisibilityChange(true)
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
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { [weak self] _ in self?.onVisibilityChange(false) }
        return window
    }
}
