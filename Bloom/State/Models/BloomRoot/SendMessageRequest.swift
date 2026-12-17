import Foundation

struct SendMessageRequest: Codable, Hashable, Sendable {
    var version: String
    var ciphertext: String
    var nonce: String
    var salt: String
    var chatId: Int
    var replyTo: Int?
    var clientMessageId: String?

    enum CodingKeys: String, CodingKey {
        case version
        case ciphertext
        case nonce
        case salt
        case chatId = "chat_id"
        case replyTo = "reply_to"
        case clientMessageId = "client_message_id"
    }
}
