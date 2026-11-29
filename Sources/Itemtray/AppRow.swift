import ItemtrayCore
import SwiftUI

/// One row of app icons. Dropping on a behavior row places an app there; dropping on the
/// running row takes it out.
struct AppRow: View {
    let title: String
    let bundleIDs: [String]
    let model: TrayModel
    let behavior: Behavior?

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title).frame(width: 100, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(bundleIDs.compactMap(AppInfo.init), id: \.bundleID, content: icon)
                }
                .frame(minHeight: 40)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 6)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
            .dropDestination(for: String.self) { ids, _ in drop(ids, before: nil) }
        }
    }

    private func icon(_ app: AppInfo) -> some View {
        Image(nsImage: app.icon(size: 32))
            .padding(2)
            .help(app.name)
            .accessibilityLabel(app.name)
            .draggable(app.bundleID)
            .dropDestination(for: String.self) { ids, _ in drop(ids, before: app.bundleID) }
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
        guard let behavior else {
            let chosen = ids.filter(model.config.contains)
            chosen.forEach(model.remove)
            return !chosen.isEmpty
        }
        ids.forEach { model.place($0, in: behavior, before: target) }
        return !ids.isEmpty
    }
}
