import AppKit
import ItemTrayCore

/// Reads Dock badges once a second off the main thread and reports changes only.
/// Pauses while the screens sleep or another user session is active.
final class BadgePoller {
    /// Badge text by normalized bundle path; nil when the Dock cannot be read.
    var onChange: (([String: String]?) -> Void)?

    private let queue = DispatchQueue(label: "com.campfirium.itemtray.badges", qos: .utility)
    private var timer: DispatchSourceTimer?
    private var last: [String: String]??

    func start() {
        observe(NSWorkspace.screensDidSleepNotification, #selector(pause))
        observe(NSWorkspace.willSleepNotification, #selector(pause))
        observe(NSWorkspace.sessionDidResignActiveNotification, #selector(pause))
        observe(NSWorkspace.screensDidWakeNotification, #selector(resume))
        observe(NSWorkspace.didWakeNotification, #selector(resume))
        observe(NSWorkspace.sessionDidBecomeActiveNotification, #selector(resume))
        resume()
    }

    private func observe(_ name: Notification.Name, _ action: Selector) {
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: action, name: name, object: nil)
    }

    @objc private func resume() {
        guard timer == nil else { return }
        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(deadline: .now(), repeating: .seconds(1), leeway: .milliseconds(200))
        source.setEventHandler { [weak self] in self?.poll() }
        source.resume()
        timer = source
    }

    @objc private func pause() {
        timer?.cancel()
        timer = nil
    }

    private func poll() {
        let badges = DockReader.read().map(DockBadges.byPath)
        if let last, last == badges { return }
        last = .some(badges)
        DispatchQueue.main.async { [weak self] in self?.onChange?(badges) }
    }
}
