import Foundation
import Observation
import Security

struct ManagedModel: Codable, Identifiable, Equatable, Sendable {
    let provider: String
    let model: String
    let display_name: String
    let enabled: Bool
    let assistant_enabled: Bool
    var id: String { provider + ":" + model }
}

actor DroneDreamAPI {
    static let shared = DroneDreamAPI()
    static var origin: String {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--network-fixture") { return "http://127.0.0.1:8766" }
        #endif
        return "https://yggabfynndpzymlqvnim.supabase.co"
    }
    // Public client identifier, not a provider or service-role secret.
    static let publishableKey = "sb_publishable_wtY-RPU-YQasRjHIK30Zmw_U1bTMYqW"
    func request(_ path: String, body: Data? = nil, token: String? = nil, idempotencyKey: String? = nil) async throws -> Data {
        guard path.hasPrefix("/auth/v1/") || path.hasPrefix("/functions/v1/model-gateway/") else { throw AIError.malformed }
        var request = URLRequest(url: URL(string: Self.origin + path)!)
        request.httpMethod = body == nil ? "GET" : "POST"
        request.httpBody = body
        request.setValue(Self.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token { request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization") }
        if let idempotencyKey { request.setValue(idempotencyKey, forHTTPHeaderField: "Idempotency-Key") }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 90; config.timeoutIntervalForResource = 180
        config.httpShouldSetCookies = false
        let session = URLSession(configuration: config, delegate: AIRedirectGuard(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AIError.malformed }
        guard (200...299).contains(http.statusCode) else {
            // Map known auth codes, never display raw server payloads or credentials.
            if path.hasPrefix("/auth/v1/") {
                let failure = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
                throw AuthFailure(code: failure?["error_code"] as? String ?? failure?["code"] as? String ?? "unknown", status: http.statusCode)
            }
            if http.statusCode == 401 || http.statusCode == 403 { throw AIError.configuration("Sign-in or model access was refused. Check your DroneDream account and permissions.") }
            if http.statusCode == 402 { throw AIError.configuration("Your DroneDream model allowance is unavailable. Check your account balance.") }
            if http.statusCode == 429 { throw AIError.configuration("Too many requests. Wait a moment before trying again.") }
            throw AIError.http(http.statusCode)
        }
        guard data.count < 2_000_000 else { throw AIError.malformed }
        return data
    }
}

@MainActor @Observable
final class DroneDreamAccount {
    struct User: Codable, Sendable { let id: UUID; let email: String? }
    private struct Session: Codable, Sendable { let access_token: String; let refresh_token: String; let expires_at: Double; let user: User }
    private struct Tokens: Decodable, Sendable { let access_token: String; let refresh_token: String; let expires_in: Double; let user: User }
    private struct Envelope<T: Decodable>: Decodable { let data: T }
    private struct Catalog: Decodable { let models: [ManagedModel] }
    private struct Grant: Decodable { let grant: String; let managed_model: String; let gateway_base_url: String }
    private var session: Session?
    private var renewal: Task<String, Error>?
    private var revision = 0
    private let vaultService: String
    private(set) var models: [ManagedModel] = []
    private(set) var busy = false
    private(set) var authenticated = false
    private(set) var restoring = true
    var notice: String?
    var selectedModelID = "" {
        didSet { UserDefaults.standard.set(selectedModelID, forKey: vaultService + ".model") }
    }
    var issue: String?
    var user: User? { session?.user }
    var selectedModel: ManagedModel? { models.first { $0.id == selectedModelID } ?? models.first }
    var isReady: Bool { authenticated && user != nil && selectedModel != nil }

    init() {
        let testing = ProcessInfo.processInfo.arguments.contains("--ui-testing")
        vaultService = testing ? "com.chizhang.cocobot.account-test" : "com.chizhang.cocobot.account"
        if testing && ProcessInfo.processInfo.arguments.contains("--reset") { SecItemDelete(vaultQuery as CFDictionary) }
        selectedModelID = UserDefaults.standard.string(forKey: vaultService + ".model") ?? ""
        var query = vaultQuery; query[kSecReturnData as String] = true; query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data {
            session = try? JSONDecoder().decode(Session.self, from: data)
        }
    }

    func signIn(email: String, password: String) async {
        guard !busy else { return }
        busy = true; issue = nil; notice = nil
        defer { busy = false }
        let currentRevision = revision
        do {
            let body = try JSONEncoder().encode(["email": email.trimmingCharacters(in: .whitespacesAndNewlines), "password": password])
            let data = try await DroneDreamAPI.shared.request("/auth/v1/token?grant_type=password", body: body)
            guard revision == currentRevision else { return }
            let tokens = try JSONDecoder().decode(Tokens.self, from: data)
            try persist(tokens)
            authenticated = true
            try await loadModels()
        } catch { handle(error) }
    }

    func restore() async {
        guard !busy else { return }
        guard session != nil else { restoring = false; return }
        busy = true
        defer { busy = false; restoring = false }
        let currentRevision = revision
        do {
            let token = try await accessToken()
            let data = try await DroneDreamAPI.shared.request("/auth/v1/user", token: token)
            let verified = try JSONDecoder().decode(User.self, from: data)
            guard revision == currentRevision, verified.id == session?.user.id else { throw CancellationError() }
            authenticated = true
            issue = nil
            try await loadModels()
        } catch { handle(error) }
    }

    func register(email: String, password: String) async {
        guard !busy else { return }
        busy = true; issue = nil; notice = nil
        defer { busy = false }
        let currentRevision = revision
        do {
            let body = try JSONEncoder().encode(["email": email.trimmingCharacters(in: .whitespacesAndNewlines), "password": password])
            let data = try await DroneDreamAPI.shared.request("/auth/v1/signup", body: body)
            guard revision == currentRevision else { return }
            if let tokens = try? JSONDecoder().decode(Tokens.self, from: data) {
                try persist(tokens); authenticated = true
                try await loadModels()
            } else { notice = "Check your email to confirm, then sign in." }
        } catch { handle(error) }
    }

    func sendCode(email: String) async -> Bool {
        guard !busy else { return false }
        busy = true; issue = nil; notice = nil
        defer { busy = false }
        do {
            struct Request: Encodable { let email: String; let create_user = false }
            let body = try JSONEncoder().encode(Request(email: email.trimmingCharacters(in: .whitespacesAndNewlines)))
            _ = try await DroneDreamAPI.shared.request("/auth/v1/otp", body: body)
            notice = "Check your email for a sign-in code or link."
            return true
        } catch { handle(error); return false }
    }

    func verifyCode(email: String, code: String) async {
        guard !busy else { return }
        busy = true; issue = nil; notice = nil
        defer { busy = false }
        let currentRevision = revision
        do {
            let body = try JSONEncoder().encode(["email": email.trimmingCharacters(in: .whitespacesAndNewlines), "token": code.trimmingCharacters(in: .whitespacesAndNewlines), "type": "email"])
            let data = try await DroneDreamAPI.shared.request("/auth/v1/verify", body: body)
            guard revision == currentRevision else { return }
            try persist(JSONDecoder().decode(Tokens.self, from: data)); authenticated = true
            try await loadModels()
        } catch { handle(error) }
    }

    private func handle(_ error: Error) {
        if error is CancellationError { return }
        if let failure = error as? AuthFailure, failure.endsSession { clearSession() }
        if let urlError = error as? URLError {
            issue = urlError.code == .notConnectedToInternet ? "You’re offline. Reconnect and try again." : "Couldn’t reach sign-in. Please try again."
        } else { issue = error.localizedDescription }
    }

    private func clearSession() {
        revision += 1; renewal?.cancel(); renewal = nil
        authenticated = false; session = nil; models = []; selectedModelID = ""
        SecItemDelete(vaultQuery as CFDictionary)
    }

    func signOut() {
        revision += 1; renewal?.cancel(); renewal = nil
        let token = session?.access_token
        let status = SecItemDelete(vaultQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { issue = "Couldn’t clear this sign-in from Keychain."; return }
        authenticated = false; session = nil; models = []; selectedModelID = ""; issue = nil; notice = nil
        if let token { Task { _ = try? await DroneDreamAPI.shared.request("/auth/v1/logout?scope=local", body: Data("{}".utf8), token: token) } }
    }

    func reply(messages: [AIRequestMessage], requestID: UUID) async throws -> String {
        guard let model = selectedModel, let owner = user?.id else { throw AIError.configuration("Sign in to DroneDream and choose an available model.") }
        let currentRevision = revision
        let token = try await accessToken()
        try Task.checkCancellation()
        guard revision == currentRevision, owner == user?.id else { throw CancellationError() }
        let body = try JSONEncoder().encode(["scope": "assistant", "provider": model.provider, "model": model.model, "scope_reference": "coco:" + requestID.uuidString])
        let data = try await DroneDreamAPI.shared.request("/functions/v1/model-gateway/grants", body: body, token: token)
        let grant = try JSONDecoder().decode(Envelope<Grant>.self, from: data).data
        guard grant.gateway_base_url == DroneDreamAPI.origin + "/functions/v1/model-gateway", revision == currentRevision else { throw AIError.malformed }
        try Task.checkCancellation()
        struct Request: Encodable { let model: String; let messages: [AIRequestMessage]; let stream = false }
        let payload = try JSONEncoder().encode(Request(model: grant.managed_model, messages: messages))
        let completion = try await DroneDreamAPI.shared.request("/functions/v1/model-gateway/chat/completions", body: payload, token: grant.grant, idempotencyKey: requestID.uuidString)
        guard revision == currentRevision, owner == user?.id else { throw CancellationError() }
        struct Completion: Decodable {
            struct Choice: Decodable { struct Message: Decodable { let content: String? }; let message: Message }
            let choices: [Choice]
        }
        guard let text = try JSONDecoder().decode(Completion.self, from: completion).choices.first?.message.content, !text.isEmpty else { throw AIError.empty }
        return text
    }

    private func loadModels() async throws {
        let currentRevision = revision
        let token = try await accessToken()
        let data = try await DroneDreamAPI.shared.request("/functions/v1/model-gateway/models", token: token)
        guard revision == currentRevision else { return }
        models = try JSONDecoder().decode(Envelope<Catalog>.self, from: data).data.models.filter { $0.enabled && $0.assistant_enabled }
        if !models.contains(where: { $0.id == selectedModelID }) { selectedModelID = models.first?.id ?? "" }
        if models.isEmpty { throw AIError.configuration("No assistant models are enabled for this service.") }
    }

    private func accessToken() async throws -> String {
        guard let session else { throw AIError.configuration("Sign in to your DroneDream account.") }
        if session.expires_at > Date.now.timeIntervalSince1970 + 60 { return session.access_token }
        if let renewal { return try await renewal.value }
        let currentRevision = revision
        let task = Task<String, Error> {
            let body = try JSONEncoder().encode(["refresh_token": session.refresh_token])
            let data = try await DroneDreamAPI.shared.request("/auth/v1/token?grant_type=refresh_token", body: body)
            guard revision == currentRevision else { throw CancellationError() }
            let tokens = try JSONDecoder().decode(Tokens.self, from: data)
            guard tokens.user.id == session.user.id else { throw AIError.configuration("The account identity changed. Sign in again.") }
            try persist(tokens)
            return tokens.access_token
        }
        renewal = task
        defer { if revision == currentRevision { renewal = nil } }
        do { return try await task.value }
        catch { handle(error); throw error }
    }

    private var vaultQuery: [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: vaultService, kSecAttrAccount as String: "session"] }
    private func persist(_ tokens: Tokens) throws {
        guard !tokens.access_token.isEmpty, !tokens.refresh_token.isEmpty, tokens.expires_in > 0 else { throw AIError.malformed }
        let candidate = Session(access_token: tokens.access_token, refresh_token: tokens.refresh_token,
                                expires_at: Date.now.timeIntervalSince1970 + tokens.expires_in, user: tokens.user)
        let data = try JSONEncoder().encode(candidate)
        let attributes: [String: Any] = [kSecValueData as String: data, kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        var status = SecItemUpdate(vaultQuery as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var item = vaultQuery; attributes.forEach { item[$0.key] = $0.value }; status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw AIError.configuration("Couldn’t save this sign-in to Keychain.") }
        session = candidate
    }
}
