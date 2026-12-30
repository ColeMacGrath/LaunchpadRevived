import CoreGraphics
import Foundation

/// An explicit setting for the same small target on each display. Unknown preferences disable it.
enum HotCorner: String, CaseIterable, Identifiable {
    case off, topLeft, topRight, bottomLeft, bottomRight
    var id: String { rawValue }

    var label: String {
        switch self {
        case .off: String(localized: "Off")
        case .topLeft: String(localized: "Top Left")
        case .topRight: String(localized: "Top Right")
        case .bottomLeft: String(localized: "Bottom Left")
        case .bottomRight: String(localized: "Bottom Right")
        }
    }

    /// At the screen's upper edge AppKit can report exactly maxY. CGRect.contains excludes it.
    /// Use the same closed bounds when arming the corner and after the hover delay.
    static func containsPointer(_ point: CGPoint, in region: CGRect) -> Bool {
        !region.isEmpty && point.x >= region.minX && point.x <= region.maxX
            && point.y >= region.minY && point.y <= region.maxY
    }

    /// AppKit coordinates start at the bottom left and may be negative on external displays.
    func target(on screen: CGRect) -> CGRect? {
        guard self != .off, screen.width >= 4, screen.height >= 4 else { return nil }
        let right = self == .bottomRight || self == .topRight
        let top = self == .topLeft || self == .topRight
        return CGRect(x: right ? screen.maxX - 4 : screen.minX,
                      y: top ? screen.maxY - 4 : screen.minY, width: 4, height: 4)
    }
}
