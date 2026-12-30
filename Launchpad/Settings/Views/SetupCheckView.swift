import SwiftUI

/// An exact destination and a readable path stay available if macOS changes its URL handling.
struct SetupCheckView: View {
    let model: SettingsModel
    let destination: SetupDestination
    let check: SetupStatus.Check

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                switch check {
                case .ready:
                    Label(destination == .trackpad ? "Apps and Show Desktop are off" : "This corner is free",
                          systemImage: "checkmark.circle.fill").symbolRenderingMode(.multicolor)
                case .unknown:
                    Text(destination == .trackpad ? "Check that Apps and Show Desktop are off" : "Check that this corner is free")
                case .conflict(let action):
                    Label(action, systemImage: "exclamationmark.triangle.fill").symbolRenderingMode(.multicolor)
                }
                if check != .ready {
                    Text(destination.path).font(.caption).foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if check != .ready {
                Button(destination == .trackpad ? "More Gestures…" : "Hot Corners…") { model.open(destination) }
                    .accessibilityIdentifier(destination == .trackpad ? "openTrackpad" : "openCorners")
            }
        }
        .font(.body)
    }
}
