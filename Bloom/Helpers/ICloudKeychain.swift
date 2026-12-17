import Foundation
import OSLog
import Security

enum ICloudKeychain {
    static let service = "pw.bloomapp.icloud"
    static let recoveryKeyAccount = "recoveryKey"

    static func save(
        _ value: String,
        service: String = service,
        account: String = recoveryKeyAccount
    ) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.invalidValue
        }

        let query = baseQuery(service: service, account: account)

        let updateStatus = SecItemUpdate(
            query as CFDictionary,
            [kSecValueData as String: data] as CFDictionary
        )
        if updateStatus == errSecSuccess {
            return
        }

        guard updateStatus == errSecItemNotFound else {
            throw KeychainError.status(updateStatus)
        }

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked,
        ]
        let addStatus = SecItemAdd(query.merging(attributes) { $1 } as CFDictionary, nil)
        guard addStatus == errSecSuccess else {
            throw KeychainError.status(addStatus)
        }
    }

    private static func baseQuery(service: String, account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: kCFBooleanTrue as Any,
        ]
    }

    static func delete(
        service: String = service,
        account: String = recoveryKeyAccount
    ) {
        let status = SecItemDelete(baseQuery(service: service, account: account) as CFDictionary)
        guard status != errSecSuccess, status != errSecItemNotFound else { return }
        Logger.bloom.error("icloud keychain delete failed: \(status, privacy: .public)")
    }

    static func read(
        service: String = service,
        account: String = recoveryKeyAccount
    ) -> String? {
        let query = baseQuery(service: service, account: account).merging([
            kSecReturnData as String: kCFBooleanTrue as Any,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]) { $1 }

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess else {
            if status != errSecItemNotFound {
                Logger.bloom.error("icloud keychain read failed: \(status, privacy: .public)")
            }
            return nil
        }

        guard let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
