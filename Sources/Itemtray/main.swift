import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let tray = TrayController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(prompt)
        tray.start()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
