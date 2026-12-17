import Foundation

struct StartExchangeSessionResponse: Codable, Hashable, Sendable {
    var roomId: String

    enum CodingKeys: String, CodingKey {
        case roomId = "room_id"
    }
}
