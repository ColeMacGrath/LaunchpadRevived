import ServiceManagement

/// Login state belongs to macOS and is read again when Settings opens.
protocol Login {
    var status: SMAppService.Status { get }
    func setEnabled(_ enabled: Bool) throws
}

/// Registers only this app, never a daemon or a privileged helper.
struct SystemLogin: Login {
    var status: SMAppService.Status { SMAppService.mainApp.status }

    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            if status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            } else if status != .enabled {
                try SMAppService.mainApp.register()
            }
        } else if status == .enabled || status == .requiresApproval {
            try SMAppService.mainApp.unregister()
        }
    }
}
