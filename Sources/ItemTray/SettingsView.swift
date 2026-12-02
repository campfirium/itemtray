import ItemTrayCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: TrayModel
    @ObservedObject var others: OtherIcons
    let addApp: () -> Void
    @ObservedObject var loginItem: LoginItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.needsAccess {
                AccessNotice()
                SectionDivider()
            }
            menuBarRows
            SectionDivider()
            availableRows
            SectionDivider()
            SettingsFooter(loginItem: loginItem)
            SectionDivider()
            CampfiriumPromo()
        }
        .padding(20)
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var menuBarRows: some View {
        Text("Your Menu Bar").font(.system(size: 15, weight: .bold))
        Text("Drag icons to choose when they appear in your menu bar.")
            .foregroundStyle(.secondary)
            .padding(.bottom, 4)
        ForEach(Behavior.allCases, id: \.self) { behavior in
            AppRow(title: behavior.title, bundleIDs: model.config.bundleIDs(in: behavior),
                   model: model, behavior: behavior,
                   others: behavior == .hidden ? others.icons.filter(\.isTucked) : [],
                   toggle: others.toggle, addApp: behavior == .always ? addApp : nil)
        }
    }

    @ViewBuilder private var availableRows: some View {
        Text("Available Icons").font(.system(size: 15, weight: .bold))
        Text("System icons aren't listed here. Hold ⌘ and drag them in the menu bar.")
            .foregroundStyle(.secondary)
            .padding(.bottom, 4)
        AppRow(title: "Running Apps", bundleIDs: model.running.filter(isAvailable),
               model: model, behavior: nil)
        OtherIconsRow(others: others)
    }

    private func isAvailable(_ id: String) -> Bool {
        !model.config.contains(id) && id != Bundle.main.bundleIdentifier
            && !model.config.entries.contains { $0.target == id }
    }
}

/// The line between two parts of the settings window.
struct SectionDivider: View {
    var body: some View {
        Divider().padding(.vertical, 10)
    }
}

private extension Behavior {
    var title: String {
        switch self {
        case .always: return "Always Show"
        case .whenRunning: return "When Running"
        case .whenBadged: return "With Badge"
        case .hidden: return "Hidden"
        }
    }
}
