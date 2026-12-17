import Foundation

struct DecryptedMessageWithReply: Codable, Identifiable, Hashable, Sendable {
    var message: DecryptedMessage
    var replyTo: DecryptedMessage?
    /// When the other side read an own message; absent for incoming ones.
    var seen: Date?

    var id: Int {
        message.id
    }

    var chatId: Int? {
        message.chatId
    }

    var clientMessageId: String? {
        message.clientMessageId
    }

    var threadRootId: Int? {
        message.threadRootId
    }

    var thread: MessageThreadInfo? {
        message.thread
    }

    var content: String {
        message.content
    }

    var authorId: String {
        message.authorId
    }

    var timestamp: Int64 {
        message.timestamp
    }

    var createdAt: Date {
        message.createdAt
    }

    var date: Date {
        message.date
    }

    enum CodingKeys: String, CodingKey {
        case replyTo = "reply_to"
        case seen = "seen_at"
    }

    init(message: DecryptedMessage, replyTo: DecryptedMessage? = nil, seen: Date? = nil) {
        self.message = message
        self.replyTo = replyTo
        self.seen = seen
    }

    init(from decoder: Decoder) throws {
        message = try DecryptedMessage(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        replyTo = try container.decodeIfPresent(DecryptedMessage.self, forKey: .replyTo)
        // A read marker is decoration: a malformed date must not fail the whole message list.
        // The server sends either an ISO 8601 string or an epoch timestamp.
        if let date = try? container.decodeIfPresent(Date.self, forKey: .seen) {
            seen = date
        } else if let epoch = try? container.decodeIfPresent(Double.self, forKey: .seen) {
            seen = Date(timeIntervalSince1970: epoch > 1_000_000_000_000 ? epoch / 1000 : epoch)
        } else {
            seen = nil
        }
    }

    func encode(to encoder: Encoder) throws {
        try message.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(replyTo, forKey: .replyTo)
        try container.encodeIfPresent(seen, forKey: .seen)
    }
}
