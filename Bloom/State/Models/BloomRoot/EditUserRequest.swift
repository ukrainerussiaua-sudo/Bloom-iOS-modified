import Foundation

struct EditUserRequest: Codable, Hashable, Sendable {
    var username: String?
    var displayName: String?
    var description: String?

    enum CodingKeys: String, CodingKey {
        case username
        case displayName = "display_name"
        case description
    }
}
