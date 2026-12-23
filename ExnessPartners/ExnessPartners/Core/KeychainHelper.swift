import Foundation
import Security

/// Minimal Keychain wrapper used to store the JWT token and (optionally)
/// the login credentials so the app can silently re-authenticate when the
/// token expires — required for background commission checks.
enum KeychainHelper {

    static let service = "com.tradingleak.exnesspartners"

    static let tokenKey = "auth_token"
    static let emailKey = "email"
    static let passwordKey = "password"

    @discardableResult
    static func save(_ value: String, forKey key: String) -> Bool {
        delete(forKey: key)
        let attributes: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        return SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess
    }

    static func read(forKey key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value
    }

    @discardableResult
    static func delete(forKey key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        return SecItemDelete(query as CFDictionary) == errSecSuccess
    }

    static func clearAll() {
        delete(forKey: tokenKey)
        delete(forKey: emailKey)
        delete(forKey: passwordKey)
    }
}
