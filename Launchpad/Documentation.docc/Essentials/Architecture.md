# Architecture

The App layer joins two independent flows and owns the grid process.

LaunchpadApp runs as an accessory. AppKit handles application lifetime and the Finder reopen event. SwiftUI draws the settings window. The window is created on demand. The system login item starts the same app.

Before installing corners or starting the trackpad, the controller checks for another running copy with the same bundle identifier. The second copy exits without changing the first copy’s preferences. Debug and Release still have distinct identities. Enable pinch in only one of them.

Gestures reduces built-in trackpad frames to direction and progress. Settings observes login state, presents the setup guide and checks for gesture conflicts while its window is open. Neither flow imports the other.

Grid validates the enclosing signature, opens the bundled Launchpad Grid executable and owns its input pipe. Each record contains an unsigned 32-bit phase and direction tag, an unsigned 32-bit progress value scaled to 100000, and an unsigned 64-bit monotonic timestamp in microseconds. The controller and renderer share a native little-endian clock. A separate tag requests manual display. Closing the stream ends the renderer.

LaunchpadGrid keeps the existing Objective-C layout, search, folders and animation. Its nonopaque window uses an AppKit visual effect behind the layer host. The blur follows visibility without reading pixels. Two cost-limited caches use actual image row sizes. Large icons have a 24 MiB target and small icons have a 3 MiB target. These are eviction hints, not process limits.

## Icon appearance

The sandboxed grid resolves the system icon configuration on the main thread at startup and on entry. A fixed-size IconServices descriptor supplies an identifier for the resolved appearance and tint. The serial image queue uses an immutable snapshot. Both the large and miniature bitmaps come from the same native image. Calendar uses its date provider in the same render path.

Before decoding the catalog, the storage queue compares the saved identifier with the current one. A mismatch invalidates only the image columns. The original rows must remain in place because the app catalog joins them by item ID. At runtime the grid also discards obsolete layer and memory cache contents. A request counter prevents an old render or SQLite read from replacing a newer icon. No periodic timer or system settings writes are involved.
