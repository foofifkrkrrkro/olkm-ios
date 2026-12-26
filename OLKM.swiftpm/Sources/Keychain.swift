import Foundation
import Security

enum Keychain {
    private static let service = "com.moustache.olkm.tokens"

    static func set(_ value: String?, for key: String) {
        let account = key
        guard let value, let data = value.data(using: .utf8) else {
            delete(account)
            return
        }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func get(_ key: String) -> String? {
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
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        return string
    }

    static func delete(_ key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}

/// 令牌与设备标识存储
final class TokenStore {
    static let shared = TokenStore()

    private let accessKey = "access_token"
    private let refreshKey = "refresh_token"
    private let deviceKey = "olkm.device.id"

    var accessToken: String? {
        get { Keychain.get(accessKey) }
        set { Keychain.set(newValue, for: accessKey) }
    }

    var refreshToken: String? {
        get { Keychain.get(refreshKey) }
        set { Keychain.set(newValue, for: refreshKey) }
    }

    var deviceId: String {
        if let existing = UserDefaults.standard.string(forKey: deviceKey), !existing.isEmpty {
            return existing
        }
        let generated = UUID().uuidString
        UserDefaults.standard.set(generated, forKey: deviceKey)
        return generated
    }

    var isLoggedIn: Bool {
        (accessToken?.isEmpty == false) || (refreshToken?.isEmpty == false)
    }

    func clear() {
        accessToken = nil
        refreshToken = nil
    }

    func save(tokens: TokenBundle) {
        accessToken = tokens.accessToken
        refreshToken = tokens.refreshToken
    }
}
