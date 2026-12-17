@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func register() async throws -> RegisterResult {
        try await run { client in
            let result = try client.register(nil as ClientCancelToken?)
            return RegisterResult(
                userJSON: result.userJSON,
                rawRecoveryKey: result.rawRecoveryKey
            )
        }
    }

    func login(rawRecoveryKey: String) async throws -> LoginResult {
        try await run { client in
            let result = try client.login(nil, rawRecoveryKey: rawRecoveryKey)
            return LoginResult(userJSON: result.userJSON)
        }
    }

    func restoreSession() async throws -> LoginResult {
        try await run { client in
            let result = try client.restoreSession()
            return LoginResult(userJSON: result.userJSON)
        }
    }

    func updateCredentials(userJSON: Data) async throws {
        try await run { client in
            _ = try client.updateCredentialsUserJSON(userJSON)
        }
    }

    func setToken(_ token: String?) {
        client.setToken(token)
    }

    func clearCredentials() {
        client.clearCredentials()
    }
}
