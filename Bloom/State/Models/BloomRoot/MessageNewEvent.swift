import Foundation

struct MessageNewEvent: Codable, Identifiable, Hashable, Sendable {
    var rawMessage: RawMessageWithReply
    var type: String
    var userId: String
    var replyTo: RawMessage?

    var id: Int {
        rawMessage.id
    }

    var version: String {
        rawMessage.version
    }

    var ciphertext: String {
        rawMessage.ciphertext
    }

    var nonce: String {
        rawMessage.nonce
    }

    var salt: String {
        rawMessage.salt
    }

    var chatId: Int {
        rawMessage.chatId
    }

    enum CodingKeys: String, CodingKey {
        case type
        case userId = "user_id"
        case replyTo = "reply_to"
    }

    init(from decoder: Decoder) throws {
        rawMessage = try RawMessageWithReply(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(String.self, forKey: .type)
        userId = try container.decodeIfPresent(String.self, forKey: .userId) ?? ""
        replyTo = try container.decodeIfPresent(RawMessage.self, forKey: .replyTo)
    }

    func encode(to encoder: Encoder) throws {
        try rawMessage.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        try container.encode(userId, forKey: .userId)
        try container.encodeIfPresent(replyTo, forKey: .replyTo)
    }
}
