import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(TaskStore.self) private var store
    @Environment(DroneDreamAccount.self) private var account
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var importing = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Account & AI") {
                    NavigationLink { AccountView() } label: { Label("DroneDream account", systemImage: "person.crop.circle") }
                    NavigationLink { AISettingsView() } label: { Label("AI connection", systemImage: "sparkles") }
                }
                Section("Preferences") {
                    NavigationLink { VoiceSettingsView() } label: { Label("Voice & reading", systemImage: "speaker.wave.2") }
                    Button("Microphone & speech", systemImage: "mic") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                    LabeledContent("Appearance", value: "System")
                    LabeledContent("Text size", value: "System")
                }
                if store.hasEarlierChats {
                    Section("On this iPhone") {
                        Button("Import earlier chats", systemImage: "square.and.arrow.down") { importing = true }
                    }
                }
                Section("About CoCo") {
                    Link("CoCo website", destination: WebsiteLinks.coco)
                    Link("Help & support", destination: WebsiteLinks.help)
                    Link("Privacy & data", destination: WebsiteLinks.privacy)
                    NavigationLink("Open-source licenses") { LicensesView() }
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                }
            }.navigationTitle("Profile").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
                .confirmationDialog("Import chats saved before sign-in into this account?", isPresented: $importing, titleVisibility: .visible) {
                    Button("Import my earlier chats") { Task { await store.importEarlierChats() } }
                } message: { Text("Only import your own chats. The original file is kept; sample tasks and simulated replies are excluded.") }
        }
    }
}
