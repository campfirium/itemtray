import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let tray = TrayController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let isTrusted = AXIsProcessTrustedWithOptions(prompt)
        tray.start()
        Updater.shared.start()
        // The system prompt is easy to dismiss, so settings keeps saying what is missing.
        if !isTrusted { tray.showSettings() }
    }

    /// Opening the app again is another way into settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        tray.showSettings()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        tray.stop()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
