import Foundation

struct GroupMember: Codable, Hashable, Sendable {
    var recipientId: String
    var invitedById: String
    var handshake: Handshake
    var encryptedGroupKey: EncryptedGroupKey

    enum CodingKeys: String, CodingKey {
        case recipientId = "recipient_id"
        case invitedById = "invited_by_id"
        case handshake
        case encryptedGroupKey = "encrypted_group_key"
    }
}
