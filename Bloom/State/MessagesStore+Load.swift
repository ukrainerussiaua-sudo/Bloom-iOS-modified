//
//  MessagesStore+Load.swift
//  Bloom
//

import DequeModule
import Foundation
import OSLog

@MainActor
extension MessagesStore {
    func load() async {
        guard chatID >= 0, let backend else { return }

        isLoading = true
        loadFailed = false
        hasMore = false
        defer { isLoading = false }

        await loadCached(backend)
        hasMore = data.count >= 20
        if hasMore {
            Task { await loadOlder(cacheOnly: true) }
        }
        await loadLatest(backend)
        await loadNewer(backend)
        isLoading = false
        restoreSeenState()
        markIncomingAsSeen()
        if hasMore {
            Task { await loadOlder() }
        }
    }

    /// Context-menu preview: latest page only, never the stale storage copy and never mark seen.
    func loadPreview() async {
        guard chatID >= 0, let backend else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let messages = try await backend.messages(chatID: chatID, beforeID: 0, sourceType: "auto")
            replaceData(with: messages)
        } catch {
            loadFailed = true
            Logger.bloom.error("preview messages load failed: \(error, privacy: .public)")
        }
    }

    private func loadCached(_ backend: any BloomAPI) async {
        do {
            let messages = try await backend.messages(chatID: chatID, beforeID: 0, sourceType: "storage")
            guard !messages.isEmpty else { return }
            replaceData(with: messages)
            Logger.bloom.info("cached messages loaded: \(messages.count, privacy: .public)")
        } catch {
            Logger.bloom.error("cached messages load failed: \(error, privacy: .public)")
        }
    }

    private func loadLatest(_ backend: any BloomAPI) async {
        do {
            let messages = try await backend.messages(chatID: chatID, beforeID: 0, sourceType: "auto")
            mergeData(with: messages)
            hasMore = messages.count >= 20
            Logger.bloom.info("latest: \(messages.count, privacy: .public) hasMore \(self.hasMore, privacy: .public)")
        } catch {
            if data.isEmpty {
                loadFailed = true
            }
            hasMore = data.count >= 20
            Logger.bloom.error("load failed: \(error, privacy: .public) \(self.data.count, privacy: .public)")
        }
    }

    private func loadNewer(_ backend: any BloomAPI) async {
        let newestID = data.map(\.id).filter { $0 > 0 }.max() ?? 0
        guard newestID > 0 else { return }

        do {
            let messages = try await backend.syncMessages(chatID: chatID, afterID: newestID)
            mergeData(with: messages)
        } catch {
            Logger.bloom.error("messages sync failed: \(error, privacy: .public)")
        }
    }

    /// Restores read receipts after a relaunch: history carries `seen_at`, the live event does not replay.
    private func restoreSeenState() {
        let seen = data.lazy.filter { $0.seenAt != nil }.map(\.id).max() ?? 0
        lastSeenId = max(lastSeenId, seen)
    }

    private func replaceData(with messages: [DecryptedMessageWithReply]) {
        var existing: [Int: MessageItem] = [:]
        for item in data where item.id > 0 {
            existing[item.id] = item
        }

        let typing = typingPlaceholder(for: messages)
        var pending = data.filter { $0.id < 0 && !$0.isTyping }
        let confirmed = messages
            .sorted { $0.id < $1.id }
            .map { message -> MessageItem in
                if let previous = existing[message.id] {
                    return previous.merging(message, currentUserID: currentUserID)
                }
                if let clientID = message.clientMessageId,
                   let index = pending.firstIndex(where: { $0.clientMessageId == clientID })
                {
                    return pending.remove(at: index).merging(message, currentUserID: currentUserID)
                }
                return MessageItem(message, currentUserID: currentUserID)
            }
        replaceAll(confirmed + pending + (typing.map { [$0] } ?? []))
    }

    /// A bulk load keeps the typing bubble unless it also brought the message that ended it.
    private func typingPlaceholder(for messages: [DecryptedMessageWithReply]) -> MessageItem? {
        guard let typing = data.first(where: { $0.isTyping }) else { return nil }
        let existingIDs = Set(data.lazy.filter { !$0.isTyping }.map(\.id))
        let hasNewerIncoming = messages.contains {
            $0.authorId != currentUserID && !existingIDs.contains($0.id) && $0.date >= typing.sentAt
        }
        guard !hasNewerIncoming else {
            dropTyping()
            return nil
        }
        return typing
    }

    private func dropTyping() {
        typingRemovalTask?.cancel()
        typingRemovalTask = nil
        peerIsTyping = false
        typingRenderID = nil
    }

    func mergeData(with messages: [DecryptedMessageWithReply]) {
        guard !messages.isEmpty else { return }

        var items = Array(data)
        let addedIncoming = merge(messages, into: &items, typing: items.first { $0.isTyping })
        if addedIncoming {
            items.removeAll { $0.isTyping }
            dropTyping()
        }

        let pending = items.filter { $0.id < 0 }
        let confirmed = items.filter { $0.id >= 0 }.sorted { $0.id < $1.id }
        replaceAll(confirmed + pending)
    }

    private func merge(
        _ messages: [DecryptedMessageWithReply],
        into items: inout [MessageItem],
        typing: MessageItem?
    ) -> Bool {
        var addedIncoming = false
        for message in messages.sorted(by: { $0.id < $1.id }) {
            if let index = items.firstIndex(where: { $0.id == message.id }) {
                items[index] = items[index].merging(message, currentUserID: currentUserID)
            } else if !adoptPending(for: message, in: &items) {
                items.append(MessageItem(message, currentUserID: currentUserID))
                if let typing, message.authorId != currentUserID, message.date >= typing.sentAt {
                    addedIncoming = true
                }
            }
        }
        return addedIncoming
    }

    func sync() async {
        guard let backend, chatID > 0, !isLoading, !isLoadingOlder, !isSyncing else { return }

        let newestID = data.map(\.id).filter { $0 > 0 }.max() ?? 0
        guard newestID > 0 else { return }

        isSyncing = true
        defer { isSyncing = false }

        do {
            let messages = try await backend.syncMessages(chatID: chatID, afterID: newestID)
            guard !messages.isEmpty else { return }

            let existing = Set(data.map(\.id))
            mergeData(with: messages)
            markIncomingAsSeen()

            if let lastNew = messages.filter({ !existing.contains($0.id) }).max(by: { $0.id < $1.id }) {
                onMessageSent?(chatID, lastNew)
            }
        } catch {
            Logger.bloom.error("messages sync failed: \(error, privacy: .public)")
        }
    }
}
