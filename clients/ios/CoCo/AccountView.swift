import SwiftUI

struct AccountView: View {
    @Environment(DroneDreamAccount.self) private var account
    @Environment(TaskStore.self) private var store
    @State private var email = ""
    @State private var password = ""
    var body: some View {
        @Bindable var account = account
        Form {
            if let user = account.user {
                Section("DroneDream account") {
                    Text(user.email ?? "Signed in")
                    if !account.models.isEmpty {
                        Picker("Model", selection: $account.selectedModelID) {
                            ForEach(account.models) { model in Text(model.display_name).tag(model.id) }
                        }
                    }
                    Button("Refresh models") { Task { await account.restore() } }.disabled(account.busy)
                    Button("Sign out on this iPhone", role: .destructive) { store.stopGeneration(); account.signOut() }
                }
            } else {
                Section {
                    TextField("Email", text: $email).textContentType(.username).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("Password", text: $password).textContentType(.password)
                    Button("Sign in") {
                        let credential = password; password = ""
                        Task { await account.signIn(email: email, password: credential) }
                    }.disabled(account.busy || email.isEmpty || password.isEmpty)
                } header: { Text("Use your DroneDream account") } footer: {
                    Text("Use an existing email and password. If you normally use a social login, set a password in DroneDream first.")
                }
            }
            if account.busy { ProgressView("Connecting…") }
            if let issue = account.issue { Text(issue).font(.footnote).foregroundStyle(.secondary) }
            Section {
                Text("CoCo shares DroneDream’s model service and allowance. Sending a message sends recent chat text and instructions to that service. Provider keys stay on the server.")
                Text("Chats, files and follow-ups stay on this iPhone. Signing out does not delete them. No cross-device sync yet.")
            }.font(.footnote).foregroundStyle(.secondary)
        }
        .navigationTitle("DroneDream account").navigationBarTitleDisplayMode(.inline)
    }
}
