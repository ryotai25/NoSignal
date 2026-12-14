import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @State private var launchAtLogin = Self.isLoginItemOn

    // .requiresApproval means the item is registered but switched off in
    // System Settings, so the toggle stays on and the user is sent there
    private static var isLoginItemOn: Bool {
        let status = SMAppService.mainApp.status
        return status == .enabled || status == .requiresApproval
    }

    var body: some View {
        Form {
            KeyboardShortcuts.Recorder("Disconnect all external displays:", name: .disconnectAll)
            KeyboardShortcuts.Recorder("Connect all external displays:", name: .connectAll)
            // A custom binding, so reading back the real status does not
            // trigger another register or unregister
            Toggle("Open at Login", isOn: Binding(
                get: { launchAtLogin },
                set: { setLaunchAtLogin($0) }
            ))
        }
        .padding(20)
        .frame(width: 420)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("NoSignal: %@", String(describing: error))
        }
        if enabled && SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
        launchAtLogin = Self.isLoginItemOn
    }
}
