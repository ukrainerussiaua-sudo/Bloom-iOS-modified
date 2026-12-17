import Foundation

struct GroupMemberRequest: Codable, Hashable, Sendable {
    var memberId: String
    var handshake: Handshake
    var encryptedGroupKey: EncryptedGroupKey

    enum CodingKeys: String, CodingKey {
        case memberId = "member_id"
        case handshake
        case encryptedGroupKey = "encrypted_group_key"
    }
}
