import SwiftUI

/// The display and its picker share a selection, either a setup draft or the live preference.
struct CornerArtwork: View {
    @Binding var selection: HotCorner

    var compact = false

    var body: some View {
        let scale: CGFloat = compact ? 0.45 : 1
        let diameter: CGFloat = compact ? 13 : 21
        ZStack {
            RoundedRectangle(cornerRadius: 13)
                .fill(LinearGradient(colors: [.blue, .cyan.opacity(0.64), .orange.opacity(0.58), .indigo, .blue],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    Canvas { context, size in
                        for i in 0..<3 {
                            var path = Path()
                            let y = 44 + Double(i) * 25
                            path.move(to: .init(x: 0, y: y))
                            path.addCurve(to: .init(x: size.width, y: y - 20),
                                          control1: .init(x: 65, y: y + 43),
                                          control2: .init(x: 170, y: y + 56))
                            path.addLine(to: .init(x: size.width, y: size.height))
                            path.addLine(to: .init(x: 0, y: size.height))
                            context.fill(path, with: .color([Color.indigo, .blue, .indigo][i].opacity(0.78)))
                        }
                    }.clipShape(RoundedRectangle(cornerRadius: 13))
                }
                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color(white: 0.13), lineWidth: 5))
                .overlay(alignment: .top) {
                    Capsule().fill(Color(white: 0.13)).frame(width: 48, height: 9)
                }
                .overlay(alignment: .bottom) {
                    Capsule().fill(.gray.gradient).frame(width: 277, height: 6).offset(y: 5)
                }
                .shadow(color: .black.opacity(0.2), radius: 12, y: 8)
                .frame(width: 253, height: 145)
                .scaleEffect(scale)
            ForEach(HotCorner.allCases.filter { $0 != .off }) { corner in
                let chosen = selection == corner
                Button {
                    selection = chosen ? .off : corner
                } label: {
                    Circle().fill(chosen ? Color.blue : Color.white).frame(width: diameter, height: diameter)
                        .overlay {
                            if chosen {
                                Image(systemName: "checkmark")
                                    .font(.system(size: compact ? 8 : 11, weight: .bold)).foregroundStyle(.white)
                            }
                        }
                        .overlay(Circle().stroke(.white.opacity(chosen ? 1 : 0.55), lineWidth: compact ? 2 : 3))
                        .shadow(color: .black.opacity(0.28), radius: 4)
                        .frame(width: compact ? 28 : 36, height: compact ? 28 : 36).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel(corner.label)
                .accessibilityAddTraits(chosen ? .isSelected : [])
                .offset(x: scale * (corner == .topLeft || corner == .bottomLeft ? -116 : 116),
                        y: scale * (corner == .topLeft || corner == .topRight ? -62 : 62))
            }
        }
        .frame(width: 253 * scale, height: 145 * scale)
    }
}
