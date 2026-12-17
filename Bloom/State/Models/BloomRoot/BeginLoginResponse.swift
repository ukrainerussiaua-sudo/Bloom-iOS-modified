import Foundation

struct BeginLoginResponse: Codable, Hashable, Sendable {
    var userId: String
    var keys: KeysRequest
    var challenge: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case keys
        case challenge
    }
}
