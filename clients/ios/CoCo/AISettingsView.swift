import SwiftUI

struct AISettingsView: View {
    @Environment(AISettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var configuration = AIConfiguration()
    @State private var newKey = ""
    @State private var issue: String?

    var body: some View {
        Form {
            Section {
                Toggle("Use personal connection", isOn: $configuration.enabled)
                Menu("Choose endpoint") {
                    Button("OpenAI") { configuration.endpoint = "https://api.openai.com/v1/chat/completions"; newKey = "" }
                    Button("DeepSeek") { configuration.endpoint = "https://api.deepseek.com/chat/completions"; newKey = "" }
                }
                TextField("HTTPS Chat Completions URL", text: $configuration.endpoint, axis: .vertical)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                TextField("Model ID", text: $configuration.model).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .accessibilityIdentifier("ai-model")
                SecureField("New API key", text: $newKey).textInputAutocapitalization(.never).autocorrectionDisabled()
            } header: { Text("Personal connection") } footer: {
                Text("When enabled, this replaces the DroneDream model connection. Messages and instructions go directly to the endpoint you choose when you send. Provider API charges apply. Keys stay in this iPhone’s Keychain. Files stay local; only text you insert is sent. No connection test runs on Save.")
            }
            Section {
                TextEditor(text: $configuration.instructions).frame(minHeight: 120).accessibilityLabel("Personal instructions")
                Picker("Replies", selection: $configuration.responseStyle) {
                    Text("Concise").tag("Concise"); Text("Detailed").tag("Detailed")
                }
            }
            header: { Text("Personal instructions") }
            footer: { Text("These preferences also apply to your DroneDream model replies.") }
            Section {
                Button("Remove saved keys", role: .destructive) {
                    do { try settings.disconnect(); configuration = settings.configuration; newKey = "" }
                    catch { issue = error.localizedDescription }
                }
            }
        }
        .navigationTitle("AI connection").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
                do { try settings.save(configuration, newKey: newKey); newKey = ""; dismiss() }
                catch { issue = error.localizedDescription }
            }
        } }
        .onAppear { configuration = settings.configuration }
        .onChange(of: configuration.endpoint) { newKey = "" }
        .alert("Couldn’t save connection", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
            Button("OK") { issue = nil }
        } message: { Text(issue ?? "") }
    }
}
