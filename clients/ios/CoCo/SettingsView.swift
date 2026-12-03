import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(AISettings.self) private var ai
    @Environment(DroneDreamAccount.self) private var account
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink { AccountView() } label: { Label("DroneDream account", systemImage: "person.crop.circle") }
                    NavigationLink { AISettingsView() } label: { Label("AI connection", systemImage: "sparkles") }
                    NavigationLink { VoiceSettingsView() } label: { Label("Voice & reading", systemImage: "speaker.wave.2") }
                    Button("Microphone & speech", systemImage: "mic") {
                        openURL(URL(string: UIApplication.openSettingsURLString)!)
                    }
                    LabeledContent("Appearance", value: "System")
                    LabeledContent("Text size", value: "System")
                }
                Section("About") {
                    LabeledContent("Mode", value: (ai.configuration.enabled ? ai.isReady : account.isReady) ? "Connected AI" : "On this iPhone")
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                    NavigationLink("Open-source licenses") { LicensesView() }
                    Link("Source & license", destination: URL(string: "https://github.com/ChiZhang-805/CoCo")!)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
