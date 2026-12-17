import Foundation

struct EditRequest: Sendable {
    var username: String
    var hasUsername: Bool
    var displayName: String
    var hasDisplayName: Bool
    var description: String
    var hasDescription: Bool
}
