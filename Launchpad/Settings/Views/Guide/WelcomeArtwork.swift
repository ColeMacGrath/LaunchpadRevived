import AppKit
import SwiftUI

/// Render the actual icons from this Mac. The build carries no copies of other apps' artwork.
struct WelcomeArtwork: View {
    private struct Satellite: Identifiable {
        let id: String
        let x, y, angle: Double
        let image: NSImage

        init(_ title: String, _ x: Double, _ y: Double, _ angle: Double) {
            id = title
            self.x = x
            self.y = y
            self.angle = angle
            let root = "/System/Applications/"
            image = NSWorkspace.shared.icon(forFile: root + title + ".app")
        }
    }

    private let satellites = [
        Satellite("Music", -151, -70, -12), Satellite("Maps", -221, 12, -9),
        Satellite("Messages", -119, 67, 9), Satellite("Photos", 124, -75, 9),
        Satellite("Notes", 221, -8, 11), Satellite("Mail", 146, 70, -9),
    ]

    var body: some View {
        ZStack {
            Ellipse().fill(RadialGradient(colors: [.blue.opacity(0.14), .clear],
                                          center: .center, startRadius: 0, endRadius: 172))
                .frame(width: 404, height: 235)
            ForEach([-10, 10], id: \.self) { angle in
                Ellipse().stroke(.blue.opacity(0.31), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 6]))
                    .frame(width: angle < 0 ? 380 : 436, height: angle < 0 ? 146 : 164)
                    .rotationEffect(.degrees(Double(angle)))
            }
            ForEach(satellites) { item in
                Image(nsImage: item.image).resizable().frame(width: 70, height: 70)
                    .shadow(color: .black.opacity(0.13), radius: 7, y: 7)
                    .rotationEffect(.degrees(item.angle)).offset(x: item.x, y: item.y)
            }
            Image(nsImage: NSApplication.shared.applicationIconImage).resizable()
                .frame(width: 166, height: 166).shadow(color: .black.opacity(0.15), radius: 15, y: 14)
        }
        .frame(width: 540, height: 250)
        .accessibilityHidden(true)
    }
}
