@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func registerPushToken(token: String, environment: String) async throws {
        _ = try await run { client in
            try client.registerPush(
                nil as ClientCancelToken?,
                tokenValue: token,
                environment: environment
            )
        }
    }

    func unregisterPushToken(token: String) async throws {
        _ = try await run { client in
            try client.unregisterPush(
                nil as ClientCancelToken?,
                tokenValue: token
            )
        }
    }
}
