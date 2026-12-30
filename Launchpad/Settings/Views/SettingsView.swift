import SwiftUI

/// The window keeps the same dimensions when moving between setup and the live controls.
struct SettingsView: View {
    let model: SettingsModel
    let changeListening: @MainActor (Bool) -> Void
    let changeCorner: @MainActor (HotCorner) -> Void
    let showGrid: () -> Void
    let quit: () -> Void
    let finishGuide: (Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let guide = model.guide {
                GuideView(model: model, guide: guide, finish: finishGuide)
            } else {
                controls
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: model.guide != nil)
    }

    private var controls: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            WelcomeArtwork()
                .scaleEffect(0.46)
                .frame(width: 250, height: 115)
            Text("Launchpad")
                .font(.system(size: 30, weight: .bold))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 3)
            Spacer(minLength: 12)
            HStack(spacing: 14) {
                ShortcutView(model: model, destination: .trackpad, changeListening: changeListening, changeCorner: changeCorner)
                ShortcutView(model: model, destination: .corners, changeListening: changeListening, changeCorner: changeCorner)
            }
            .frame(height: 214)
            loginRow.padding(.top, 14)
            if let problem = model.problem {
                Text(problem).font(.callout).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
            Spacer(minLength: 12)
            HStack(spacing: 12) {
                Button("Quit Launchpad", action: quit).keyboardShortcut("q")
                Spacer()
                Button("View Guide", systemImage: "book") { model.showGuide() }
                    .accessibilityIdentifier("viewGuide")
                Button("Show Launchpad", action: showGrid)
                    .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding(.horizontal, 28).padding(.bottom, 28)
        .frame(width: 636, height: 552)
    }

    private var loginRow: some View {
        GroupBox {
            HStack(spacing: 12) {
                Image(systemName: "power.circle.fill")
                    .font(.system(size: 26)).foregroundStyle(Color.accentColor).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Open at login").font(.headline)
                    Text(model.needsApproval ? "Allow Launchpad in Login Items." : "Run quietly without a Dock or menu bar icon.")
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                if model.needsApproval {
                    Button("Review Login Items…") { model.setLogin(true) }
                }
                Toggle("Open at login", isOn: Binding(get: { model.enabled }, set: model.setLogin))
                    .toggleStyle(.switch).labelsHidden()
            }.padding(.horizontal, 10).padding(.vertical, 6)
        }
    }
}
