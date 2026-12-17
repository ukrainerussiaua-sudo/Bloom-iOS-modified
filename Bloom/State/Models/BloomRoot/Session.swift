import Foundation

struct Session: Codable, Identifiable, Hashable, Sendable {
    var id: Int
    var token: String
    var userId: String
    var revokedAt: Date?
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case token
        case userId = "user_id"
        case revokedAt = "revoked_at"
        case createdAt = "created_at"
    }
}
