import KeyboardShortcuts
import NoSignalConfig
import SwiftUI

/// Laid out like System Settings: labels on the left, controls on the right.
/// A setting config.toml manages stays visible but cannot be changed, the way
/// System Settings shows a setting a configuration profile manages
struct SettingsView: View {
    @ObservedObject var store: ConfigStore
    @State private var launchAtLogin = LoginItem.isOn

    var body: some View {
        Form {
            if store.state != .absent {
                configSection
            }
            Section {
                hotkey("Disconnect all external displays", name: .disconnectAll, key: .disconnect)
                hotkey("Connect all external displays", name: .connectAll, key: .connect)
            }
            Section {
                // A custom binding, so reading back the real status does not
                // trigger another register or unregister
                Toggle("Open at Login", isOn: Binding(
                    get: { launchAtLogin },
                    set: {
                        LoginItem.set($0, openSettingsIfBlocked: true)
                        launchAtLogin = LoginItem.isOn
                    }
                ))
                .disabled(store.manages(.launchAtLogin))
            } footer: {
                loginItemFooter
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(store.$state) { _ in launchAtLogin = LoginItem.isOn }
    }

    @ViewBuilder
    private func hotkey(_ title: String, name: KeyboardShortcuts.Name, key: Config.Key) -> some View {
        if store.manages(key) {
            // The recorder cannot be disabled, so show the hotkey as a read-only value
            LabeledContent(title) {
                Text(KeyboardShortcuts.getShortcut(for: name)?.description ?? "None")
                    .foregroundStyle(.secondary)
            }
            .help("Managed by config.toml")
        } else {
            KeyboardShortcuts.Recorder(title, name: name)
        }
    }

    @ViewBuilder
    private var loginItemFooter: some View {
        if store.manages(.launchAtLogin) {
            if LoginItem.needsApproval {
                // The file asks for it, but the user switched it off in System Settings.
                // NoSignal does not fight that switch
                Text("config.toml turns this on, but it is off in System Settings › General › Login Items")
                    .foregroundStyle(.orange)
            } else if let wanted = store.config?.launchAtLogin, wanted != LoginItem.isOn {
                Text("config.toml turns this \(wanted ? "on" : "off"), but macOS did not accept the change. See the system log")
                    .foregroundStyle(.orange)
            }
        } else if LoginItem.needsApproval {
            Text("Allow NoSignal in System Settings › General › Login Items")
                .foregroundStyle(.orange)
        }
    }

    private var configSection: some View {
        Section {
            HStack(alignment: .firstTextBaseline) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.config?.managed.isEmpty == false
                             ? "Some settings are managed by a config file"
                             : "Config file")
                        Text((store.url.path as NSString).abbreviatingWithTildeInPath)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                } icon: {
                    Image(systemName: "doc.badge.gearshape")
                }
                Spacer()
                Button("Open") { NSWorkspace.shared.open(store.url) }
            }
            ForEach(store.problems, id: \.self) { problem in
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
