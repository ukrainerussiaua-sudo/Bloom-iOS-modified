//
//  BloomManager+Pin.swift
//  Bloom
//

import OSLog
import SwiftUI

extension BloomManager {
    static let maxPinnedChats = 10

    func setChatPinned(chatID: Int, isPinned: Bool) async {
        if isPinned, !isChatPinned(chatID), pinnedChatCount >= Self.maxPinnedChats {
            isPinLimitReached = true
            return
        }

        do {
            try await backend.setChatPinned(chatID: chatID, isPinned: isPinned)
        } catch {
            if isPinLimitError(error) {
                isPinLimitReached = true
            } else {
                Logger.bloom.error("chat pin failed: \(error, privacy: .public)")
            }
            return
        }

        guard let index = conversations.firstIndex(where: { $0.id == chatID }) else { return }
        var chat = conversations[index]
        chat.rawChat.isPinned = isPinned
        chat.rawChat.pinnedAt = isPinned ? .now : nil
        var updated = conversations
        updated[index] = chat
        // One assignment, one layout pass: two mutations inside the animation swallow the row move.
        // Only the pin action animates the list; a plain order change stays instant.
        withAnimation(.smooth) {
            conversations = ChatOrdering.sorted(updated)
        }
    }

    private func isChatPinned(_ chatID: Int) -> Bool {
        conversations.first(where: { $0.id == chatID })?.isPinned == true
    }

    private var pinnedChatCount: Int {
        conversations.filter(\.isPinned).count
    }

    private func isPinLimitError(_ error: Error) -> Bool {
        error.localizedDescription.lowercased().contains("pinned chat limit")
    }
}
