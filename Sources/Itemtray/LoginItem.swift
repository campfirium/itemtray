import AppKit
import ServiceManagement

final class LoginItem: ObservableObject {
    @Published private(set) var isEnabled = SMAppService.mainApp.status == .enabled

    func set(_ enabled: Bool) {
        do {
            try enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
        } catch {
            NSAlert(error: error).runModal()
        }
        isEnabled = SMAppService.mainApp.status == .enabled
    }
}
