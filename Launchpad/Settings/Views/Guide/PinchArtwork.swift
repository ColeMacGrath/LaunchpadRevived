import SwiftUI

/// A single pinch and spread demonstration. This illustration never reads device input.
struct PinchArtwork: View {
    var demonstrate = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var closed = false
    private let dots: [CGPoint] = [
        .init(x: -42, y: -7), .init(x: -9, y: -34), .init(x: 30, y: -21), .init(x: 19, y: 33),
    ]

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13)
                .fill(LinearGradient(colors: [.white, Color(white: 0.88)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(.gray.opacity(0.55)))
                .background(RoundedRectangle(cornerRadius: 13).fill(.gray).offset(y: 3))
                .shadow(color: .blue.opacity(0.19), radius: 14, y: 10)
            ForEach(dots.indices, id: \.self) { index in
                Circle().fill(.blue.gradient)
                    .frame(width: 19, height: 19)
                    .background(Circle().fill(.blue.opacity(0.16)).padding(-4))
                    .scaleEffect(closed ? 0.82 : 1)
                    .offset(x: dots[index].x * (closed ? 0.47 : 1), y: dots[index].y * (closed ? 0.47 : 1))
            }
        }
        .frame(width: 177, height: 115)
        .accessibilityHidden(true)
        .task(id: reduceMotion) {
            closed = false
            guard demonstrate, !reduceMotion else { return }
            do {
                try await Task.sleep(for: .milliseconds(420))
                withAnimation(.easeInOut(duration: 0.92)) { closed = true }
                try await Task.sleep(for: .milliseconds(1550))
                withAnimation(.easeInOut(duration: 0.92)) { closed = false }
            } catch { return }
        }
    }
}
