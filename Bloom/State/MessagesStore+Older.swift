//
//  MessagesStore+Older.swift
//  Bloom
//

import Foundation
import OSLog

@MainActor
extension MessagesStore {
    func loadOlder(cacheOnly: Bool = false) async {
        guard let backend, chatID >= 0, !isLoadingOlder, hasMore,
              let oldestID = data.first?.id, oldestID > 0,
              cacheOnly || !isLoading
        else {
            return
        }

        isLoadingOlder = true
        defer { isLoadingOlder = false }
        Logger.bloom.info("load older: chat \(self.chatID, privacy: .public) before \(oldestID, privacy: .public)")

        if let cached = await olderPage(backend, beforeID: oldestID, sourceType: "storage"),
           applyOlder(cached, fromNetwork: false)
        {
            return
        }

        guard !cacheOnly,
              let page = await olderPage(backend, beforeID: oldestID, sourceType: "auto")
        else {
            return
        }
        applyOlder(page, fromNetwork: true)
    }

    private func olderPage(
        _ backend: any BloomAPI,
        beforeID: Int,
        sourceType: String
    ) async -> [DecryptedMessageWithReply]? {
        do {
            return try await backend.messages(chatID: chatID, beforeID: beforeID, sourceType: sourceType)
        } catch {
            Logger.bloom.error("older messages load failed: \(sourceType, privacy: .public) \(error, privacy: .public)")
            return nil
        }
    }

    @discardableResult
    private func applyOlder(
        _ messages: [DecryptedMessageWithReply],
        fromNetwork: Bool
    ) -> Bool {
        let existing = Set(data.map(\.id))
        let older = messages
            .filter { !existing.contains($0.id) }
            .sorted { $0.id < $1.id }
        if fromNetwork, messages.count < 20 || older.isEmpty {
            hasMore = false
        }
        Logger.bloom.info("older loaded: \(messages.count, privacy: .public) new \(older.count, privacy: .public)")
        guard !older.isEmpty else { return false }
        // The server can return more than a page; insert the newest 20 and leave the rest in
        // the local store, so a page never dumps dozens of rows into the list at once.
        let page = older.suffix(20)
        prependItems(page.map { MessageItem($0, currentUserID: currentUserID) })
        markIncomingAsSeen()
        return true
    }
}
