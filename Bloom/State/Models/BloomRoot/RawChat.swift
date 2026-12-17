import Foundation

struct RawChat: Codable, Hashable, Sendable {
    var id: Int
    var members: [User]?
    var handshake: Handshake?
    var title: String?
    var type: String
    var createdAt: Date
    // nil means the server did not report presence, which is not the same as offline.
    // swiftlint:disable:next discouraged_optional_boolean
    var online: Bool?
    var lastSeenAt: Date?
    // swiftlint:disable:next discouraged_optional_boolean
    var isMuted: Bool?
    // swiftlint:disable:next discouraged_optional_boolean
    var isPinned: Bool?
    var pinnedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case members
        case handshake
        case title
        case type
        case createdAt = "created_at"
        case online
        case lastSeenAt = "last_seen_at"
        case isMuted = "is_muted"
        case isPinned = "is_pinned"
        case pinnedAt = "pinned_at"
    }
}
