import Foundation
import Observation
import ServiceManagement

/// Presents the actual system registration and the status of this session.
@Observable final class SettingsModel {
    private let login: any Login
    private(set) var enabled = false
    private(set) var needsApproval = false
    var corner: HotCorner = .off
    var listening = false
    var problem: String?
    var system = SetupStatus()
    var guide: GuideModel?

    /// Only an explicit launch should bring up a window. An existing setup survives upgrades.
    enum Presentation { case background, guide, settings }

    func initialPresentation(completed: Bool, hasPreferences: Bool, background: Bool) -> Presentation {
        if background { return .background }
        return GuideModel.shouldPresent(completed: completed, hasPreferences: hasPreferences,
                                        registered: enabled || needsApproval) ? .guide : .settings
    }

    /// The caller owns both the window and observation lifetime.
    func showGuide() {
        guide = GuideModel(pinch: listening, corner: corner, login: enabled || needsApproval)
    }

    func open(_ destination: SetupDestination) {
        problem = nil
        Task {
            do { try await SystemPreferences.open(destination) }
            catch { problem = "Open " + destination.path + " manually." }
        }
    }

    init(login: any Login) {
        self.login = login
        refresh()
    }

    /// Reflects external changes, including an owner disabling the login item.
    func refresh() {
        let status = login.status
        enabled = status == .enabled
        needsApproval = status == .requiresApproval
    }

    /// Updates the switch only after Service Management reports success.
    func setLogin(_ value: Bool) {
        do {
            try login.setEnabled(value)
            problem = nil
        } catch { problem = error.localizedDescription }
        refresh()
    }
}
