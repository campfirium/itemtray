import AppKit
import ItemtrayCore
import UniformTypeIdentifiers

/// Owns the menu bar items and the settings window.
final class TrayController: NSObject {
    private let model = TrayModel()
    private var bar: CollapseBar?
    private let commandKey = CommandKeyWatcher()
    private let shown = AppItems(group: "shown")
    /// Hidden-row apps. Created after the divider, so they start inside the collapsed area.
    private let hidden = AppItems(group: "hidden")
    private lazy var placer = ItemPlacer(items: shown) { [weak self] in self?.bar }
    private lazy var actions = AppActions(model: model) { [weak self] in self?.showSettings() }
    private lazy var settings = SettingsWindow(model: model) { [weak self] in self?.addApp() }

    func start() {
        for items in [shown, hidden] {
            items.onClick = { [weak self] in self?.actions.click($0) }
            items.menu = { [weak self] in self?.actions.menu(for: $0) ?? NSMenu() }
        }
        model.menuBarOrders = { [weak self] in
            guard let self, !placer.isBusy else { return [] }
            return [shown, hidden].compactMap { $0.visibleOrder() }
        }
        // The synthesized drag can push the settings window away; bring it back.
        placer.willDrag = { [weak self] in
            let wasOpen = self?.settings.isOpen == true
            return {
                if wasOpen { self?.settings.show() }
                // Command may have gone down during the drag.
                DispatchQueue.main.async { self?.commandKey.update() }
            }
        }
        watchCommandKey()
        // Hidden-row items are off screen while collapsed, so only shown rows are reordered.
        model.onPlaced = { [weak self] behavior, order, id in
            if behavior != .hidden { self?.placer.reorder(order, moved: id) }
        }
        model.start()
        model.onChange = { [weak self] in self?.render() }
        render()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.bar?.restore() }
    }

    /// Expands while the user is Command-dragging in the menu bar.
    private func watchCommandKey() {
        commandKey.isSuppressed = { [weak self] in self?.placer.isMoving == true }
        commandKey.onChange = { [weak self] isActive in
            if isActive {
                self?.bar?.suspendCollapse(for: .command)
            } else {
                self?.bar?.resumeCollapse(for: .command)
            }
        }
        commandKey.start()
    }

    func stop() {
        model.adoptMenuBarOrder()
    }

    func showSettings() {
        model.adoptMenuBarOrder()
        settings.show()
    }

    private func render() {
        let order = model.config.menuBarOrder(running: model.runningKeys, badged: model.badgedIDs)
        let rows: [Behavior] = [.whenBadged, .whenRunning, .always]
        shown.show(apps(order), members: Set(rows.flatMap { model.config.bundleIDs(in: $0) }))
        // Creation order decides the first placement: shown apps, chevron and divider, hidden.
        if bar == nil { bar = makeBar() }
        let tucked = model.config.bundleIDs(in: .hidden)
        hidden.show(apps(tucked), members: Set(tucked))
        for items in [shown, hidden] { items.blink(model.starting.keys) }
        if !shown.appeared.isEmpty { placer.schedule() }
    }

    private func makeBar() -> CollapseBar {
        let bar = CollapseBar()
        bar.openSettings = { [weak self] in self?.showSettings() }
        return bar
    }

    private func apps(_ bundleIDs: [String]) -> [(app: AppInfo, badge: String?)] {
        bundleIDs.compactMap { id in AppInfo(bundleID: id).map { ($0, model.badge(for: id)) } }
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        NSApp.activate()
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            let id = AppKey.of(url)
            guard !model.config.contains(id) else { continue }
            model.place(id, in: .always)
        }
    }
}
