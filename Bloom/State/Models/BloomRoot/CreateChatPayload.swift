import Foundation

struct CreateChatPayload: Codable, Hashable, Sendable {
    var type: String
    var recipient: String?
    var handshake: Handshake?
    var title: String?
    var members: [GroupMemberRequest]?
}
