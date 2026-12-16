// Christmas fridge proof of concept (Dec 2026): keeps the Google AI Studio key for Direct Free Cloud mode.
// The key Robbie pastes is stored in the iOS Keychain on this phone only. If the Keychain is empty,
// an optional GEMINI_API_KEY in the built Info.plist is used, which can come from an untracked local
// build setting. No key is committed, logged, or shown on screen.

import Foundation
import Security

enum FridgeGeminiKeyStore {
    private static let service = "com.collective.vision.fridgepoc.gemini"
    private static let account = "api-key"

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    /// Saves the key, or deletes it when blank. Returns false if the Keychain refused.
    @discardableResult
    static func save(_ key: String) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        _ = SecItemDelete(baseQuery as CFDictionary)
        guard !trimmed.isEmpty else { return true }
        var query = baseQuery
        query[kSecValueData as String] = Data(trimmed.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    static func loadFromKeychain() -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !key.isEmpty else { return nil }
        return key
    }

    /// Optional key from the built Info.plist (build setting GEMINI_API_KEY in an untracked local config).
    static func loadFromInfoPlist(info: [String: Any]? = Bundle.main.infoDictionary) -> String? {
        guard let raw = info?["GEMINI_API_KEY"] as? String else { return nil }
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // An unset build setting stays as "$(GEMINI_API_KEY)".
        guard !key.isEmpty, !key.contains("$(") else { return nil }
        return key
    }

    enum Source: Equatable { case keychain, buildSetting, none }

    static func currentKey() -> (key: String?, source: Source) {
        if let key = loadFromKeychain() { return (key, .keychain) }
        if let key = loadFromInfoPlist() { return (key, .buildSetting) }
        return (nil, .none)
    }
}
