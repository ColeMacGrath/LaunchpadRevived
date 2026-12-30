import Foundation

/// Isolates the undocumented device interface from the recognizer.
protocol Trackpad {
    func start(_ receive: @escaping @MainActor (ContactSummary) -> Void) -> Bool
    func stop()
}

/// The Objective-C bridge drops ordinary touches before dispatching to the main queue.
struct BuiltInTrackpad: Trackpad {
    func start(_ receive: @escaping @MainActor (ContactSummary) -> Void) -> Bool {
        StartTrackpad { fingers, x, y, radius, time in
            MainActor.assumeIsolated {
                receive(ContactSummary(fingers: fingers, x: x, y: y, radius: radius, time: time))
            }
        }
    }

    func stop() { StopTrackpad() }
}
