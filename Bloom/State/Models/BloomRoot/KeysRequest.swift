import Foundation

struct KeysRequest: Codable, Hashable, Sendable {
    var authLookupId: String
    var identityKeys: IdentityKeysRequest
    var encryptedKey: EncryptedKey

    enum CodingKeys: String, CodingKey {
        case authLookupId = "auth_lookup_id"
        case identityKeys = "identity_keys"
        case encryptedKey = "encrypted_master_key"
    }
}
