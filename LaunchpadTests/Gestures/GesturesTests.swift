import Testing


/// Offline sequences use invented, normalized contacts.
struct GesturesTests {
    private func frame(_ count: Int, _ radius: Double, _ index: Int, x: Double = 0.5) -> ContactSummary {
        ContactSummary(fingers: count, x: x, y: 0.45, radius: radius, time: 1 + Double(index) * 0.02)
    }

    @Test(arguments: [4, 5], [true, false])
    func `A pinch follows the fingers in both directions`(fingers: Int, closing: Bool) throws {
        let model = GesturesModel()
        let sign = closing ? 1.0 : -1.0
        #expect(model.consume(frame(fingers, 0.24, 0)) == nil)
        let begin = try #require(model.consume(frame(fingers, 0.24 + sign * 0.03, 1)))
        #expect(begin.phase == .began)
        #expect(begin.closing == closing)
        for i in 1...10 {
            let radius = 0.24 + sign * (0.03 + Double(i) * 0.016)
            let update = try #require(model.consume(frame(fingers, radius, 1 + i)))
            #expect(abs(update.progress - Double(i) / 10) < 0.0001)
        }
        let reversal = try #require(model.consume(frame(fingers, 0.24 + sign * 0.14, 12)))
        #expect(reversal.progress < 1)
        #expect(model.consume(frame(0, 0, 13))?.phase == .ended)
        #expect(model.finish() == nil)
    }

    @Test func `Swiping and ordinary zoom never start a pinch`() {
        let model = GesturesModel()
        for n in [1, 2, 3, 6] {
            #expect(model.consume(frame(n, 0.25, 0)) == nil)
            #expect(model.consume(frame(n, 0.1, 1)) == nil)
        }
        #expect(model.consume(frame(4, 0.2, 1)) == nil)
        #expect(model.consume(frame(4, 0.19, 2, x: 0.6)) == nil)
        #expect(model.consume(frame(4, 0.05, 3, x: 0.65)) == nil)
    }

    @Test(arguments: [4, 5], [true, false])
    func `Desktop release follows actual displacement despite smoothing`(fingers: Int, closing: Bool) throws {
        let model = GesturesModel()
        let sign = closing ? 1.0 : -1.0
        for index in 0...6 {
            _ = model.consume(frame(fingers, 0.25 + sign * 0.025 * Double(index), index))
        }
        let reversal = try #require(model.consume(frame(fingers, 0.25, 7)))
        #expect(reversal.progress > 0.30)
        let end = try #require(model.consume(frame(0, 0, 8)))
        #expect(end.phase == .ended)
        #expect(end.progress == 0)
    }

    @Test(arguments: [0.0, 0.35])
    func `A late downward swipe cannot commit a desktop spread`(drop: Double) throws {
        let model = GesturesModel()
        for index in 0...6 {
            let t = Double(index) / 6
            _ = model.consume(ContactSummary(fingers: 4, x: 0.5, y: 0.6 - drop * t * t,
                                             radius: 0.10 + 0.15 * t, time: 1 + 0.12 * t))
        }
        let end = try #require(model.consume(frame(0, 0, 7)))
        #expect(end.phase == .ended)
        #expect((end.progress >= 0.30) == (drop == 0))
    }

    @Test func `A fifth finger does not jump the grid or begin a second gesture`() throws {
        let model = GesturesModel()
        _ = model.consume(frame(4, 0.3, 1))
        _ = model.consume(frame(4, 0.25, 2))
        let before = model.consume(frame(4, 0.21, 3))
        #expect(model.consume(frame(5, 0.3, 4)) == nil)
        let same = try #require(model.consume(frame(5, 0.30, 5)))
        let initial = try #require(before)
        #expect(abs(same.progress - initial.progress) < 1e-12)
        #expect(model.consume(frame(4, 0.1, 6))?.phase == .ended)
        #expect(model.consume(frame(4, 0.3, 7)) == nil)
    }

    @Test(arguments: [0, 2, 100])
    func `Stale, corrupt and out of order frames cancel`(index: Int) {
        let model = GesturesModel()
        _ = model.consume(frame(4, 0.3, 0))
        _ = model.consume(frame(4, 0.2, 1))
        #expect(model.consume(frame(4, index == 2 ? .nan : 0.1, index))?.phase == .cancelled)
    }

    @Test(arguments: [0, 100])
    func `Delayed or replayed releases cancel a desktop spread`(index: Int) {
        let model = GesturesModel()
        _ = model.consume(frame(4, 0.1, 0))
        _ = model.consume(frame(4, 0.2, 1))
        _ = model.consume(frame(4, 0.35, 2))
        #expect(model.consume(frame(0, 0, index))?.phase == .cancelled)
    }
}
