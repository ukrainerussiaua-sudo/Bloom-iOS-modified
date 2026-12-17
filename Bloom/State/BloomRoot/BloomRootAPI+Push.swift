import Foundation

@MainActor
extension BloomRootAPI {
    func registerPushToken(token: String, environment: String) async throws {
        try await client.registerPushToken(token: token, environment: environment)
    }

    func unregisterPushToken(token: String) async throws {
        try await client.unregisterPushToken(token: token)
    }
}
