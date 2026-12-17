import Foundation

struct RegisterResult: Codable, Hashable, Sendable {
    var userJSON: Data?
    var rawRecoveryKey: String

    enum CodingKeys: String, CodingKey {
        case userJSON = "user_json"
        case rawRecoveryKey = "raw_recovery_key"
    }
}
