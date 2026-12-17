//
//  BloomRootAPI+Moderation.swift
//  Bloom
//

import Foundation

extension BloomRootAPI {
    func blockUser(id: String) async throws {
        try await client.blockUser(userID: id)
    }

    func unblockUser(id: String) async throws {
        try await client.unblockUser(userID: id)
    }

    func isUserBlocked(id: String) async throws -> Bool {
        try await client.isUserBlocked(userID: id)
    }

    func reportUser(id: String, reason: String) async throws {
        try await client.reportUser(userID: id, reason: reason)
    }

    func deleteAccount() async throws {
        try await client.deleteAccount()
    }
}
