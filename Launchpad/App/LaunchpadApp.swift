import AppKit
import SwiftUI

/// AppKit owns the accessory lifecycle so there is no automatic window, Dock icon or status item at login.
@main final class LaunchpadApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let settings = SettingsModel(login: SystemLogin())
    private let gestures = GesturesModel()
    private let pad: any Trackpad = BuiltInTrackpad()
    private let grid = Grid()
    private let corners = CornerService()
    private let preferences = SystemPreferences()
    private var window: NSWindow?
    private var activeSession = true
    private var wantsPinch = false

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = LaunchpadApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let loginItem = event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
            || event?.paramDescriptor(forKeyword: keyAELaunchedAsLogInItem) != nil
        if anotherCopyIsRunning {
            if !loginItem && event != nil {
                let alert = NSAlert()
                alert.messageText = String(localized: "Launchpad is already running")
                alert.informativeText = String(localized: "Quit the other copy of Launchpad before opening this one.")
                alert.addButton(withTitle: String(localized: "Close"))
                NSApp.activate()
                alert.runModal()
            }
            NSApp.terminate(nil)
            return
        }
        let center = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
            NSWorkspace.screensDidSleepNotification,
        ] {
            center.addObserver(self, selector: #selector(suspend), name: name, object: nil)
        }
        for name in [
            NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification,
            NSWorkspace.screensDidWakeNotification,
        ] {
            center.addObserver(self, selector: #selector(resume), name: name, object: nil)
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(refreshCorners), name: NSApplication.didChangeScreenParametersNotification,
            object: nil)
        settings.corner = HotCorner(rawValue: UserDefaults.standard.string(forKey: "HotCorner") ?? "") ?? .off
        refreshCorners()
        grid.stopped = { [weak self] in
            guard let self else { return }
            self.stopPad()
            self.settings.problem = String(localized: "The grid closed. Turn pinch back on to restart it.")
        }
        let defaults = UserDefaults.standard
        let presentation = settings.initialPresentation(
            completed: defaults.bool(forKey: "SetupCompleted"),
            hasPreferences: defaults.object(forKey: "PinchEnabled") != nil || defaults.object(forKey: "HotCorner") != nil,
            background: loginItem || (event == nil && settings.enabled))
        if defaults.bool(forKey: "PinchEnabled") { changeListening(true) }
        switch presentation {
        case .background: break
        case .guide:
            settings.showGuide()
            manage()
        case .settings: manage()
        }
    }

    // Check before installing corners or opening the trackpad. Debug has its own bundle identifier.
    private var anotherCopyIsRunning: Bool {
        guard let identifier = Bundle.main.bundleIdentifier else { return false }
        let current = NSRunningApplication.current
        return NSRunningApplication.runningApplications(withBundleIdentifier: identifier).contains { other in
            guard !other.isTerminated, other.processIdentifier != current.processIdentifier else { return false }
            // Prefer an established instance. Break simultaneous starts consistently.
            return other.isFinishedLaunching || other.processIdentifier < current.processIdentifier
        }
    }

    private func changeCorner(_ corner: HotCorner) {
        settings.corner = corner
        UserDefaults.standard.set(corner.rawValue, forKey: "HotCorner")
        refreshCorners()
    }

    @objc private func refreshCorners() {
        corners.install(activeSession ? settings.corner : .off) { [weak self] in
            self?.showGrid()
        }
    }

    private func changeListening(_ enabled: Bool) {
        wantsPinch = enabled
        UserDefaults.standard.set(enabled, forKey: "PinchEnabled")
        if !enabled {
            stopPad()
            grid.stop()
            settings.problem = nil
            return
        }
        guard activeSession, !settings.listening else { return }
        do {
            try grid.start()
            settings.listening = pad.start { [weak self] summary in
                guard let self, let pinch = self.gestures.consume(summary) else { return }
                self.grid.send(pinch)
            }
            settings.problem =
                settings.listening
                ? nil : String(localized: "Built-in trackpad unavailable. You can still open the grid here.")
            if !settings.listening { grid.stop() }
        } catch { settings.problem = error.localizedDescription }
    }

    private func stopPad() {
        if let cancel = gestures.finish() { grid.send(cancel) }
        pad.stop()
        settings.listening = false
    }

    @objc private func suspend() {
        activeSession = false
        corners.stop()
        stopPad()
    }

    @objc private func resume() {
        guard !activeSession else { return }
        activeSession = true
        refreshCorners()
        if wantsPinch { changeListening(true) }
    }

    private func showGrid() {
        guard activeSession else { return }
        do {
            try grid.start()
            window?.close()
            grid.send(nil)
        } catch { settings.problem = error.localizedDescription }
    }

    private func manage() {
        settings.refresh()
        if window == nil {
            preferences.start { [weak self] status in self?.settings.system = status }
            let content = SettingsView(
                model: settings, changeListening: { [weak self] in self?.changeListening($0) },
                changeCorner: { [weak self] in self?.changeCorner($0) },
                showGrid: { [weak self] in self?.showGrid() }, quit: { NSApp.terminate(nil) },
                finishGuide: { [weak self] apply in self?.finishGuide(apply) })
            let panel = NSWindow(contentViewController: NSHostingController(rootView: content))
            panel.delegate = self
            panel.title = "Launchpad"
            panel.styleMask = [.titled, .closable]
            panel.isReleasedWhenClosed = false
            panel.center()
            window = panel
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    /// On return from System Settings, read current values even if no notification arrived.
    func windowDidBecomeKey(_ notification: Notification) {
        settings.refresh()
        settings.system = preferences.read()
    }

    func windowWillClose(_ notification: Notification) {
        preferences.stop()
        // Closing setup discards the draft just like Set Up Later.
        if settings.guide != nil { finishGuide(false) }
        window = nil
    }

    private func finishGuide(_ apply: Bool) {
        guard let guide = settings.guide else { return }
        if apply {
            settings.system = preferences.read()
            if let issue = guide.firstIssue(settings.system) {
                guide.page = issue
                return
            }
            if guide.pinch != settings.listening { changeListening(guide.pinch) }
            guard !guide.pinch || settings.listening else { guide.page = .pinch; return }
            if settings.corner != guide.corner { changeCorner(guide.corner) }
            if guide.originalLogin != guide.login { settings.setLogin(guide.login) }
        }
        UserDefaults.standard.set(true, forKey: "SetupCompleted")
        settings.guide = nil
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        manage()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        preferences.stop()
        corners.stop()
        stopPad()
        grid.stop()
    }
}
