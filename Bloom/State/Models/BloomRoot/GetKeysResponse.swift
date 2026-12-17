import Foundation

struct GetKeysResponse: Codable, Hashable, Sendable {
    var encryptedKey: EncryptedKey
    var userId: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
    }

    init(encryptedKey: EncryptedKey, userId: String) {
        self.encryptedKey = encryptedKey
        self.userId = userId
    }

    init(from decoder: Decoder) throws {
        encryptedKey = try EncryptedKey(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        userId = try container.decode(String.self, forKey: .userId)
    }

    func encode(to encoder: Encoder) throws {
        try encryptedKey.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(userId, forKey: .userId)
    }
}
