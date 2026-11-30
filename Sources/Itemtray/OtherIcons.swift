import AppKit

/// An icon of another app and whether it is in the collapsed area.
struct OtherIcon: Codable, Equatable {
    let key: String
    let name: String
    let isTucked: Bool

    var image: NSImage {
        let path = key == "timemachine" ? "/System/Applications/Time Machine.app"
            : NSWorkspace.shared.urlForApplication(withBundleIdentifier: key)?.path ?? ""
        let image = NSWorkspace.shared.icon(forFile: path)
        image.size = NSSize(width: 32, height: 32)
        return image
    }
}

/// The remembered list of other apps' icons, and moving one across the divider.
final class OtherIcons: ObservableObject {
    private static let storeKey = "otherIcons"

    @Published private(set) var icons: [OtherIcon]
    private(set) var isMoving = false
    var bar: () -> CollapseBar? = { nil }
    /// False while something else is dragging.
    var canMove: () -> Bool = { true }
    /// Called before a move; the returned closure runs after it.
    var willDrag: () -> () -> Void = { {} }

    init() {
        let data = UserDefaults.standard.data(forKey: Self.storeKey)
        icons = data.flatMap { try? JSONDecoder().decode([OtherIcon].self, from: $0) } ?? []
    }

    /// Reads the list again if the bar is expanded from start to end.
    func refresh(then done: @escaping () -> Void = {}) {
        guard AXIsProcessTrusted(), bar()?.isExpanded == true else { return done() }
        StatusItemScanner.scan { [weak self] items in
            self?.remember(items)
            done()
        }
    }

    private func remember(_ items: [ForeignItem]) {
        guard let bar = bar(), bar.isExpanded, let edge = bar.dividerWindow?.frame.minX else { return }
        let found = items.map { OtherIcon(key: $0.key, name: $0.name, isTucked: $0.frame.midX < edge) }
        guard found != icons else { return }
        icons = found
        UserDefaults.standard.set(try? JSONEncoder().encode(found), forKey: Self.storeKey)
    }

    /// Moves a tucked icon right of the button, and any other one left of the divider.
    /// One drag only; if it fails the icon stays where it is.
    func toggle(_ icon: OtherIcon) {
        guard !isMoving, canMove(), AXIsProcessTrusted(), !CommandDrag.userIsBusy else { return NSSound.beep() }
        isMoving = true
        let didDrag = willDrag()
        let didExpand = bar()?.suspendCollapse(for: .move) == true
        later(didExpand ? 0.6 : 0) { [weak self] in
            self?.drag(icon) {
                self?.later(0.8) {
                    self?.refresh {
                        self?.bar()?.resumeCollapse(for: .move)
                        self?.isMoving = false
                        didDrag()
                    }
                }
            }
        }
    }

    private func drag(_ icon: OtherIcon, then done: @escaping () -> Void) {
        StatusItemScanner.scan { [weak self] items in
            let bar = self?.bar()
            let edge = icon.isTucked ? bar?.buttonWindow.map { $0.frame.maxX - 3 }
                : bar?.dividerWindow.map { $0.frame.minX + 3 }
            guard let item = items.first(where: { $0.key == icon.key }), let edge,
                  !CommandDrag.userIsBusy else { return done() }
            let start = CGPoint(x: item.frame.midX, y: item.frame.midY)
            CommandDrag.perform(from: start, to: CGPoint(x: edge, y: start.y), owner: item.pid) { _ in done() }
        }
    }

    private func later(_ delay: TimeInterval, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }
}
