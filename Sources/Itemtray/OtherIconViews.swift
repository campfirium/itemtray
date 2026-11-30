import SwiftUI

/// Other apps' icons, up to eight a line; clicking one moves it across the divider.
struct OtherIconLines: View {
    let icons: [OtherIcon]
    var hasDivider = false
    let toggle: (OtherIcon) -> Void

    var body: some View {
        ForEach(Array(stride(from: 0, to: icons.count, by: 8)), id: \.self) { start in
            HStack(spacing: 4) {
                if hasDivider, start == 0 { Divider().frame(height: 32) }
                ForEach(icons.dropFirst(start).prefix(8), id: \.key) { icon in
                    Image(nsImage: icon.image).padding(2)
                        .help(icon.name)
                        .accessibilityLabel(icon.name)
                        .onTapGesture { toggle(icon) }
                }
            }
            .frame(height: 41)
        }
    }
}

/// Other apps' icons that are not tucked away.
struct OtherIconsRow: View {
    @ObservedObject var others: OtherIcons

    var body: some View {
        HStack(spacing: 12) {
            Text("Menu Bar").frame(width: 100, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                if others.icons.isEmpty {
                    Text("Hold ⌘ over the menu bar to list icons.").foregroundStyle(.secondary)
                }
                OtherIconLines(icons: others.icons.filter { !$0.isTucked }, toggle: others.toggle)
            }
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}
