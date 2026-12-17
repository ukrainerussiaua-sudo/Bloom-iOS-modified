//
//  BloomRootAPI+Messages.swift
//  Bloom
//

import Foundation

extension BloomRootAPI {
    func messages(chatID: Int, beforeID: Int, sourceType: String) async throws -> [DecryptedMessageWithReply] {
        do {
            return try await client.loadMessages(
                chatID: chatID,
                beforeID: beforeID,
                sourceType: sourceType
            )
        } catch {
            if Self.isNotFound(error) {
                return []
            }
            throw error
        }
    }

    func syncMessages(chatID: Int, afterID: Int) async throws -> [DecryptedMessageWithReply] {
        do {
            return try await client.syncMessages(chatID: chatID, afterID: afterID)
        } catch {
            if Self.isNotFound(error) {
                return []
            }
            throw error
        }
    }

    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws {
        try await client.markMessagesSeen(chatID: chatID, messageIDs: messageIDs)
    }
}
