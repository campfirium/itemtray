import ItemtrayCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: TrayModel
    @ObservedObject var others: OtherIcons
    let addApp: () -> Void
    @ObservedObject var loginItem: LoginItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Behavior.allCases, id: \.self) { behavior in
                AppRow(title: behavior.title, bundleIDs: model.config.bundleIDs(in: behavior),
                       model: model, behavior: behavior, running: model.runningKeys,
                       others: behavior == .hidden ? others.icons.filter(\.isTucked) : [],
                       toggle: others.toggle)
            }
            Divider()
            AppRow(title: "Running Now", bundleIDs: model.running.filter(isAvailable),
                   model: model, behavior: nil)
            OtherIconsRow(others: others)
            Text("Turn off icons you never need in System Settings > Menu Bar. To tuck others away, hold ⌘ over the menu bar and drag them left of the dashed line.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var footer: some View {
        HStack {
            Button("Add Application…", action: addApp)
            if model.badges == nil {
                Text("Badges unavailable. Check Accessibility access.").foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("Launch at Login", isOn: Binding(get: { loginItem.isEnabled }, set: loginItem.set))
                .toggleStyle(.switch)
            Button("Quit Itemtray") { NSApp.terminate(nil) }
        }
    }

    private func isAvailable(_ id: String) -> Bool {
        !model.config.contains(id) && id != Bundle.main.bundleIdentifier
            && !model.config.entries.contains { $0.target == id }
    }
}

private extension Behavior {
    var title: String {
        switch self {
        case .always: return "Always Show"
        case .hidden: return "Hide"
        case .whenRunning: return "When Running"
        case .whenBadged: return "When Badged"
        }
    }
}
