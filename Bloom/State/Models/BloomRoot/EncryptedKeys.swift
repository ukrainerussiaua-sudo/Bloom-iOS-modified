import Foundation

struct EncryptedKeys: Codable, Hashable, Sendable {
    var encryptedKey: EncryptedKey
    var id: Int
    var type: String
    var userId: String

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case userId = "user_id"
    }

    init(encryptedKey: EncryptedKey, id: Int, type: String, userId: String) {
        self.encryptedKey = encryptedKey
        self.id = id
        self.type = type
        self.userId = userId
    }

    init(from decoder: Decoder) throws {
        encryptedKey = try EncryptedKey(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        userId = try container.decode(String.self, forKey: .userId)
    }

    func encode(to encoder: Encoder) throws {
        try encryptedKey.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(userId, forKey: .userId)
    }
}
