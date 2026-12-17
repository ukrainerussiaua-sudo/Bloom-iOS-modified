import Foundation

struct DecryptedMessage: Codable, Identifiable, Hashable, Sendable {
    var id: Int
    var chatId: Int?
    var clientMessageId: String?
    /// The root message of the thread this message belongs to; nil for a root itself.
    var threadRootId: Int?
    var content: String
    var authorId: String
    var timestamp: Int64
    var createdAt: Date
    /// Server-side thread summary, present when this message is part of a thread.
    var thread: MessageThreadInfo?

    var date: Date {
        createdAt > .distantPast
            ? createdAt
            : Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case chatId = "chat_id"
        case clientMessageId = "client_message_id"
        case threadRootId = "thread_root_id"
        case content
        case authorId = "author_id"
        case timestamp
        case createdAt = "created_at"
        case thread
    }

    init(
        id: Int,
        chatId: Int? = nil,
        clientMessageId: String? = nil,
        threadRootId: Int? = nil,
        content: String,
        authorId: String,
        timestamp: Int64,
        createdAt: Date,
        thread: MessageThreadInfo? = nil
    ) {
        self.id = id
        self.chatId = chatId
        self.clientMessageId = clientMessageId
        self.threadRootId = threadRootId
        self.content = content
        self.authorId = authorId
        self.timestamp = timestamp
        self.createdAt = createdAt
        self.thread = thread
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId)
        clientMessageId = try container.decodeIfPresent(String.self, forKey: .clientMessageId)
        threadRootId = try container.decodeIfPresent(Int.self, forKey: .threadRootId)
        content = try container.decodeIfPresent(String.self, forKey: .content) ?? ""
        authorId = try container.decodeIfPresent(String.self, forKey: .authorId) ?? ""
        timestamp = try container.decodeIfPresent(Int64.self, forKey: .timestamp) ?? 0
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? .distantPast
        thread = try container.decodeIfPresent(MessageThreadInfo.self, forKey: .thread)
    }
}

struct MessageThreadInfo: Codable, Hashable, Sendable {
    var rootId: Int
    var replyCount: Int
    var lastReplyId: Int?

    enum CodingKeys: String, CodingKey {
        case rootId = "root_id"
        case replyCount = "reply_count"
        case lastReplyId = "last_reply_id"
    }

    init(rootId: Int = 0, replyCount: Int = 0, lastReplyId: Int? = nil) {
        self.rootId = rootId
        self.replyCount = replyCount
        self.lastReplyId = lastReplyId
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        rootId = try container.decodeIfPresent(Int.self, forKey: .rootId) ?? 0
        replyCount = try container.decodeIfPresent(Int.self, forKey: .replyCount) ?? 0
        lastReplyId = try container.decodeIfPresent(Int.self, forKey: .lastReplyId)
    }
}
