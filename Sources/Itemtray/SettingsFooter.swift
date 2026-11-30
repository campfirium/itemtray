import AppKit
import SwiftUI

/// Preferences, updates, the repository link and Quit.
struct SettingsFooter: View {
    @ObservedObject var loginItem: LoginItem
    // Updating is not built yet: the choice is remembered and the button does nothing.
    @AppStorage("automaticUpdates") private var automaticUpdates = "checkOnly"

    private static let controlWidth: CGFloat = 150

    var body: some View {
        VStack(spacing: 4) {
            row {
                Text("Launch at Login")
                Spacer()
                Toggle("Launch at Login",
                       isOn: Binding(get: { loginItem.isEnabled }, set: loginItem.set))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
            }
            row {
                Text("Automatic Updates")
                Spacer()
                updatesPicker
            }
            row {
                Text("Version \(version)")
                Spacer()
                Button {} label: { Text("Check for Updates…").frame(maxWidth: .infinity) }
                    .frame(width: Self.controlWidth)
            }
        }
        SectionDivider()
        row {
            productName
            repositoryLink.padding(.leading, 4)
            Spacer()
            Button { NSApp.terminate(nil) } label: { Text("Quit").padding(.horizontal, 12) }
        }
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

    // Becomes a link once the product page has an address.
    private var productName: some View {
        let arrow = Text("↗").foregroundColor(.linkArrow)
        return Text("Itemtray \(arrow)")
    }

    private var repositoryLink: some View {
        Link(destination: URL(string: "https://github.com/Campfirium/itemtray")!) {
            Image(nsImage: githubMark)
        }
        .foregroundStyle(.primary)
        .help("GitHub")
        .accessibilityLabel("GitHub")
    }

    private var githubMark: NSImage {
        let mark = Bundle.main.image(forResource: "github") ?? NSImage()
        mark.size = NSSize(width: 16, height: 16)
        mark.isTemplate = true
        return mark
    }

    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(content: content).frame(height: 32)
    }
}
