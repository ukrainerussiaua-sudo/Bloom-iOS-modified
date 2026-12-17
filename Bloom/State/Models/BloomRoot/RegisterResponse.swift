import Foundation

struct RegisterResponse: Codable, Hashable, Sendable {
    var token: String
    var user: User
    var session: Session
}
