import CoreGraphics
import Foundation
import Testing

/// No system preferences, monitors or live windows are needed.
struct HotCornerTests {
    @Test func disabledHasNoRegion() {
        #expect(HotCorner.off.target(on: CGRect(x: 0, y: 0, width: 900, height: 600)) == nil)
        #expect(HotCorner(rawValue: "invalid") == nil)
    }

    @Test func negativeDisplayOrigin() {
        let screen = CGRect(x: -1200, y: -300, width: 1200, height: 800)
        #expect(HotCorner.topLeft.target(on: screen)?.origin == CGPoint(x: -1200, y: 496))
        #expect(HotCorner.topRight.target(on: screen)?.origin == CGPoint(x: -4, y: 496))
        #expect(HotCorner.bottomLeft.target(on: screen)?.origin == CGPoint(x: -1200, y: -300))
        #expect(HotCorner.bottomRight.target(on: screen)?.origin == CGPoint(x: -4, y: -300))
    }

    @Test func exactScreenEdgesRemainInsideDuringDwell() throws {
        for screen in [CGRect(x: 0, y: 0, width: 1710, height: 1112),
                       CGRect(x: -1440, y: -300, width: 1440, height: 900)] {
            let corners: [(HotCorner, CGPoint)] = [
                (.topLeft, CGPoint(x: screen.minX, y: screen.maxY)),
                (.topRight, CGPoint(x: screen.maxX, y: screen.maxY)),
                (.bottomLeft, CGPoint(x: screen.minX, y: screen.minY)),
                (.bottomRight, CGPoint(x: screen.maxX, y: screen.minY)),
            ]
            for (corner, point) in corners {
                let region = try #require(corner.target(on: screen))
                #expect(HotCorner.containsPointer(point, in: region))
                #expect(HotCorner.containsPointer(CGPoint(x: region.midX, y: region.midY), in: region))
            }
        }
    }

    @Test func outsideOrInvalidPointerDoesNotActivate() throws {
        let region = try #require(HotCorner.topLeft.target(on: CGRect(x: 0, y: 0, width: 1710, height: 1112)))
        for point in [CGPoint(x: 4.01, y: 1112), CGPoint(x: 0, y: 1107.99), CGPoint(x: -0.01, y: 1112),
                      CGPoint(x: 0, y: 1112.01), CGPoint(x: CGFloat.nan, y: 1112)] {
            #expect(!HotCorner.containsPointer(point, in: region))
        }
        #expect(!HotCorner.containsPointer(.zero, in: .zero))
    }
}
