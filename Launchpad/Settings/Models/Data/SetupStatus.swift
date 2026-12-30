import Foundation

/// The only two destinations accessible from the guide.
enum SetupDestination: CaseIterable {
    case trackpad, corners

    var link: String {
        switch self {
        case .trackpad: "x-apple.systempreferences:com.apple.Trackpad-Settings.extension?MoreGestures"
        case .corners: "x-apple.systempreferences:com.apple.Desktop-Settings.extension?HotCorners"
        }
    }

    var path: String {
        switch self {
        case .trackpad: "System Settings → Trackpad → More Gestures"
        case .corners: "System Settings → Desktop & Dock → Hot Corners"
        }
    }
}

/// A missing or unrecognized setting is never interpreted as disabled.
struct SetupStatus: Equatable {
    enum Check: Equatable {
        case ready, conflict(String), unknown

        var blocksSetup: Bool {
            if case .conflict = self { return true }
            return false
        }
    }

    var apps: Bool?
    var desktop: Bool?
    var assignments: [HotCorner: Int] = [:]

    var trackpad: Check {
        if apps == true && desktop == true { return .conflict("Turn off Apps and Show Desktop") }
        if apps == true { return .conflict("Turn off Apps") }
        if desktop == true { return .conflict("Turn off Show Desktop") }
        return apps == false && desktop == false ? .ready : .unknown
    }

    func corner(_ choice: HotCorner) -> Check {
        guard choice != .off, let code = assignments[choice], code > 0 else { return .unknown }
        return code == 1 ? .ready : .conflict("macOS already uses " + choice.label)
    }
}
