import Foundation
import Security

struct KeychainStore: Sendable {
    private let service = "com.hongjie.APIUsageBar"

    func apiKey(for providerID: ProviderID) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: providerID.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else {
            return ""
        }
        return String(data: data, encoding: .utf8) ?? ""
    }

    func setAPIKey(_ value: String, for providerID: ProviderID) throws {
        let key: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: providerID.rawValue
        ]
        SecItemDelete(key as CFDictionary)
        guard !value.isEmpty else { return }

        var item = key
        item[kSecValueData as String] = Data(value.utf8)
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.unhandled(status)
        }
    }
}

enum KeychainError: LocalizedError {
    case unhandled(OSStatus)

    var errorDescription: String? {
        switch self {
        case .unhandled(let status):
            "Keychain operation failed with status \(status)."
        }
    }
}
