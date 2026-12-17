import Foundation

struct FinishLoginRequest: Codable, Hashable, Sendable {
    var userId: String
    var signature: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case signature
    }
}
