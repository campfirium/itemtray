import AppKit
import SwiftUI

/// The app's version and links, updates, launching at login and Quit.
struct SettingsFooter: View {
    @ObservedObject var loginItem: LoginItem
    // Updating is not built yet: the choice is remembered and the button does nothing.
    @AppStorage("automaticUpdates") private var automaticUpdates = "checkOnly"

    private static let controlWidth: CGFloat = 150

    var body: some View {
        VStack(spacing: 4) {
            row {
                Text("Itemtray v\(version)")
                iconLink("globe", label: "Website", to: "https://campfirium.com/itemtray")
                    .padding(.leading, 4)
                iconLink("github", label: "GitHub", to: "https://github.com/Campfirium/itemtray")
                    .padding(.leading, 4)
                Spacer()
                trailingButton("Check for Updates…") {}
            }
            row {
                Text("Automatic Updates")
                Spacer()
                updatesPicker
            }
            row {
                Text("Launch at Login")
                Toggle("Launch at Login",
                       isOn: Binding(get: { loginItem.isEnabled }, set: loginItem.set))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                Spacer()
                trailingButton("Quit") { NSApp.terminate(nil) }
            }
        }
    }

    /// A button of the same width as the other controls on the right.
    private func trailingButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).frame(maxWidth: .infinity) }
            .frame(width: Self.controlWidth)
    }

    private var updatesPicker: some View {
        Picker("Automatic Updates", selection: $automaticUpdates) {
            Text("Off").tag("off")
            Text("Check Only").tag("checkOnly")
            Text("Check and Install").tag("checkAndInstall")
        }
        .labelsHidden()
        .frame(width: Self.controlWidth)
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
        .foregroundStyle(.primary)
        .help(label)
        .accessibilityLabel(label)
    }

    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(content: content).frame(height: 32)
    }
}
