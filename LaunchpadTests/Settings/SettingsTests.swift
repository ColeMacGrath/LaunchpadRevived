import ServiceManagement
import Testing


/// Never registers a real login item during tests.
struct SettingsTests {
    private final class FakeLogin: Login {
        var status: SMAppService.Status = .notRegistered
        func setEnabled(_ enabled: Bool) throws {
            if status == .requiresApproval { throw Denied() }
            status = enabled ? .enabled : .notRegistered
        }
        struct Denied: Error {}
    }

    @Test func launchPresentation() {
        let login = FakeLogin()
        let model = SettingsModel(login: login)
        #expect(model.initialPresentation(completed: false, hasPreferences: false, background: false) == .guide)
        #expect(model.initialPresentation(completed: true, hasPreferences: false, background: false) == .settings)
        #expect(model.initialPresentation(completed: false, hasPreferences: true, background: false) == .settings)
        login.status = .enabled
        model.refresh()
        #expect(model.initialPresentation(completed: false, hasPreferences: false, background: false) == .settings)
        #expect(model.initialPresentation(completed: true, hasPreferences: true, background: true) == .background)
    }

    @Test func replayKeepsLiveSettingsUntilApplied() throws {
        let model = SettingsModel(login: FakeLogin())
        model.listening = true
        model.corner = .bottomRight
        model.showGuide()
        let guide = try #require(model.guide)
        #expect(guide.page == .welcome)
        #expect(guide.pinch && guide.corner == .bottomRight)
        guide.pinch = false
        guide.corner = .off
        model.guide = nil
        #expect(model.listening && model.corner == .bottomRight)
        model.showGuide()
        #expect(model.guide?.corner == .bottomRight)
        #expect(model.guide?.pinch == true)
    }

    @Test func `A rejected login item stays off`() {
        let login = FakeLogin()
        login.status = .requiresApproval
        let model = SettingsModel(login: login)
        model.setLogin(true)
        #expect(model.needsApproval)
        #expect(!model.enabled)
        #expect(model.problem != nil)
    }

    @Test func `Settings reflects an external change`() {
        let login = FakeLogin()
        let model = SettingsModel(login: login)
        model.setLogin(true)
        #expect(model.enabled)
        login.status = .notRegistered
        model.refresh()
        #expect(!model.enabled)
    }
}
