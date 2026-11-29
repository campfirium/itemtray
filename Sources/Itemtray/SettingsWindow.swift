import AppKit
import SwiftUI

final class SettingsWindow {
    private let model: TrayModel
    private let addApp: () -> Void
    private var window: NSWindow?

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
    }

    private func makeWindow() -> NSWindow {
        let view = SettingsView(model: model, addApp: addApp, loginItem: LoginItem())
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = "Itemtray Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
