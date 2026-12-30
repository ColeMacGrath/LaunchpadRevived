import Foundation
import Testing

/// Test only fabricated preference snapshots. No real settings are opened, registered or changed.
struct GuideTests {
    @Test func existingUsersGoStraightToSettings() {
        #expect(GuideModel.shouldPresent(completed: false, hasPreferences: false, registered: false))
        #expect(!GuideModel.shouldPresent(completed: true, hasPreferences: false, registered: false))
        #expect(!GuideModel.shouldPresent(completed: false, hasPreferences: true, registered: false))
        #expect(!GuideModel.shouldPresent(completed: false, hasPreferences: false, registered: true))
    }

    @Test func linksAreLimitedToTheTwoTestedAnchors() {
        #expect(SetupDestination.trackpad.link == "x-apple.systempreferences:com.apple.Trackpad-Settings.extension?MoreGestures")
        #expect(SetupDestination.corners.link == "x-apple.systempreferences:com.apple.Desktop-Settings.extension?HotCorners")
        #expect(SetupDestination.allCases.count == 2)
    }

    @Test func bothSystemGesturesMustBeOff() {
        let guide = GuideModel(pinch: true, corner: .off, login: false)
        var status = SetupStatus(apps: true, desktop: true)
        #expect(guide.firstIssue(status) == .pinch)
        status.apps = false
        #expect(status.trackpad == .conflict("Turn off Show Desktop"))
        status.desktop = false
        #expect(guide.firstIssue(status) == nil)
        guide.page = .finish
        status.apps = true
        #expect(status.trackpad == .conflict("Turn off Apps"))
        #expect(guide.firstIssue(status) == .pinch)
    }

    @Test func unknownPreferencesRequireSpecificConfirmation() {
        let guide = GuideModel(pinch: true, corner: .topLeft, login: false)
        let unknown = SetupStatus()
        #expect(unknown.trackpad == .unknown)
        #expect(guide.firstIssue(unknown) == .pinch)
        guide.confirmedTrackpad = true
        #expect(guide.firstIssue(unknown) == .corner)
        guide.confirmedCorner = .topLeft
        #expect(guide.firstIssue(unknown) == nil)
        guide.corner = .bottomLeft
        #expect(guide.firstIssue(unknown) == .corner)
        #expect(guide.firstIssue(SetupStatus(apps: true)) == .pinch)
    }

    @Test func onlyTheChosenCornerMatters() {
        let guide = GuideModel(pinch: false, corner: .off, login: false)
        var status = SetupStatus(apps: true, desktop: true, assignments: [.topLeft: 1, .topRight: 12])
        #expect(guide.firstIssue(status) == nil)
        guide.corner = .topLeft
        #expect(guide.firstIssue(status) == nil)
        guide.corner = .topRight
        #expect(guide.firstIssue(status) == .corner)
        guide.confirmedCorner = .topRight
        #expect(guide.firstIssue(status) == .corner)
        status.assignments[.topRight] = 1
        #expect(guide.firstIssue(status) == nil)
    }
}
