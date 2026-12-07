import AppKit
import ControlBoxCore
import SwiftUI
import UniformTypeIdentifiers

struct SettingsPane: View {
    @Bindable private var settings = AppSettings.shared
    @State private var statusMessage: String?
    @State private var statusIsError = false
    @State private var pendingImport: PendingImport?

    private let website = URL(string: "https://whitesticker.github.io/controlbox/")!

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $settings.hideDockIcon) {
                        SettingsRowLabel(
                            "Hide Dock icon",
                            "Stays in the menu bar."
                        )
                    }
                }

                Section {
                    HStack(spacing: 12) {
                        Button("Export JSON…", action: exportConfig)
                        Button("Import JSON…", action: pickImportFile)
                    }
                    if let statusMessage {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundStyle(statusIsError ? .red : .secondary)
                    }
                } header: {
                    Text("Configuration")
                } footer: {
                    Text("Exports devices, profiles, shortcuts, Night Shift, Control Center, and Mac pane settings as JSON. Importing replaces current settings and relaunches Control Box.")
                }

                Section {
                    LabeledContent("Version", value: version)
                    Link("Website", destination: website)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .alert(
                "Import Configuration?",
                isPresented: Binding(
                    get: { pendingImport != nil },
                    set: { if !$0 { pendingImport = nil } }
                ),
                presenting: pendingImport
            ) { item in
                Button("Import & Relaunch", role: .destructive) {
                    applyImport(item)
                }
                Button("Cancel", role: .cancel) {
                    pendingImport = nil
                }
            } message: { item in
                Text("Replace current Control Box settings with \(item.backup.entries.count) saved entries from “\(item.fileName)” and relaunch?")
            }
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    private func exportConfig() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "ControlBox-settings.json"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let backup = ConfigBackup.capture(from: .standard, appVersion: version)
            let data = try backup.encodeJSON()
            try data.write(to: url, options: .atomic)
            statusIsError = false
            statusMessage = "Exported \(backup.entries.count) settings to \(url.lastPathComponent)."
        } catch {
            statusIsError = true
            statusMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    private func pickImportFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            let backup = try ConfigBackup.decodeJSON(data)
            pendingImport = PendingImport(fileName: url.lastPathComponent, backup: backup)
        } catch {
            statusIsError = true
            statusMessage = "Couldn’t read backup: \(error.localizedDescription)"
        }
    }

    private func applyImport(_ item: PendingImport) {
        pendingImport = nil
        item.backup.apply(to: .standard)
        relaunchApp()
    }

    private func relaunchApp() {
        let bundlePath = Bundle.main.bundleURL.path
        let pid = ProcessInfo.processInfo.processIdentifier
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            "-c",
            "while kill -0 \(pid) 2>/dev/null; do sleep 0.1; done; open \"$1\"",
            "--",
            bundlePath
        ]
        try? process.run()
        AppQuit.quitNow()
    }
}

private struct PendingImport {
    let fileName: String
    let backup: ConfigBackup
}
