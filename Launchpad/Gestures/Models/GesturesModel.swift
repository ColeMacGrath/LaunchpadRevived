import Foundation
import Observation

/// Tracks one pinch from first contact to release. Keeps no contact history.
@Observable final class GesturesModel {
    private var origin: ContactSummary?
    private var ignored = false
    private var closing: Bool?
    private var previous = 0.0
    @ObservationIgnored private var releaseProgress = 0.0
    private var lastTime = 0.0

    /// Ends the current gesture when the pad goes away or a stale frame arrives.
    func finish(cancelled: Bool = true) -> Pinch? {
        defer {
            origin = nil
            closing = nil
            ignored = false
            previous = 0
            releaseProgress = 0
            lastTime = 0
        }
        guard let closing else { return nil }
        return Pinch(phase: cancelled ? .cancelled : .ended, closing: closing, progress: cancelled ? 0 : releaseProgress)
    }

    /// Rejects swipes and jitter before beginning. A reversal follows the fingers back to zero.
    func consume(_ frame: ContactSummary) -> Pinch? {
        guard frame.time.isFinite, frame.time > lastTime else { return finish() }
        if lastTime > 0, frame.time - lastTime > 1.5 { return finish() }
        guard frame.fingers == 4 || frame.fingers == 5 else { return finish(cancelled: frame.fingers != 0) }
        guard frame.x.isFinite, frame.y.isFinite, (0...1).contains(frame.radius),
            (-0.1...1.1).contains(frame.x), (-0.1...1.1).contains(frame.y)
        else { return finish() }
        let elapsed = frame.time - lastTime
        lastTime = frame.time
        guard !ignored else { return nil }
        guard let start = origin else {
            origin = frame
            return nil
        }
        if start.fingers != frame.fingers {
            if let closing {
                if frame.fingers < start.fingers {
                    let end = finish(cancelled: false)
                    ignored = true
                    return end
                }
                origin = ContactSummary(
                    fingers: frame.fingers, x: frame.x, y: frame.y,
                    radius: frame.radius - (closing ? 1 : -1) * previous * 0.16, time: frame.time)
            } else {
                origin = frame
            }
            return nil
        }
        let delta = frame.radius - start.radius
        let drift = hypot(frame.x - start.x, frame.y - start.y)
        let swiping = drift > 0.035 && drift > abs(delta) * 2.2
        guard let closing else {
            if swiping {
                ignored = true
                return nil
            }
            guard abs(delta) >= 0.025 else { return nil }
            self.closing = delta > 0
            origin = frame
            return Pinch(phase: .began, closing: delta > 0, progress: 0)
        }
        let target = max(0, min(1, (closing ? delta : -delta) / 0.16))
        let step = min(0.25, max(0.05, elapsed * 6))
        previous += min(step, max(-step, target - previous))
        // Desktop actions require real displacement at lift, even if the animation is still catching up.
        releaseProgress = swiping ? 0 : min(target, previous)
        return Pinch(phase: .changed, closing: closing, progress: previous)
    }
}
