import Foundation

struct LoginResult: Codable, Hashable, Sendable {
    var userJSON: Data?

    enum CodingKeys: String, CodingKey {
        case userJSON = "user_json"
    }
}
