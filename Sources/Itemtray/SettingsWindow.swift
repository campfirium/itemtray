import AppKit
import SwiftUI

final class SettingsWindow {
    private let model: TrayModel
    private let others: OtherIcons
    private let addApp: () -> Void
    private var window: NSWindow?

    init(model: TrayModel, others: OtherIcons, addApp: @escaping () -> Void) {
        self.model = model
        self.others = others
        self.addApp = addApp
    }

    var isOpen: Bool { window?.isVisible == true }

    func show() {
        let window = self.window ?? makeWindow()
        self.window = window
        // The cooperative activate() is refused for a click on a status item, which leaves
        // the window under the app in front.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    private func makeWindow() -> NSWindow {
        let view = SettingsView(model: model, others: others, addApp: addApp, loginItem: LoginItem())
        let content = NSHostingController(rootView: view)
        // The window follows the content as rows gain and lose lines.
        content.sizingOptions = [.preferredContentSize]
        let window = NSWindow(contentViewController: content)
        window.title = "Itemtray Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        // Take the content's size first, so that centering uses the real height.
        window.setContentSize(content.view.fittingSize)
        window.center()
        return window
    }
}
