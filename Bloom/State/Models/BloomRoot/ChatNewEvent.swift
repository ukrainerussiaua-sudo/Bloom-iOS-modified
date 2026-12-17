import Foundation

struct ChatNewEvent: Codable, Identifiable, Hashable, Sendable {
    var chat: Chat
    var type: String
    var chatType: String
    var userId: String
    var role: String?
    var invitedBy: User?
    var handshake: Handshake?
    var encryptedGroupKey: EncryptedGroupKey?

    var id: Int {
        chat.id
    }

    var title: String? {
        chat.title
    }

    var createdAt: Date {
        chat.createdAt
    }

    enum CodingKeys: String, CodingKey {
        case type
        case chatType = "chat_type"
        case userId = "user_id"
        case role
        case invitedBy = "invited_by"
        case handshake
        case encryptedGroupKey = "encrypted_group_key"
    }

    init(from decoder: Decoder) throws {
        chat = try Chat(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(String.self, forKey: .type)
        chatType = try container.decodeIfPresent(String.self, forKey: .chatType) ?? ""
        userId = try container.decodeIfPresent(String.self, forKey: .userId) ?? ""
        role = try container.decodeIfPresent(String.self, forKey: .role)
        invitedBy = try container.decodeIfPresent(User.self, forKey: .invitedBy)
        handshake = try container.decodeIfPresent(Handshake.self, forKey: .handshake)
        encryptedGroupKey = try container.decodeIfPresent(
            EncryptedGroupKey.self,
            forKey: .encryptedGroupKey
        )

        if !chatType.isEmpty {
            chat.rawChat.type = chatType
        }
    }

    func encode(to encoder: Encoder) throws {
        try chat.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        try container.encode(chatType, forKey: .chatType)
        try container.encode(userId, forKey: .userId)
        try container.encodeIfPresent(role, forKey: .role)
        try container.encodeIfPresent(invitedBy, forKey: .invitedBy)
        try container.encodeIfPresent(handshake, forKey: .handshake)
        try container.encodeIfPresent(encryptedGroupKey, forKey: .encryptedGroupKey)
    }
}
