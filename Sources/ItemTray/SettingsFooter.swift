import AppKit
import ItemTrayCore
import SwiftUI

/// Updates, the app's version and links, launching at login and Quit.
struct SettingsFooter: View {
    @ObservedObject var loginItem: LoginItem
    @ObservedObject private var updater = Updater.shared

    private static let controlWidth: CGFloat = 150

    var body: some View {
        VStack(spacing: 4) {
            row {
                Text("Automatic Updates")
                Spacer()
                updatesPicker
            }
            row {
                Text("ItemTray v\(version)").foregroundStyle(.secondary)
                iconLink("globe", label: "Website", to: "https://campfirium.com/itemtray")
                    .padding(.leading, 4)
                iconLink("github", label: "GitHub", to: "https://github.com/Campfirium/itemtray")
                    .padding(.leading, 4)
                Spacer()
                Button(action: updater.check) { Text("Check for Updates…").frame(maxWidth: .infinity) }
                    .frame(width: Self.controlWidth)
                    .disabled(!updater.isAvailable)
            }
            row {
                Text("Launch at Login")
                Toggle("Launch at Login",
                       isOn: Binding(get: { loginItem.isEnabled }, set: loginItem.set))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                Spacer()
                Button { NSApp.terminate(nil) } label: { Text("Quit").padding(.horizontal, 12) }
            }
        }
    }

    private var updatesPicker: some View {
        Picker("Automatic Updates",
               selection: Binding(get: { updater.choice }, set: { updater.choice = $0 })) {
            Text("Off").tag(UpdateChoice.off)
            Text("Check Only").tag(UpdateChoice.checkOnly)
            Text("Check and Install").tag(UpdateChoice.checkAndInstall)
        }
        .labelsHidden()
        .frame(width: Self.controlWidth)
        .disabled(!updater.isAvailable)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    private func iconLink(_ icon: String, label: String, to address: String) -> some View {
        let mark = Bundle.main.image(forResource: icon) ?? NSImage()
        mark.size = NSSize(width: 16, height: 16)
        mark.isTemplate = true
        return Link(destination: URL(string: address)!) {
            Image(nsImage: mark)
        }
        .foregroundStyle(.secondary)
        .help(label)
        .accessibilityLabel(label)
    }

    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(content: content).frame(height: 32)
    }
}
