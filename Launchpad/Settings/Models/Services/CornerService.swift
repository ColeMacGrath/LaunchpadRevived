import AppKit

/// Click-through entry and exit regions. No global event monitor, input capture or polling.
final class CornerService {
    private var panels: [NSPanel] = []

    /// Cancels pending work before changing screen layout, sleeping or disabling a corner.
    func stop() {
        for panel in panels {
            (panel.contentView as? CornerView)?.cancel()
            panel.orderOut(nil)
            panel.contentView = nil
        }
        panels.removeAll()
    }

    /// Keep a nonactivating region in each Space without taking keyboard focus or clicks.
    func install(_ corner: HotCorner, open: @escaping () -> Void) {
        stop()
        guard corner != .off else { return }
        for screen in NSScreen.screens {
            guard let frame = corner.target(on: screen.frame) else { continue }
            let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.level = .init(rawValue: NSWindow.Level.statusBar.rawValue + 1)
            panel.isOpaque = false
            panel.backgroundColor = NSColor(white: 0, alpha: 0.005)
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
            panel.isExcludedFromWindowsMenu = true
            let view = CornerView(frame: NSRect(origin: .zero, size: frame.size))
            view.panel = panel
            view.open = open
            view.armed = !HotCorner.containsPointer(NSEvent.mouseLocation, in: frame)
            view.setAccessibilityElement(false)
            view.addTrackingArea(NSTrackingArea(rect: view.bounds, options: [.activeAlways, .mouseEnteredAndExited],
                                                owner: view, userInfo: nil))
            panel.contentView = view
            panels.append(panel)
            panel.orderFrontRegardless()
        }
    }
}

/// Wait briefly for an intentional hover, then require an exit before a second activation.
private final class CornerView: NSView {
    weak var panel: NSPanel?
    var open: (() -> Void)?
    var armed = true
    private var dwell: Task<Void, Never>?

    func cancel() {
        dwell?.cancel()
        dwell = nil
    }

    override func mouseEntered(with event: NSEvent) {
        guard armed, NSEvent.pressedMouseButtons == 0 else { return }
        armed = false
        dwell = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(140)) } catch { return }
            guard !Task.isCancelled, let self, let window = self.panel, window.isVisible,
                HotCorner.containsPointer(NSEvent.mouseLocation, in: window.frame),
                NSEvent.pressedMouseButtons == 0 else { return }
            open?()
        }
    }

    override func mouseExited(with event: NSEvent) {
        cancel()
        armed = true
    }
}
