import Foundation

struct ExchangeSession: Codable, Hashable, Sendable {
    var roomId: String
    var fingerprint: String

    enum CodingKeys: String, CodingKey {
        case roomId = "room_id"
        case fingerprint
    }
}
