import SwiftUI

struct AccountView: View {
    @Environment(DroneDreamAccount.self) private var account
    @Environment(TaskStore.self) private var store
    @State private var signingOut = false

    var body: some View {
        @Bindable var account = account
        Form {
            Section("Account") {
                Text(account.user?.email ?? "Signed in")
                Link("Account help", destination: WebsiteLinks.help)
            }
            Section("DroneDream models") {
                if !account.models.isEmpty {
                    Picker("Model", selection: $account.selectedModelID) {
                        ForEach(account.models) { Text($0.display_name).tag($0.id) }
                    }
                }
                Button("Refresh models") { Task { await account.restore() } }.disabled(account.busy)
                if account.busy { ProgressView("Connecting…") }
                if let issue = account.issue { Text(issue).font(.footnote).foregroundStyle(.red) }
            }
            Section {
                Button("Sign out", role: .destructive) { signingOut = true }.accessibilityIdentifier("sign-out")
            } footer: { Text("Your chats stay on this iPhone, under this account.") }
        }.navigationTitle("DroneDream account").navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Sign out on this iPhone?", isPresented: $signingOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { store.stopGeneration(); store.saveDraft(); account.signOut() }
                    .accessibilityIdentifier("confirm-sign-out")
            }
    }
}
