import Foundation

struct RawMessageWithReply: Codable, Identifiable, Hashable, Sendable {
    var rawMessage: RawMessage
    var replyToMessage: RawMessage?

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

    var replyTo: Int? {
        rawMessage.replyTo
    }

    enum CodingKeys: String, CodingKey {
        case replyTo = "reply_to"
        case replyToMessage = "reply_to_message"
    }

    init(rawMessage: RawMessage, replyToMessage: RawMessage? = nil) {
        self.rawMessage = rawMessage
        self.replyToMessage = replyToMessage
    }

    init(from decoder: Decoder) throws {
        rawMessage = try RawMessage(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        replyToMessage = try container.decodeIfPresent(RawMessage.self, forKey: .replyToMessage)

        if replyToMessage == nil, rawMessage.replyTo != nil {
            replyToMessage = try? container.decode(RawMessage.self, forKey: .replyTo)
        }
        if let replyToMessage {
            rawMessage.replyTo = replyToMessage.id
        }
    }

    func encode(to encoder: Encoder) throws {
        try rawMessage.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(replyToMessage, forKey: .replyToMessage)
    }
}
