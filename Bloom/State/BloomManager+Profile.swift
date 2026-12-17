//
//  BloomManager+Profile.swift
//  Bloom
//

import Foundation
import OSLog

extension BloomManager {
    /// Saves the profile and mirrors the result into the open chat list, which keeps its own copy.
    @discardableResult
    func updateProfile(username: String, displayName: String?, description: String?) async -> Bool {
        let request = EditRequest(
            username: username,
            hasUsername: true,
            displayName: displayName ?? "",
            hasDisplayName: true,
            description: description ?? "",
            hasDescription: true
        )

        do {
            let user = try await backend.editUser(request)
            currentUser = user
            conversations = conversations.map { chat in
                guard chat.recipient?.id == user.id else { return chat }
                var chat = chat
                chat.recipient = user
                return chat
            }
            return true
        } catch {
            Logger.bloom.error("profile edit failed: \(error, privacy: .public)")
            return false
        }
    }
}
