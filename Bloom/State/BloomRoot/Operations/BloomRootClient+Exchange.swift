@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func cancelExchange() {
        client.cancelExchange()
    }

    func exchange(
        type: String?,
        roomID: String?,
        fingerprint: String?
    ) async throws -> String {
        try await run { client in
            var nsError: NSError?
            let result = client.exchange(
                nil,
                exchangeType: type,
                roomID: roomID,
                fingerprint: fingerprint,
                error: &nsError
            )
            if let nsError {
                throw nsError
            }
            return result
        }
    }

    func startExchangeSession(type: String) async throws -> StartExchangeSessionResponse {
        let data = try await run { client in
            try client.startExchangeSession(nil, exchangeType: type)
        }
        return try BloomRootJSON.makeDecoder().decode(StartExchangeSessionResponse.self, from: data)
    }

    func generateExchangeFingerprint() -> String {
        client.generateExchangeFingerprint()
    }
}
