import Foundation

struct MarkMessagesSeenRequest: Codable, Hashable, Sendable {
    var chatId: Int
    var messages: [Int]

    enum CodingKeys: String, CodingKey {
        case chatId = "chat_id"
        case messages
    }
}
