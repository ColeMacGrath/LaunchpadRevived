import AppKit
import CoreFoundation

/// Only the visible settings window uses this read-only service. No distributed messages or polling.
final class SystemPreferences: NSObject {
    private let spotlight = UserDefaults(suiteName: "com.apple.spotlight")
    private let dock = UserDefaults(suiteName: "com.apple.dock")
    private let appsKey = "trackpadAppBrowseEnabled"
    private let desktopKey = "showDesktopGestureEnabled"
    private let keys: [HotCorner: String] = [
        .topLeft: "wvous-tl-corner", .topRight: "wvous-tr-corner",
        .bottomLeft: "wvous-bl-corner", .bottomRight: "wvous-br-corner",
    ]
    private var registrations: [(UserDefaults, String)] = []
    private var receive: ((SetupStatus) -> Void)?

    /// Only accept actual Booleans for the gesture switches.
    private func flag(_ value: Any?) -> Bool? {
        guard let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else { return nil }
        return number.boolValue
    }

    func read() -> SetupStatus {
        var status = SetupStatus(apps: flag(spotlight?.object(forKey: appsKey)),
                                 desktop: flag(dock?.object(forKey: desktopKey)))
        for (corner, key) in keys {
            if let value = dock?.object(forKey: key) as? NSNumber,
                CFGetTypeID(value) == CFNumberGetTypeID(), let code = Int(value.stringValue) {
                status.assignments[corner] = code
            }
        }
        return status
    }

    /// An existing window may be reopened several times. Register each key once.
    func start(_ handler: @escaping (SetupStatus) -> Void) {
        stop()
        receive = handler
        if let spotlight { registrations.append((spotlight, appsKey)) }
        if let dock {
            for key in [desktopKey] + Array(keys.values) { registrations.append((dock, key)) }
        }
        for (store, key) in registrations {
            // KVO requires a nullable C context. No pointer is provided or dereferenced.
            unsafe store.addObserver(self, forKeyPath: key, options: [], context: nil)
        }
        handler(read())
    }

    func stop() {
        receive = nil
        for (store, key) in registrations { store.removeObserver(self, forKeyPath: key) }
        registrations.removeAll()
    }

    nonisolated override func observeValue(
        forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?,
        context: UnsafeMutableRawPointer?
    ) {
        // Do not transfer KVO objects across actors. Re-read only the six known settings.
        Task { @MainActor [weak self] in
            guard let self, let receive else { return }
            receive(read())
        }
    }

    /// Pin the target to Apple's system bundle and use only fixed, local destinations.
    static func open(_ destination: SetupDestination) async throws {
        let settings = URL(filePath: "/System/Applications/System Settings.app")
        guard let url = URL(string: destination.link) else { throw CocoaError(.fileReadInvalidFileName) }
        _ = try await NSWorkspace.shared.open([url], withApplicationAt: settings, configuration: .init())
    }
}
