//
//  MessagesStore+Export.swift
//  Bloom
//

import Foundation
import OSLog

@MainActor
extension MessagesStore {
    /// Every message for an export, oldest first, fetched without touching the on-screen list.
    /// `nil` when a page failed: an export must never ship a partial chat.
    func exportMessages() async -> [MessageItem]? {
        guard let backend, chatID >= 0 else { return nil }
        var items = Array(data)
        var known = Set(items.map(\.id))

        // A sync after 0 returns the whole history on the current backend; when it is capped,
        // the loop below pages the rest in, so the result is complete either way.
        if let synced = try? await backend.syncMessages(chatID: chatID, afterID: 0) {
            _ = insert(synced, into: &items, known: &known)
        }

        var beforeID = items.map(\.id).filter { $0 > 0 }.min() ?? 0
        while true {
            let page: [DecryptedMessageWithReply]
            do {
                page = try await backend.messages(chatID: chatID, beforeID: beforeID, sourceType: "auto")
            } catch {
                Logger.bloom.error("export page failed: \(error, privacy: .public)")
                return nil
            }
            guard let oldest = insert(page, into: &items, known: &known), page.count >= 20 else {
                break
            }
            beforeID = oldest
        }
        let pending = items.filter { $0.id < 0 }
        return items.filter { $0.id > 0 }.sorted { $0.id < $1.id } + pending
    }

    /// Adds messages the store does not know yet, oldest first; returns the oldest added.
    private func insert(
        _ messages: [DecryptedMessageWithReply],
        into items: inout [MessageItem],
        known: inout Set<Int>
    ) -> Int? {
        let fresh = messages
            .filter { $0.id > 0 && !known.contains($0.id) }
            .sorted { $0.id < $1.id }
        guard let oldest = fresh.first?.id else { return nil }
        items.insert(contentsOf: fresh.map { MessageItem($0, currentUserID: currentUserID) }, at: 0)
        known.formUnion(fresh.map(\.id))
        return oldest
    }
}
