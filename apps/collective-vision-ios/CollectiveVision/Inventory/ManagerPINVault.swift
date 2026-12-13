import Foundation
import Security
import CommonCrypto

/// Device-local fallback verifier stored in Keychain with this-device-only
/// accessibility. This is not online organization account authentication.
struct ManagerPINVault {
    private let service = "com.collectivevision.manager-pin"
    private let account: String
    init(account: String) { self.account = account }

    private struct Credential: Codable {
        var managerID: String
        var salt: Data
        var verifier: Data
        var failedAttempts: Int
        var lockedUntil: Date?
    }

    func isEnrolled() -> Bool { loadCredential() != nil }

    func enroll(managerID: String, pin: String) throws {
        guard !isEnrolled() else { throw PINError.alreadyEnrolled }
        let identity = managerID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !identity.isEmpty else { throw PINError.missingManager }
        guard pin.count >= 6, pin.allSatisfy(\.isNumber) else { throw PINError.invalidPIN }
        var salt = Data(count: 16)
        let randomStatus = salt.withUnsafeMutableBytes { bytes in
            SecRandomCopyBytes(kSecRandomDefault, 16, bytes.baseAddress!)
        }
        guard randomStatus == errSecSuccess else { throw PINError.storageFailure }
        let verifier = try derive(pin: pin, salt: salt)
        let credential = Credential(managerID: identity, salt: salt, verifier: verifier,
                                    failedAttempts: 0, lockedUntil: nil)
        try save(credential)
        salt.resetBytes(in: 0..<salt.count)
    }

    func verify(pin: String, now: Date = .now) -> String? {
        guard var credential = loadCredential() else { return nil }
        if let lockedUntil = credential.lockedUntil, now < lockedUntil { return nil }
        guard pin.count >= 6, pin.allSatisfy(\.isNumber),
              let candidate = try? derive(pin: pin, salt: credential.salt) else {
            return recordFailure(&credential, now: now)
        }
        let matches = constantTimeEqual(candidate, credential.verifier)
        if !matches { return recordFailure(&credential, now: now) }
        credential.failedAttempts = 0
        credential.lockedUntil = nil
        try? save(credential)
        return credential.managerID
    }

    private func recordFailure(_ credential: inout Credential, now: Date) -> String? {
        credential.failedAttempts += 1
        if credential.failedAttempts >= 5 {
            credential.failedAttempts = 0
            credential.lockedUntil = now.addingTimeInterval(30)
        }
        try? save(credential)
        return nil
    }

    private func derive(pin: String, salt: Data) throws -> Data {
        var output = Data(count: 32)
        let outputLength = 32
        let status = pin.withCString { password in
            salt.withUnsafeBytes { saltBytes in
                output.withUnsafeMutableBytes { outputBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2), password, pin.utf8.count,
                        saltBytes.bindMemory(to: UInt8.self).baseAddress!, salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 210_000,
                        outputBytes.bindMemory(to: UInt8.self).baseAddress!, outputLength
                    )
                }
            }
        }
        guard status == kCCSuccess else { throw PINError.derivationFailure }
        return output
    }

    private func constantTimeEqual(_ lhs: Data, _ rhs: Data) -> Bool {
        guard lhs.count == rhs.count else { return false }
        var difference: UInt8 = 0
        for index in 0..<lhs.count { difference |= lhs[index] ^ rhs[index] }
        return difference == 0
    }

    private func loadCredential() -> Credential? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(Credential.self, from: data)
    }

    private func save(_ credential: Credential) throws {
        let data = try JSONEncoder().encode(credential)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var add = query
            attributes.forEach { add[$0.key] = $0.value }
            let addStatus = SecItemAdd(add as CFDictionary, nil)
            guard addStatus == errSecSuccess else { throw PINError.storageFailure }
        } else if status != errSecSuccess {
            throw PINError.storageFailure
        }
    }

    enum PINError: Error {
        case missingManager
        case alreadyEnrolled
        case invalidPIN
        case derivationFailure
        case storageFailure
    }
}
