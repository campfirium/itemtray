import AppKit
import SwiftUI

/// The publisher's other app, below the settings.
struct CampfiriumPromo: View {
    var body: some View {
        Link("More from Campfirium ↗", destination: URL(string: "https://campfirium.com/")!)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
        HStack(spacing: 12) {
            Image(nsImage: Bundle.main.image(forResource: "foliole") ?? NSImage())
                .resizable()
                .frame(width: 48, height: 48)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                folioleLink
                Text("Make reading actually complete").font(.system(size: 12))
                Text("An approachable incremental reading app")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
    }

    private var folioleLink: some View {
        let arrow = Text("↗").foregroundColor(.linkArrow)
        return Link(destination: URL(string: "https://foliole.app/")!) {
            Text("Foliole \(arrow)").font(.system(size: 15, weight: .semibold))
        }
        .foregroundStyle(.primary)
    }
}

extension Color {
    static let linkArrow = Color(red: 0.64, green: 0.74, blue: 0.51)
}
