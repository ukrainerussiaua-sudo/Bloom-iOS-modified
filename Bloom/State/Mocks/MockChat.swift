//
//  MockChat.swift
//  Bloom
//

#if DEBUG
    import CryptoKit
    import Foundation

    struct MockChat: Encodable {
        let id: Int
        let title: String?
        let type: String
        let createdAt: Date
        let me: User
        let recipient: User
        let lastMessage: DecryptedMessageWithReply?
        let isMuted: Bool
        let isPinned: Bool
        let pinnedAt: Date?

        var chatFingerprint: String {
            let digest = SHA256.hash(data: Data("\(id)|\(me.id)|\(recipient.id)".utf8))
            return digest.map { String(format: "%02x", $0) }.joined()
        }

        enum CodingKeys: String, CodingKey {
            case id
            case title
            case type
            case createdAt = "created_at"
            case me
            case recipient
            case lastMessage = "last_message"
            case isMuted = "is_muted"
            case isPinned = "is_pinned"
            case pinnedAt = "pinned_at"
            case chatFingerprint = "chat_fingerprint"
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encodeIfPresent(title, forKey: .title)
            try container.encode(type, forKey: .type)
            try container.encode(createdAt, forKey: .createdAt)
            try container.encode(MockData.encoded(me), forKey: .me)
            try container.encode(MockData.encoded(recipient), forKey: .recipient)
            try container.encodeIfPresent(lastMessage, forKey: .lastMessage)
            try container.encode(isMuted, forKey: .isMuted)
            try container.encode(isPinned, forKey: .isPinned)
            try container.encodeIfPresent(pinnedAt, forKey: .pinnedAt)
            try container.encode(chatFingerprint, forKey: .chatFingerprint)
        }
    }
#endif
