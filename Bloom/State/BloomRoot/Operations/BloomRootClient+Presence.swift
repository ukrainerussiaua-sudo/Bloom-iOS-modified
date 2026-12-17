@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func openChat(chatID: Int) async throws {
        _ = try await run { client in
            try client.openChat(chatID)
        }
    }

    func closeChat(chatID: Int) async throws {
        _ = try await run { client in
            try client.closeChat(chatID)
        }
    }

    func startTyping(chatID: Int) async throws {
        _ = try await run { client in
            try client.startTyping(chatID)
        }
    }

    func stopTyping(chatID: Int) async throws {
        _ = try await run { client in
            try client.stopTyping(chatID)
        }
    }

    func registerTypingListener(_ listener: ClientTypingListenerProtocol?) {
        client.register(listener)
    }

    func unregisterTypingListener() {
        client.unregisterTypingListener()
    }
}
