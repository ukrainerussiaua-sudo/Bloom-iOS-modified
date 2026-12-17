import Foundation

struct RawMessage: Codable, Identifiable, Hashable, Sendable {
    var id: Int
    var version: String
    var ciphertext: String
    var nonce: String
    var salt: String
    var chatId: Int
    var replyTo: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case version
        case ciphertext
        case nonce
        case salt
        case chatId = "chat_id"
        case replyTo = "reply_to"
    }

    init(
        id: Int = 0,
        version: String = "",
        ciphertext: String = "",
        nonce: String = "",
        salt: String = "",
        chatId: Int = 0,
        replyTo: Int? = nil
    ) {
        self.id = id
        self.version = version
        self.ciphertext = ciphertext
        self.nonce = nonce
        self.salt = salt
        self.chatId = chatId
        self.replyTo = replyTo
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        version = try container.decodeIfPresent(String.self, forKey: .version) ?? ""
        ciphertext = try container.decodeIfPresent(String.self, forKey: .ciphertext) ?? ""
        nonce = try container.decodeIfPresent(String.self, forKey: .nonce) ?? ""
        salt = try container.decodeIfPresent(String.self, forKey: .salt) ?? ""
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId) ?? 0
        replyTo = Self.decodeReplyToID(from: container)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(version, forKey: .version)
        try container.encode(ciphertext, forKey: .ciphertext)
        try container.encode(nonce, forKey: .nonce)
        try container.encode(salt, forKey: .salt)
        try container.encode(chatId, forKey: .chatId)
        try container.encodeIfPresent(replyTo, forKey: .replyTo)
    }

    private static func decodeReplyToID(
        from container: KeyedDecodingContainer<CodingKeys>
    ) -> Int? {
        guard container.contains(.replyTo), (try? container.decodeNil(forKey: .replyTo)) != true else { return nil }

        if let id = try? container.decode(Int.self, forKey: .replyTo) {
            return id
        }
        if let message = try? container.decode(RawMessage.self, forKey: .replyTo) {
            return message.id
        }
        return nil
    }
}
