import Foundation

struct MarkMessagesSeenResponse: Codable, Hashable, Sendable {
    var type: String
    var userId: String
    var chatId: Int
    var seenAt: Date
    var lastReadMessageId: Int
    var messages: [Int]

    enum CodingKeys: String, CodingKey {
        case type
        case userId = "user_id"
        case chatId = "chat_id"
        case seenAt = "seen_at"
        case lastReadMessageId = "last_read_message_id"
        case messages
    }
}
