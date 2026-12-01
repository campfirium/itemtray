import AppKit
import ItemTrayCore
import Sparkle

/// Sparkle, behind the footer's two controls.
final class Updater: NSObject, ObservableObject, SPUStandardUserDriverDelegate {
    static let shared = Updater()

    /// Nil in builds packaged without a feed and key, which cannot update themselves.
    private var controller: SPUStandardUpdaterController?

    var isAvailable: Bool { controller != nil }

    var choice: UpdateChoice {
        get {
            guard let updater = controller?.updater else { return .off }
            return UpdateChoice(checks: updater.automaticallyChecksForUpdates,
                                installs: updater.automaticallyDownloadsUpdates)
        }
        set {
            guard let updater = controller?.updater else { return }
            objectWillChange.send()
            updater.automaticallyChecksForUpdates = newValue.checks
            updater.automaticallyDownloadsUpdates = newValue.installs
        }
    }

    func start() {
        let isConfigured = ["SUFeedURL", "SUPublicEDKey"].allSatisfy {
            Bundle.main.object(forInfoDictionaryKey: $0) != nil
        }
        guard isConfigured, controller == nil else { return }
        controller = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: nil, userDriverDelegate: self)
    }

    func check() {
        NSApp.activate(ignoringOtherApps: true)
        controller?.checkForUpdates(nil)
    }

    var supportsGentleScheduledUpdateReminders: Bool { true }

    /// A menu bar app has no Dock icon, so a scheduled alert would open behind other windows.
    func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
    ) {
        if handleShowingUpdate { NSApp.activate(ignoringOtherApps: true) }
    }
}
