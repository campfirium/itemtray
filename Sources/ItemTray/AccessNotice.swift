import SwiftUI

/// Shown at the top of settings while Accessibility access is missing.
struct AccessNotice: View {
    private static let pane = URL(string:
        "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
            Text("ItemTray needs Accessibility access to show badges and arrange icons.")
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button("Open System Settings…") { NSWorkspace.shared.open(Self.pane) }
        }
    }
}
