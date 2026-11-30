import SwiftUI

/// Sizes shared by the rows of icons.
enum IconTray {
    static let iconSize: CGFloat = 36
    static let spacing: CGFloat = 4
    /// An icon with its running dot.
    static let lineHeight: CGFloat = 40
    /// As many icons as fit a tray in the 540 pt window.
    static let perLine = 9
}

/// A row title beside the tray holding its icons.
struct LabelledTray<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 12) {
            Text(title).frame(width: 108, alignment: .leading)
            content
                .frame(maxWidth: .infinity, minHeight: IconTray.lineHeight, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
        }
    }
}

/// The dashed square that adds an application.
struct AddAppButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .foregroundStyle(.secondary)
                .frame(width: 30, height: 30)
                .overlay {
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(.tertiary, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(width: IconTray.iconSize)
        .help("Add Application")
        .accessibilityLabel("Add Application")
    }
}
