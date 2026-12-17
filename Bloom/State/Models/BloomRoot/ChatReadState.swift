import Foundation

struct ChatReadState: Codable, Hashable, Sendable {
    var lastReadMessageId: Int
    var lastReadAt: Date?

    enum CodingKeys: String, CodingKey {
        case lastReadMessageId = "last_read_message_id"
        case lastReadAt = "last_read_at"
    }
}
