import Foundation

struct LoginChallenge: Codable, Hashable, Sendable {
    var challenge: String
    var userId: String

    enum CodingKeys: String, CodingKey {
        case challenge
        case userId = "user_id"
    }
}
