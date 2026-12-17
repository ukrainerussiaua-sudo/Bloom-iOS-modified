import Foundation

struct TypingUpdateEvent: Codable, Hashable, Sendable {
    var type: String
    var chatId: Int
    var userId: String
    var isTyping: Bool

    enum CodingKeys: String, CodingKey {
        case type
        case chatId = "chat_id"
        case userId = "user_id"
        case isTyping = "is_typing"
    }
}
