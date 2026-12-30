import SwiftUI

/// Illustrated controls apply immediately. Only the onboarding guide edits a draft.
struct ShortcutView: View {
    let model: SettingsModel
    let destination: SetupDestination
    let changeListening: @MainActor (Bool) -> Void
    let changeCorner: @MainActor (HotCorner) -> Void

    @State private var showPrivacy = false
    private var pinch: Bool { destination == .trackpad }
    private var active: Bool { pinch ? model.listening : model.corner != .off }
    private var selection: Binding<HotCorner> { Binding(get: { model.corner }, set: changeCorner) }

    var body: some View {
        GroupBox {
            VStack(spacing: 8) {
                Group {
                    if pinch {
                        PinchArtwork(demonstrate: false).scaleEffect(0.54)
                    } else {
                        CornerArtwork(selection: selection, compact: true)
                    }
                }
                .frame(width: 160, height: 76)
                HStack {
                    Text(pinch ? "Pinch to open" : "Hot Corner").font(.system(size: 15, weight: .semibold))
                    if pinch {
                        Button("Trackpad privacy", systemImage: "info.circle") { showPrivacy.toggle() }
                            .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
                            .help("How pinch works")
                            .popover(isPresented: $showPrivacy) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Trackpad privacy").font(.headline)
                                    Text("While pinch is on, Launchpad uses a private macOS interface to read touches on the built-in trackpad across apps. Touch positions are never saved.")
                                    Text("Turn pinch off to stop reading touches. Hot Corners still work.")
                                }
                                .fixedSize(horizontal: false, vertical: true).frame(width: 260).padding()
                            }
                    }
                    Spacer(minLength: 4)
                    if pinch {
                        Toggle("Pinch to open Launchpad", isOn: Binding(get: { model.listening }, set: changeListening))
                            .toggleStyle(.switch).labelsHidden().accessibilityIdentifier("pinch")
                    } else {
                        Picker("Hot Corner", selection: selection) {
                            ForEach(HotCorner.allCases) { corner in Text(corner.label).tag(corner) }
                        }.labelsHidden().fixedSize().accessibilityIdentifier("hotCorner")
                    }
                }.frame(height: 24)
                Text(pinch ? "Pinch with four or five fingers. Spread to close, then again to show the desktop."
                           : "Pause in the corner to open. Move away and return to close.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                Divider()
                status.frame(maxWidth: .infinity, minHeight: 18, alignment: .leading)
            }.padding(.horizontal, 10).padding(.vertical, 5)
        }
    }

    @ViewBuilder private var status: some View {
        if active {
            let check = pinch ? model.system.trackpad : model.system.corner(model.corner)
            switch check {
            case .ready:
                Label(pinch ? "Apps and Show Desktop are off" : "This corner is free", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.secondary, .green).font(.callout)
            case .unknown:
                link(pinch ? "Check More Gestures" : "Check Hot Corners")
            case .conflict(let message):
                link(message)
            }
        } else {
            Text(pinch ? "Built-in trackpad only" : "Choose a corner on the display")
                .foregroundStyle(.secondary).font(.callout)
        }
    }

    private func link(_ title: String) -> some View {
        Button { model.open(destination) } label: {
            HStack(spacing: 5) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text(title)
                Image(systemName: "arrow.up.forward").font(.caption2.weight(.semibold))
            }
        }
        .buttonStyle(.link).font(.callout).help(destination.path)
        .accessibilityHint(destination.path)
        .accessibilityIdentifier(pinch ? "openTrackpad" : "openCorners")
    }
}
