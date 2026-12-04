import SwiftUI

struct LoginView: View {
    private enum Mode { case signIn, register, code }
    @Environment(DroneDreamAccount.self) private var account
    @Environment(\.colorScheme) private var colorScheme
    @State private var mode = Mode.signIn
    @State private var email = ""
    @State private var password = ""
    @State private var code = ""
    @State private var codeSent = false
    @State private var showPassword = false
    @FocusState private var focus: Field?
    private enum Field { case email, password, code }

    private var title: String { mode == .register ? "Create your account" : "Welcome to CoCo" }
    private var actionTitle: String {
        switch mode {
        case .signIn: "Sign in"
        case .register: "Create account"
        case .code: codeSent ? "Verify & sign in" : "Send sign-in code"
        }
    }
    private var actionForeground: Color { colorScheme == .dark ? .black : .white }
    private var canSubmit: Bool {
        let value = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return !account.busy && value.contains("@") && (mode == .code ? (!codeSent || code.count >= 6) : !password.isEmpty)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        RobotArtwork(listening: false).frame(height: 110).accessibilityHidden(true)
                        Text(title).font(.system(.title, design: .rounded, weight: .bold))
                            .multilineTextAlignment(.center)
                        Text("One account for CoCo and DroneDream.")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }.padding(.top, 24)
                    VStack(spacing: 0) {
                        TextField("Email", text: $email).textContentType(.username).keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .focused($focus, equals: .email).submitLabel(.next)
                            .onSubmit { focus = mode == .code ? .code : .password }
                            .accessibilityIdentifier("auth-email").padding(16)
                            .disabled(account.busy || codeSent)
                        if mode != .code {
                            Divider().padding(.horizontal, 16)
                            HStack {
                                Group {
                                    if showPassword { TextField("Password", text: $password) }
                                    else { SecureField("Password", text: $password) }
                                }.textContentType(mode == .register ? .newPassword : .password)
                                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                                    .focused($focus, equals: .password).submitLabel(.go)
                                    .onSubmit { submit() }.accessibilityIdentifier("auth-password")
                                Button(showPassword ? "Hide password" : "Show password", systemImage: showPassword ? "eye.slash" : "eye") { showPassword.toggle() }
                                    .labelStyle(.iconOnly).font(.system(size: 20)).frame(width: 44, height: 44)
                            }.padding(.leading, 16).padding(.trailing, 8).padding(.vertical, 6)
                        } else if codeSent {
                            Divider().padding(.horizontal, 16)
                            TextField("Email code", text: $code).textContentType(.oneTimeCode).keyboardType(.numberPad)
                                .focused($focus, equals: .code).accessibilityIdentifier("auth-code").padding(16)
                        }
                    }.font(.body).background(Color("Surface"), in: .rect(cornerRadius: 18))
                    if let issue = account.issue {
                        Label(issue, systemImage: "exclamationmark.circle")
                            .font(.footnote).foregroundStyle(.red).frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("auth-error")
                    }
                    if let notice = account.notice {
                        Label(notice, systemImage: "envelope").font(.footnote).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("auth-notice")
                    }
                    Button(action: submit) {
                        HStack(spacing: 10) {
                            if account.busy { ProgressView().tint(actionForeground) }
                            Text(account.busy ? "Please wait…" : actionTitle).font(.body.weight(.semibold))
                        }.frame(maxWidth: .infinity).frame(minHeight: 54)
                            .foregroundStyle(actionForeground)
                            .background(Color("AccentColor").opacity(canSubmit || account.busy ? 1 : 0.55), in: .rect(cornerRadius: 18))
                    }.buttonStyle(.plain).disabled(!canSubmit).accessibilityIdentifier("auth-submit")
                    VStack(spacing: 4) {
                        Button(mode == .register ? "Already have an account? Sign in" : "Create an account") {
                            changeMode(mode == .register ? .signIn : .register)
                        }.frame(minHeight: 44).accessibilityIdentifier("auth-switch")
                        Button(mode == .code ? "Use a password" : "Sign in with an email code") {
                            changeMode(mode == .code ? .signIn : .code)
                        }.font(.subheadline).frame(minHeight: 44).accessibilityIdentifier("auth-use-code")
                        NavigationLink("Need help signing in?") { SignInHelpView() }
                            .font(.footnote).frame(minHeight: 44)
                    }.disabled(account.busy)
                    Link("Privacy & data", destination: WebsiteLinks.privacy)
                        .font(.caption).foregroundStyle(.secondary).frame(minHeight: 44)
                }.padding(.horizontal, 28).padding(.bottom, 24).frame(maxWidth: 480)
                    .frame(maxWidth: .infinity)
            }.scrollDismissesKeyboard(.interactively).background(Color("Background"))
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityIdentifier("auth-screen")
        }
    }

    private func changeMode(_ value: Mode) {
        mode = value; password = ""; code = ""; codeSent = false
        account.issue = nil; account.notice = nil; focus = nil
    }
    private func submit() {
        guard canSubmit else { return }
        focus = nil
        Task {
            switch mode {
            case .signIn: await account.signIn(email: email, password: password)
            case .register: await account.register(email: email, password: password)
            case .code:
                if codeSent { await account.verifyCode(email: email, code: code) }
                else { codeSent = await account.sendCode(email: email) }
            }
            if account.authenticated || account.notice != nil { password = "" }
        }
    }
}

struct SignInHelpView: View {
    var body: some View {
        Form {
            Section("Your account") {
                Text("Use the same email as your DroneDream account.")
                Text("Use an email code if you forgot your password or normally sign in with Google or GitHub.")
            }
            Section("Email confirmation") {
                Text("New accounts must confirm their email before signing in. Check your inbox and spam folder.")
                Link("Account help", destination: WebsiteLinks.help)
            }
        }.navigationTitle("Sign-in help").navigationBarTitleDisplayMode(.inline)
    }
}
