import AppKit
import ItemtrayCore
import UniformTypeIdentifiers

/// Owns the menu bar items and the settings window.
final class TrayController: NSObject {
    private let model = TrayModel()
    private var bar: CollapseBar?
    private let commandKey = CommandKeyWatcher()
    private let others = OtherIcons()
    private var isCommandActive = false
    private let shown = AppItems(group: "shown")
    /// Hidden-row apps. Created after the divider, so they start inside the collapsed area.
    private let hidden = AppItems(group: "hidden")
    private lazy var placer = ItemPlacer(items: shown) { [weak self] in self?.bar }
    private lazy var actions = AppActions(model: model) { [weak self] in self?.showSettings() }
    private lazy var settings = SettingsWindow(model: model, others: others) { [weak self] in
        self?.addApp()
    }

    func start() {
        for items in [shown, hidden] {
            items.onClick = { [weak self] in self?.actions.click($0) }
            items.menu = { [weak self] in self?.actions.menu(for: $0) ?? NSMenu() }
        }
        model.menuBarOrders = { [weak self] in
            guard let self, !placer.isBusy else { return [] }
            return [shown, hidden].compactMap { $0.visibleOrder() }
        }
        others.willDrag = { [weak self] in self?.keepSettings() ?? {} }
        others.bar = { [weak self] in self?.bar }
        others.canMove = { [weak self] in self?.placer.isMoving == false }
        placer.isBlocked = { [weak self] in self?.others.isMoving == true }
        placer.willDrag = { [weak self] in self?.keepSettings() ?? {} }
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

    /// A synthesized drag can push the settings window away; the result brings it back.
    private func keepSettings() -> () -> Void {
        let wasOpen = settings.isOpen
        return { [weak self] in
            if wasOpen { self?.settings.show() }
            // Command may have gone down during the drag.
            DispatchQueue.main.async { self?.commandKey.update() }
        }
    }

    /// Expands while the user is Command-dragging in the menu bar.
    private func watchCommandKey() {
        commandKey.isSuppressed = { [weak self] in
            self?.placer.isMoving == true || self?.others.isMoving == true
        }
        commandKey.onChange = { [weak self] isActive in
            guard let self else { return }
            isCommandActive = isActive
            if isActive {
                bar?.suspendCollapse(for: .command)
            } else {
                // Read what the user arranged while everything is still on screen.
                others.refresh { [weak self] in
                    if self?.isCommandActive == false { self?.bar?.resumeCollapse(for: .command) }
                }
            }
        }
        commandKey.start()
    }

    func stop() {
        model.adoptMenuBarOrder()
    }

    func showSettings() {
        model.adoptMenuBarOrder()
        others.refresh()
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
        // Items need a moment to come back and report their positions.
        bar.onExpand = { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self?.others.refresh() }
        }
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
