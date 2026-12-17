import Foundation

struct UserBlockState: Decodable, Equatable, Sendable {
    var userID: String
    var isBlocked: Bool

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case isBlocked = "is_blocked"
    }
}
