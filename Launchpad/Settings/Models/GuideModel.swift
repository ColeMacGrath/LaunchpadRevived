import Foundation
import Observation

/// Each presentation starts from current choices. Only Done applies a draft.
@Observable final class GuideModel {
    enum Page: Int, CaseIterable {
        case welcome, pinch, corner, finish
        var title: String {
            switch self {
            case .welcome: "Welcome to Launchpad"
            case .pinch: "Pinch to open"
            case .corner: "Choose a Hot Corner"
            case .finish: "Your setup"
            }
        }
    }

    var page: Page = .welcome
    var pinch: Bool
    var corner: HotCorner
    var login: Bool
    let originalLogin: Bool
    var confirmedTrackpad = false
    var confirmedCorner: HotCorner?

    init(pinch: Bool, corner: HotCorner, login: Bool) {
        self.pinch = pinch
        self.corner = corner
        self.login = login
        originalLogin = login
    }

    static func shouldPresent(completed: Bool, hasPreferences: Bool, registered: Bool) -> Bool {
        !completed && !hasPreferences && !registered
    }

    /// Recheck both choices, including on the final page and after jumping between pages.
    func firstIssue(_ status: SetupStatus) -> Page? {
        if pinch && (status.trackpad.blocksSetup || (status.trackpad == .unknown && !confirmedTrackpad)) {
            return .pinch
        }
        let check = status.corner(corner)
        if corner != .off && (check.blocksSetup || (check == .unknown && confirmedCorner != corner)) {
            return .corner
        }
        return nil
    }

    var summary: String {
        let position = corner.label.lowercased()
        if pinch && corner != .off { return "Pinch inward or pause in the " + position + " corner to open Launchpad." }
        if pinch { return "Pinch with four or five fingers to open Launchpad." }
        if corner != .off { return "Pause in the " + position + " corner to open Launchpad." }
        return "Open Launchpad in Finder and choose Show Launchpad."
    }
}
