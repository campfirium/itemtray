import SwiftUI

/// Other apps' icons, as many a line as fit; clicking one moves it across the divider.
struct OtherIconLines: View {
    let icons: [OtherIcon]
    var hasDivider = false
    let toggle: (OtherIcon) -> Void

    var body: some View {
        ForEach(Array(stride(from: 0, to: icons.count, by: IconTray.perLine)), id: \.self) { start in
            HStack(spacing: IconTray.spacing) {
                if hasDivider, start == 0 { Divider().frame(height: IconTray.iconSize) }
                ForEach(icons.dropFirst(start).prefix(IconTray.perLine), id: \.key) { icon in
                    Image(nsImage: icon.image)
                        .help(icon.name)
                        .accessibilityLabel(icon.name)
                        .onTapGesture { toggle(icon) }
                }
            }
            .frame(height: IconTray.lineHeight)
        }
    }
}

/// Other apps' icons that are not tucked away.
struct OtherIconsRow: View {
    @ObservedObject var others: OtherIcons

    var body: some View {
        LabelledTray(title: "Menu Bar Icons") {
            VStack(alignment: .leading, spacing: 4) {
                if others.icons.isEmpty {
                    Text("Hold ⌘ over the menu bar to list icons.").foregroundStyle(.secondary)
                }
                OtherIconLines(icons: others.icons.filter { !$0.isTucked }, toggle: others.toggle)
            }
        }
    }
}
