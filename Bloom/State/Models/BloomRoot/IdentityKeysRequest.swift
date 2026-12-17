import Foundation

struct IdentityKeysRequest: Codable, Hashable, Sendable {
    var encryptedSecretKeys: EncryptedKey
    var publicKeys: IdentityPublicKeys

    enum CodingKeys: String, CodingKey {
        case encryptedSecretKeys = "encrypted_secret_keys"
        case publicKeys = "public_keys"
    }
}
