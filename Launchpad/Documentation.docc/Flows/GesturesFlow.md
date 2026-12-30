# Gestures

The private bridge accepts the built-in trackpad only. A generation number rejects queued callbacks after stopping. The model ignores translation and small changes in spread. A fifth finger rebases the gesture without jumping. Release settles the grid. Corrupt or stale summaries cancel it.

The bridge never posts events or modifies system settings. Turn off both Apps and Show Desktop under Trackpad → More Gestures. The system can act on the same contacts independently. A gesture that starts inside the grid stays there. A spread that starts outside the grid reveals the desktop on release. Pinching a revealed desktop restores windows before the next pinch can open the grid. A fresh gesture is required for each step.

When fewer than four contacts remain, the reader ends the gesture once. It waits for all contacts to lift before accepting another gesture. Putting a finger back down while closing the grid cannot start Show Desktop.

The sandboxed grid checks WindowManager metadata without screen capture and uses a fixed private CoreDock action. A desktop gesture must reach 30 percent in both the last animation sample and the actual displacement at release, end within three seconds and have the same desktop state at both checks. If the hand mostly slides across the trackpad, the release reports zero progress. Cancellation and timeouts do not toggle the desktop. Only the grid animation follows fingers continuously. The keyboard shortcut still works independently.

## Mission Control and Spaces

macOS still handles system swipes. The grid opens on the active Space as a transient window so Mission Control and App Exposé can hide it while arranging windows. Switching away from the grid’s Space dismisses it and cancels any unfinished pinch. A Space change on another display leaves the grid alone if its Space remains active. The separate icon drag window can still cross Spaces.

If a downward pinch shows all windows for one app, check App Exposé in System Settings → Trackpad → More Gestures. Choose a three-finger swipe if available, or turn off that swipe. Launchpad cannot reserve four fingers for itself.
