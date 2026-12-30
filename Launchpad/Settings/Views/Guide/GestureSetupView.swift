import SwiftUI

/// Offers opt-in controls and checks only the system settings relevant to that choice.
struct GestureSetupView: View {
    let model: SettingsModel
    @Bindable var guide: GuideModel
    let destination: SetupDestination

    var body: some View {
        let pad = destination == .trackpad
        let active = pad ? guide.pinch : guide.corner != .off
        let status = pad ? model.system.trackpad : model.system.corner(guide.corner)
        Text(pad
             ? "Pinch your thumb and three or four fingers together on the built-in trackpad. Spread them apart to close Launchpad."
             : "Choose a corner above. Pause there to open Launchpad. Move away and return to close it.")
            .font(.system(size: 15)).foregroundStyle(.secondary).frame(maxWidth: 440)
            .fixedSize(horizontal: false, vertical: true)
        GroupBox {
            VStack(spacing: 12) {
                if pad {
                    HStack {
                        Text("Pinch to open Launchpad").fontWeight(.medium)
                        Spacer()
                        Toggle("Pinch to open Launchpad", isOn: $guide.pinch).labelsHidden().toggleStyle(.switch)
                    }
                } else {
                    HStack {
                        Text("Hot Corner").fontWeight(.medium)
                        Spacer()
                        Picker("Hot Corner", selection: $guide.corner) {
                            ForEach(HotCorner.allCases) { corner in Text(corner.label).tag(corner) }
                        }.labelsHidden().fixedSize()
                    }
                }
                Divider()
                if active {
                    SetupCheckView(model: model, destination: destination, check: status)
                    if status == .unknown {
                        if pad {
                            Toggle("I checked that both gestures are off", isOn: $guide.confirmedTrackpad)
                        } else {
                            Toggle("I checked that this corner is free", isOn: Binding(
                                get: { guide.confirmedCorner == guide.corner },
                                set: { guide.confirmedCorner = $0 ? guide.corner : nil }))
                        }
                    }
                } else {
                    Text(pad ? "Optional. Leave this off to keep your macOS gestures."
                             : "Optional. Choose an unused corner on your display.")
                        .frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.secondary)
                }
            }.padding(12)
        }.padding(.top, 6)
        Text(pad
             ? "Spread again to show your desktop. Pinch to restore your windows.\nPinch uses a private trackpad interface. Touch positions aren’t saved."
             : "If macOS already uses your corner, set its action to “–” or pick a free corner. Keep your other shortcuts.")
            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}
