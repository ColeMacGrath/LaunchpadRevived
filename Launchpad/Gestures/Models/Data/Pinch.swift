import Foundation

/// A single anonymous measurement in normalized trackpad coordinates, or zero fingers on release.
nonisolated struct ContactSummary: Sendable, Equatable {
    let fingers: Int
    let x, y, radius, time: Double
}

/// Only direction and progress cross into the grid process.
nonisolated struct Pinch: Sendable, Equatable {
    enum Phase: UInt32, Sendable { case began, changed, ended, cancelled }
    let phase: Phase
    let closing: Bool
    /// Smoothed animation progress during a gesture, or the desktop action limit on release.
    let progress: Double
}
