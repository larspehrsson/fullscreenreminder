import Foundation
import ServiceManagement

/// Opening at login: the app itself as a login item, through `SMAppService` (macOS 13+). It is
/// listed in System Settings › General › Login Items, where it can be switched off, and nothing
/// is written to `~/Library/LaunchAgents` (a launch agent there is what security tools flag as
/// persistence).
enum LaunchAtLoginManager {
    private static var service: SMAppService { .mainApp }

    /// On as far as the app goes, including when the user has still to allow it in System Settings.
    static func isEnabled() -> Bool {
        switch service.status {
        case .enabled, .requiresApproval:
            return true
        default:
            return false
        }
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try service.register()
            if service.status == .requiresApproval {
                // Switched off for this app in System Settings before: only the user can allow it again.
                SMAppService.openSystemSettingsLoginItems()
            }
        } else if service.status == .enabled || service.status == .requiresApproval {
            try service.unregister()
        }
    }

    /// Older versions started at login with a launch agent in `~/Library/LaunchAgents`. Removes
    /// it, and makes the app a login item in its place, so the setting stays on.
    static func replaceOldLaunchAgent() {
        let label = Bundle.main.bundleIdentifier ?? "com.fullscreenreminder.app"
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/LaunchAgents/\(label).plist")
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              plist["Label"] as? String == label
        else { return }

        // Registered first, so that if it fails the old agent still starts the app at login.
        do {
            try setEnabled(true)
            try FileManager.default.removeItem(at: url)
        } catch {
            NSLog("FullscreenReminder: replacing the old launch agent failed: \(error.localizedDescription)")
        }
    }
}
