import Foundation

struct User: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var username: String
    var displayName: String?
    var description: String?
    var mlKem768PublicKey: String
    var x448PublicKey: String
    var ed448PublicKey: String
    var date: Date
    var isBlocked: Bool = false

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case displayName = "display_name"
        case description
        case mlKem768PublicKey = "ml_kem768_public_key"
        case x448PublicKey = "x448_public_key"
        case ed448PublicKey = "ed448_public_key"
        case date
        case isBlocked = "is_blocked"
    }
}

extension User {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: container.decode(String.self, forKey: .id),
            username: container.decode(String.self, forKey: .username),
            displayName: container.decodeIfPresent(String.self, forKey: .displayName),
            description: container.decodeIfPresent(String.self, forKey: .description),
            mlKem768PublicKey: container.decode(String.self, forKey: .mlKem768PublicKey),
            x448PublicKey: container.decode(String.self, forKey: .x448PublicKey),
            ed448PublicKey: container.decode(String.self, forKey: .ed448PublicKey),
            date: container.decode(Date.self, forKey: .date),
            isBlocked: container.decodeIfPresent(Bool.self, forKey: .isBlocked) ?? false
        )
    }
}
