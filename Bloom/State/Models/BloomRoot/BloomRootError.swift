import Foundation

enum BloomRootError: LocalizedError {
    case missingStorage
    case clientUnavailable
    case databaseKeyUnavailable
    case missingPayload
    case initializationFailed(Error)

    /// The SDK reports SQLite problems as plain text: a database from an older build fails
    /// while creating the schema instead of opening.
    nonisolated static func isDatabaseFailure(_ error: Error) -> Bool {
        let text = error.localizedDescription.lowercased()
        return text.contains("sqlite") || text.contains("schema") || text.contains("database")
    }

    var errorDescription: String? {
        switch self {
        case .missingStorage:
            return "App storage is not available."
        case .clientUnavailable:
            return "Failed to create the bloom root client."
        case .databaseKeyUnavailable:
            return "Failed to load the local database key."
        case .missingPayload:
            return "bloom root returned an empty payload."
        case let .initializationFailed(error):
            return "Failed to initialize bloom root: \(error.localizedDescription)"
        }
    }
}
