import AppKit
import SwiftUI

/// Four short pages, also available from View Guide after first launch.
struct GuideView: View {
    let model: SettingsModel
    @Bindable var guide: GuideModel
    let finish: (Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                switch guide.page {
                case .welcome:
                    WelcomeArtwork()
                case .pinch:
                    PinchArtwork().padding(.bottom, 18)
                case .corner:
                    CornerArtwork(selection: $guide.corner).padding(.bottom, 15)
                case .finish:
                    Image(nsImage: NSApplication.shared.applicationIconImage)
                        .resizable().frame(width: 118, height: 118)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "checkmark.circle.fill").font(.system(size: 32))
                                .symbolRenderingMode(.palette).foregroundStyle(.white, .green)
                                .padding(5)
                        }
                        .accessibilityHidden(true)
                }
                Text(guide.page.title)
                    .font(.system(size: guide.page == .welcome ? 34 : 30, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                switch guide.page {
                case .welcome:
                    Text("All your apps in one familiar grid.\nOpen it with a pinch or a Hot Corner.")
                        .font(.system(size: 17)).foregroundStyle(.secondary)
                case .pinch:
                    GestureSetupView(model: model, guide: guide, destination: .trackpad)
                case .corner:
                    GestureSetupView(model: model, guide: guide, destination: .corners)
                case .finish:
                    Text(guide.summary).font(.system(size: 15)).foregroundStyle(.secondary)
                    GroupBox {
                        VStack(spacing: 14) {
                            HStack {
                                Text("Open at login").fontWeight(.medium)
                                Spacer()
                                Toggle("Open at login", isOn: $guide.login).labelsHidden().toggleStyle(.switch)
                            }
                            Divider()
                            Label("Reopen Launchpad in Finder to change settings or replay this guide. There’s no Dock or menu bar icon.",
                                  systemImage: "questionmark.circle")
                                .multilineTextAlignment(.leading).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }.padding(12)
                    }.padding(.top, 8)
                    Text("Your keyboard shortcuts stay the same.").foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center).frame(width: 540)
            .id(guide.page).transition(.opacity)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: guide.page)
            if let problem = model.problem {
                Text(problem).foregroundStyle(.secondary).padding(.top, 8).frame(maxWidth: 530)
            }
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                ForEach(GuideModel.Page.allCases, id: \.self) { page in
                    Button { guide.page = page } label: {
                        Circle().fill(page == guide.page ? Color.accentColor : Color.secondary.opacity(0.35))
                            .frame(width: 8, height: 8).frame(width: 20, height: 30).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityLabel(page.title)
                    .accessibilityAddTraits(guide.page == page ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity)
            .overlay(alignment: .leading) {
                Button(guide.page == .welcome ? "Set Up Later" : "Back") {
                    if let previous = GuideModel.Page(rawValue: guide.page.rawValue - 1) { guide.page = previous }
                    else { finish(false) }
                }
            }
            .overlay(alignment: .trailing) {
                Button(guide.page == .welcome ? "Get Started" : guide.page == .finish ? "Done" : "Continue") {
                    advance()
                }
                .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                .disabled(guide.page != .finish && guide.firstIssue(model.system) == guide.page)
            }
            .controlSize(.large).padding(.horizontal, 28).padding(.bottom, 28)
        }
        .frame(width: 636, height: 552)
    }

    private func advance() {
        if let next = GuideModel.Page(rawValue: guide.page.rawValue + 1) {
            guide.page = next
        } else if let issue = guide.firstIssue(model.system) {
            guide.page = issue
        } else {
            finish(true)
        }
    }
}
