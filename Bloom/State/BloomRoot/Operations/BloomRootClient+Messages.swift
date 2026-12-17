@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func loadMessages(
        chatID: Int,
        beforeID: Int = 0,
        sourceType: String = "auto"
    ) async throws -> [DecryptedMessageWithReply] {
        let data = try await run { client in
            try client.loadMessagesJSON(nil, sourceType: sourceType, chatID: chatID, beforeID: beforeID)
        }
        return try BloomRootJSON.makeDecoder().decode([DecryptedMessageWithReply].self, from: data)
    }

    func syncMessages(chatID: Int, afterID: Int = 0) async throws -> [DecryptedMessageWithReply] {
        let data = try await run { client in
            try client.syncMessagesJSON(nil, chatID: chatID, afterID: afterID)
        }
        return try BloomRootJSON.makeDecoder().decode([DecryptedMessageWithReply].self, from: data)
    }

    func loadThreadMessages(
        chatID: Int,
        messageID: Int,
        beforeID: Int = 0,
        afterID: Int = 0,
        count: Int = 100
    ) async throws -> [DecryptedMessageWithReply] {
        let data = try await run { client in
            try client.loadThreadMessages(
                nil,
                chatID: chatID,
                messageID: messageID,
                beforeID: beforeID,
                afterID: afterID,
                count: count
            )
        }
        return try BloomRootJSON.makeDecoder().decode([DecryptedMessageWithReply].self, from: data)
    }

    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws {
        let messageIDsJSON = try String(
            data: JSONEncoder().encode(messageIDs),
            encoding: .utf8
        ) ?? "[]"
        _ = try await run { client in
            try client.markMessagesSeenJSON(
                nil,
                chatID: chatID,
                messageIDsJSON: messageIDsJSON
            )
        }
    }

    func sendMessage(
        chatID: Int,
        replyToID: Int = -1,
        content: String,
        clientMessageID: String
    ) async throws -> DecryptedMessageWithReply {
        let data = try await run { client in
            try client.sendMessage(
                withClientID: nil,
                chatID: chatID,
                replyToID: replyToID,
                content: content,
                clientMessageID: clientMessageID
            )
        }
        return try BloomRootJSON.makeDecoder().decode(DecryptedMessageWithReply.self, from: data)
    }

    func registerMessagesListener(_ listener: ClientMessagesListenerProtocol?) {
        client.register(listener)
    }

    func unregisterMessagesListener() {
        client.unregisterMessagesListener()
    }

    func registerMessagesSeenListener(_ listener: ClientMessagesSeenListenerProtocol?) {
        client.register(listener)
    }

    func unregisterMessagesSeenListener() {
        client.unregisterMessagesSeenListener()
    }
}
