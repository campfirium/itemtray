import ItemtrayCore
import SwiftUI

/// One row of app icons. Dropping on a behavior row places an app there; dropping on the
/// running row takes it out.
struct AppRow: View {
    let title: String
    let bundleIDs: [String]
    let model: TrayModel
    let behavior: Behavior?
    /// Apps to mark with a dot, as the Dock does.
    var running: Set<String> = []
    /// Other apps' tucked icons, shown after this row's own apps.
    var others: [OtherIcon] = []
    var toggle: (OtherIcon) -> Void = { _ in }
    /// When set, the row ends with a button that adds an application.
    var addApp: (() -> Void)?
    /// What a drag is over: the row itself or its icons.
    @State private var hovered: Set<String> = []
    @State private var isDragOver = false

    var body: some View {
        LabelledTray(title: title) {
            // Lines are laid out by hand: the window has to know its height up front.
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    HStack(spacing: IconTray.spacing) {
                        ForEach(line, id: \.bundleID, content: icon)
                        if let addApp, index == lines.count - 1 { AddAppButton(action: addApp) }
                    }
                    .frame(height: IconTray.lineHeight)
                }
                if !others.isEmpty {
                    OtherIconLines(icons: others, hasDivider: !bundleIDs.isEmpty, toggle: toggle)
                }
            }
        }
        .contentShape(Rectangle())
        .dropDestination(for: String.self) { ids, _ in drop(ids, before: nil) }
            isTargeted: { hover("", $0) }
    }

    /// As many icons as fit the tray, the add button taking one place. While a drag is
    /// over the row there is a free place, so a full line opens the next one.
    private var lines: [[AppInfo]] {
        let apps = bundleIDs.compactMap(AppInfo.init)
        let free = behavior != nil && isDragOver ? 1 : 0
        let places = apps.count + free + (addApp == nil ? 0 : 1)
        // A row holding only other icons needs no empty line of its own.
        let least = others.isEmpty ? 1 : 0
        return stride(from: 0, to: max(places, least), by: IconTray.perLine).map { start in
            Array(apps.dropFirst(start).prefix(IconTray.perLine))
        }
    }

    private func hover(_ target: String, _ isOver: Bool) {
        if isOver {
            hovered.insert(target)
            isDragOver = true
            return
        }
        hovered.remove(target)
        // Moving between icons leaves one before entering the next; do not close for that.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            if hovered.isEmpty { isDragOver = false }
        }
    }

    private func icon(_ app: AppInfo) -> some View {
        VStack(spacing: 1) {
            Image(nsImage: app.icon(size: IconTray.iconSize))
            Capsule().fill(.secondary).frame(width: 14, height: 3)
                .opacity(running.contains(app.bundleID) ? 1 : 0)
        }
            .help(app.name)
            .accessibilityLabel(app.name)
            .draggable(app.bundleID)
            .dropDestination(for: String.self) { ids, _ in drop(ids, before: app.bundleID) }
                isTargeted: { hover(app.bundleID, $0) }
            .onTapGesture {
                if behavior == nil { model.place(app.bundleID, in: .always) }
            }
            .contextMenu {
                if behavior != nil {
                    Button("Remove \(app.name)") { model.remove(app.bundleID) }
                }
            }
    }

    private func drop(_ ids: [String], before target: String?) -> Bool {
        hovered = []
        isDragOver = false
        guard let behavior else {
            let chosen = ids.filter(model.config.contains)
            chosen.forEach(model.remove)
            return !chosen.isEmpty
        }
        ids.forEach { model.place($0, in: behavior, before: target) }
        return !ids.isEmpty
    }
}
