import Foundation
import ServiceManagement

public enum LoginItem {
    /// Registers the app to open at login. Does nothing outside an app bundle.
    public static func setEnabled(_ on: Bool) {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        let service = SMAppService.mainApp
        do {
            if on, service.status != .enabled { try service.register() }
            if !on, service.status == .enabled { try service.unregister() }
        } catch {
            NSLog("still here: login item: \(error.localizedDescription)")
        }
    }
}
