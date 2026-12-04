import Foundation
import Observation
import Security

struct AIConfiguration: Codable, Equatable, Sendable {
    var endpoint = "https://api.openai.com/v1/chat/completions"
    var model = ""
    var instructions = ""
    var responseStyle = "Concise"
    var enabled = false

    func validatedURL() throws -> URL {
        guard let parts = URLComponents(string: endpoint), parts.scheme == "https",
              let host = parts.host, !host.isEmpty, parts.user == nil, parts.password == nil,
              parts.query == nil, parts.fragment == nil, !parts.path.isEmpty,
              let url = parts.url else { throw AIError.configuration("Enter a full HTTPS Chat Completions URL without credentials or query parameters.") }
        guard !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIError.configuration("Enter a model ID supported by your provider.")
        }
        return url
    }
}

@MainActor @Observable
final class AISettings {
    private static var resetOwners: Set<UUID> = []
    private(set) var configuration: AIConfiguration
    private var hasSavedKey = false
    private let defaults: UserDefaults
    private let storageKey: String
    private let service: String

    init(ownerID: UUID) {
        let testing = ProcessInfo.processInfo.arguments.contains("--ui-testing")
        defaults = testing ? UserDefaults(suiteName: "com.chizhang.cocobot.ui-tests")! : .standard
        storageKey = "ai.configuration.v1." + ownerID.uuidString
        service = (testing ? "com.chizhang.cocobot.ai-test." : "com.chizhang.cocobot.ai.") + ownerID.uuidString
        if testing && ProcessInfo.processInfo.arguments.contains("--reset"), Self.resetOwners.insert(ownerID).inserted {
            defaults.removeObject(forKey: storageKey)
        }
        configuration = defaults.data(forKey: storageKey).flatMap { try? JSONDecoder().decode(AIConfiguration.self, from: $0) } ?? AIConfiguration()
        hasSavedKey = (try? self.key()) != nil
    }

    var isReady: Bool { configuration.enabled && !configuration.model.isEmpty && hasSavedKey }

    func key() throws -> String {
        var query = baseQuery(configuration.endpoint)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data,
              let value = String(data: data, encoding: .utf8), !value.isEmpty else {
            throw AIError.configuration("Add your API key in Profile → AI connection.")
        }
        return value
    }

    func save(_ candidate: AIConfiguration, newKey: String) throws {
        if candidate.enabled { _ = try candidate.validatedURL() }
        let key = newKey.trimmingCharacters(in: .whitespacesAndNewlines)
        // Keys are bound to the exact endpoint. Changing host never reuses an old key.
        if !key.isEmpty {
            let query = baseQuery(candidate.endpoint)
            let attributes: [String: Any] = [kSecValueData as String: Data(key.utf8), kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
            let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
            if status == errSecItemNotFound {
                var item = query; attributes.forEach { item[$0.key] = $0.value }
                guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw AIError.configuration("The key could not be saved to Keychain.") }
            } else if status != errSecSuccess { throw AIError.configuration("The key could not be updated in Keychain.") }
        }
        if candidate.enabled {
            var query = baseQuery(candidate.endpoint); query[kSecReturnData as String] = true
            var result: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { throw AIError.configuration("Enter an API key for this endpoint before enabling AI.") }
        }
        let encoded = try JSONEncoder().encode(candidate)
        defaults.set(encoded, forKey: storageKey)
        configuration = candidate
        hasSavedKey = (try? self.key()) != nil
    }

    func disconnect() throws {
        // Remove every key saved by CoCo, including previously selected endpoints.
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw AIError.configuration("The saved key could not be removed.") }
        var updated = configuration; updated.enabled = false
        try save(updated, newKey: "")
    }

    private func baseQuery(_ endpoint: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: endpoint]
    }
}
