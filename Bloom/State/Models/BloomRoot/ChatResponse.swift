import Foundation

struct ChatResponse: Codable, Identifiable, Hashable, Sendable {
    var rawChat: RawChat
    var me: User?
    var recipient: User?
    var lastMessage: DecryptedMessageWithReply?
    var lastReadMessage: DecryptedMessageWithReply?
    var lastReadMessageId: Int?
    var unreadCount: Int
    var chatFingerprint: String?

    var id: Int {
        rawChat.id
    }

    var members: [User]? {
        rawChat.members
    }

    var handshake: Handshake? {
        rawChat.handshake
    }

    var title: String? {
        rawChat.title
    }

    var type: String {
        rawChat.type
    }

    var createdAt: Date {
        rawChat.createdAt
    }

    var online: Bool {
        rawChat.online ?? false
    }

    var lastSeenAt: Date? {
        rawChat.lastSeenAt
    }

    var isMuted: Bool {
        rawChat.isMuted ?? false
    }

    var isPinned: Bool {
        rawChat.isPinned ?? false
    }

    var pinnedAt: Date? {
        rawChat.pinnedAt
    }

    enum CodingKeys: String, CodingKey {
        case me
        case recipient
        case lastMessage = "last_message"
        case lastReadMessage = "last_read_message"
        case lastReadMessageId = "last_read_message_id"
        case unreadCount = "unread_count"
        case chatFingerprint = "chat_fingerprint"
    }

    init(
        rawChat: RawChat,
        me: User? = nil,
        recipient: User? = nil,
        lastMessage: DecryptedMessageWithReply? = nil,
        lastReadMessage: DecryptedMessageWithReply? = nil,
        lastReadMessageId: Int? = nil,
        unreadCount: Int = 0,
        chatFingerprint: String? = nil
    ) {
        self.rawChat = rawChat
        self.me = me
        self.recipient = recipient
        self.lastMessage = lastMessage
        self.lastReadMessage = lastReadMessage
        self.lastReadMessageId = lastReadMessageId
        self.unreadCount = unreadCount
        self.chatFingerprint = chatFingerprint
    }

    init(from decoder: Decoder) throws {
        rawChat = try RawChat(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        me = try Self.decodeUser(from: container, forKey: .me)
        recipient = try Self.decodeUser(from: container, forKey: .recipient)
        lastMessage = try container.decodeIfPresent(
            DecryptedMessageWithReply.self,
            forKey: .lastMessage
        )
        lastReadMessage = try container.decodeIfPresent(
            DecryptedMessageWithReply.self,
            forKey: .lastReadMessage
        )
        lastReadMessageId = try container.decodeIfPresent(Int.self, forKey: .lastReadMessageId)
        unreadCount = try container.decodeIfPresent(Int.self, forKey: .unreadCount) ?? 0
        chatFingerprint = try container.decodeIfPresent(String.self, forKey: .chatFingerprint)
    }

    func encode(to encoder: Encoder) throws {
        try rawChat.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try Self.encodeUser(me, forKey: .me, into: &container)
        try Self.encodeUser(recipient, forKey: .recipient, into: &container)
        try container.encodeIfPresent(lastMessage, forKey: .lastMessage)
        try container.encodeIfPresent(lastReadMessage, forKey: .lastReadMessage)
        try container.encodeIfPresent(lastReadMessageId, forKey: .lastReadMessageId)
        try container.encode(unreadCount, forKey: .unreadCount)
        try container.encodeIfPresent(chatFingerprint, forKey: .chatFingerprint)
    }

    private static func decodeUser(
        from container: KeyedDecodingContainer<CodingKeys>,
        forKey key: CodingKeys
    ) throws -> User? {
        guard let data = try container.decodeIfPresent(Data.self, forKey: key) else {
            return nil
        }

        do {
            return try BloomRootJSON.makeDecoder().decode(User.self, from: data)
        } catch {
            throw DecodingError.dataCorruptedError(
                forKey: key,
                in: container,
                debugDescription: "Invalid embedded user: \(error)"
            )
        }
    }

    private static func encodeUser(
        _ user: User?,
        forKey key: CodingKeys,
        into container: inout KeyedEncodingContainer<CodingKeys>
    ) throws {
        guard let user else { return }
        let data = try BloomRootJSON.makeEncoder().encode(user)
        try container.encode(data, forKey: key)
    }
}
