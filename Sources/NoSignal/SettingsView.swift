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
            // Only when there is something to say: a problem, or settings the file manages
            if !store.problems.isEmpty || store.config?.managed.isEmpty == false {
                configSection
            }
            Section {
                hotkey(Self.disconnectTitle, name: .disconnectAll, key: .disconnect)
                hotkey(Self.connectTitle, name: .connectAll, key: .connect)
            } footer: {
                hotkeysFooter.frame(maxWidth: .infinity, alignment: .leading)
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
                VStack(alignment: .leading, spacing: 4) { loginItemFooter }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Section {
                HStack {
                    Text("Version \(Self.version)")
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                    Spacer()
                    // NoSignal has no main menu, so the Quit menu item's ⌘Q lives here too
                    Button("Quit") { NSApp.terminate(nil) }
                        .keyboardShortcut("q")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(store.$state) { _ in launchAtLogin = LoginItem.isOn }
    }

    /// Set by make from the git tags
    private static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"

    private static let disconnectTitle = "Disconnect all external displays"
    private static let connectTitle = "Connect all external displays"

    /// Worded like the note System Settings shows next to a setting a profile manages
    private func managedNote(_ text: String) -> some View {
        Label(text, systemImage: "doc.badge.gearshape")
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var hotkeysFooter: some View {
        switch (store.manages(.disconnect), store.manages(.connect)) {
        case (true, true): managedNote("These settings are configured by config.toml")
        case (true, false): managedNote("“\(Self.disconnectTitle)” is configured by config.toml")
        case (false, true): managedNote("“\(Self.connectTitle)” is configured by config.toml")
        case (false, false): EmptyView()
        }
    }

    @ViewBuilder
    private func hotkey(_ title: String, name: KeyboardShortcuts.Name, key: Config.Key) -> some View {
        if store.manages(key) {
            // The recorder cannot be disabled, so show the hotkey as a read-only value
            LabeledContent(title) {
                Text(KeyboardShortcuts.getShortcut(for: name)?.description ?? "None")
                    .foregroundStyle(.secondary)
            }
        } else {
            KeyboardShortcuts.Recorder(title, name: name)
        }
    }

    @ViewBuilder
    private var loginItemFooter: some View {
        if store.manages(.launchAtLogin) {
            managedNote("This setting is configured by config.toml")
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
                        Text("Config file")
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
