import KeyboardShortcuts
import NoSignalConfig
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: ConfigStore
    @State private var launchAtLogin = LoginItem.isOn

    var body: some View {
        Form {
            hotkey("Disconnect all external displays:", name: .disconnectAll, key: .disconnect)
            hotkey("Connect all external displays:", name: .connectAll, key: .connect)
            if store.manages(.launchAtLogin) {
                LabeledContent("Open at Login") {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(LoginItem.isOn ? "On" : "Off")
                        managedNote
                        if LoginItem.needsApproval {
                            Text("Allow NoSignal in System Settings › General › Login Items")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                }
            } else {
                // A custom binding, so reading back the real status does not
                // trigger another register or unregister
                Toggle("Open at Login", isOn: Binding(
                    get: { launchAtLogin },
                    set: {
                        LoginItem.set($0, openSettingsIfBlocked: true)
                        launchAtLogin = LoginItem.isOn
                    }
                ))
            }
            configSection
        }
        .padding(20)
        .frame(width: 460)
        .onReceive(store.$state) { _ in launchAtLogin = LoginItem.isOn }
    }

    @ViewBuilder
    private func hotkey(_ title: String, name: KeyboardShortcuts.Name, key: Config.Key) -> some View {
        if store.manages(key) {
            LabeledContent(title) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(KeyboardShortcuts.getShortcut(for: name)?.description ?? "None")
                    managedNote
                }
            }
        } else {
            KeyboardShortcuts.Recorder(title, name: name)
        }
    }

    private var managedNote: some View {
        Text("Managed by config file")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var configSection: some View {
        let path = (store.url.path as NSString).abbreviatingWithTildeInPath
        if store.state != .absent {
            Divider()
            HStack {
                Text("Config file: \(path)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Spacer()
                Button("Open") { NSWorkspace.shared.open(store.url) }
                    .controlSize(.small)
            }
            ForEach(store.problems, id: \.self) { problem in
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
