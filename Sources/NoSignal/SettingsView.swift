import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            KeyboardShortcuts.Recorder("Disconnect all external displays:", name: .disconnectAll)
            KeyboardShortcuts.Recorder("Connect all external displays:", name: .connectAll)
            Toggle("Launch at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { enabled in
                    do {
                        if enabled {
                            try SMAppService.mainApp.register()
                        } else {
                            try SMAppService.mainApp.unregister()
                        }
                    } catch {
                        NSLog("NoSignal: %@", String(describing: error))
                    }
                    launchAtLogin = SMAppService.mainApp.status == .enabled
                }
        }
        .padding(20)
        .frame(width: 420)
    }
}
