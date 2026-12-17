//
//  MessagesStore+Send.swift
//  Bloom
//

import DequeModule
import Foundation
import OSLog

@MainActor
extension MessagesStore {
    nonisolated static func formatted(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }

    func send(_ text: String, asReply: Bool = true) {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty, let backend else { return }

        let pendingID = nextPendingID
        nextPendingID -= 1
        let item = pendingMessage(body, id: pendingID, asReply: asReply)
        markAppearing(item.renderID)
        appendItem(item)

        Task {
            await deliver(item, backend: backend)
        }
    }

    private func pendingMessage(_ body: String, id: Int, asReply: Bool) -> MessageItem {
        guard asReply else {
            return MessageItem(
                id: id,
                clientMessageId: UUID().uuidString,
                content: body,
                date: Self.formatted(.now),
                me: true
            )
        }
        return replyPendingMessage(body, id: id)
    }

    private func replyPendingMessage(_ body: String, id: Int) -> MessageItem {
        let target = replyTarget
        replyTarget = nil
        // A reply joins the target's flat thread. Typing in an open thread without a target
        // answers the thread root, so the message lands in the thread that is already open.
        let targetID = target.flatMap { $0.id > 0 ? $0.id : nil }
        let rootID = targetID.map { threadRoot(for: $0) } ?? threadRootID
        let replyToID = targetID ?? threadRootID
        let rootItem = rootID.flatMap { id in data.first { $0.id == id } }
        let preview = targetID == nil
            ? (replyToID == rootID ? rootItem?.content : nil)
            : target?.content
        return MessageItem(
            id: id,
            clientMessageId: UUID().uuidString,
            content: body,
            date: Self.formatted(.now),
            me: true,
            replyToID: replyToID,
            replyPreview: preview,
            threadRootID: rootID
        )
    }

    private func deliver(_ item: MessageItem, backend: any BloomAPI) async {
        do {
            try await createPendingChatIfNeeded(backend)
        } catch {
            await finishSendFailure(item, error: error)
            return
        }
        await deliverMessage(item, backend: backend)
    }

    /// A lost response must not erase a bubble the server already stored: retry with the same
    /// client id (the backend dedupes on it) and keep the row on screen if every attempt fails.
    private func deliverMessage(_ item: MessageItem, backend: any BloomAPI) async {
        let parentID = item.replyToID ?? -1
        for attempt in 0 ..< Self.sendAttempts {
            guard data.contains(where: { $0.id == item.id }) else { return }
            do {
                let message = try await backend.sendMessage(
                    chatID: chatID,
                    content: item.content,
                    clientMessageID: item.clientMessageId ?? "",
                    replyToID: parentID > 0 ? parentID : -1
                )
                resolvePending(item, message: message)
                unsentMessageIDs.remove(item.id)
                onMessageSent?(chatID, message)
                return
            } catch {
                guard attempt + 1 < Self.sendAttempts else {
                    await finishSendFailure(item, error: error)
                    return
                }
                try? await Task.sleep(for: .milliseconds(Self.sendRetryDelay * (attempt + 1)))
            }
        }
    }

    private func finishSendFailure(_ item: MessageItem, error: any Error) async {
        // The row stays: the server may have stored the message even though its response was
        // lost. The echo or a sync resolves it; until then the bubble keeps its sending pill.
        unsentMessageIDs.insert(item.id)
        Logger.bloom.error("message send failed: \(error, privacy: .public)")
        await sync()
    }

    /// Resends rows a failed send left on screen, reusing each row's client id.
    func retryUnsentMessages() async {
        guard !isRetryingUnsent, let backend, !unsentMessageIDs.isEmpty else { return }
        isRetryingUnsent = true
        defer { isRetryingUnsent = false }
        let pendingIDs = unsentMessageIDs
        for id in pendingIDs {
            guard let item = data.first(where: { $0.id == id }) else {
                unsentMessageIDs.remove(id)
                continue
            }
            await deliver(item, backend: backend)
        }
    }

    static let sendAttempts = 3
    static let sendRetryDelay = 400

    /// The loaded root of `id`'s flat thread. Walks `reply_to` so a stale
    /// immediate-parent `threadRootID` cannot open a second thread.
    func threadRoot(for id: Int) -> Int {
        var current = id
        var seen = Set<Int>()
        while seen.insert(current).inserted, let item = data.first(where: { $0.id == current }) {
            guard let parent = item.replyToID, parent != current else {
                return item.threadRootID ?? current
            }
            guard data.contains(where: { $0.id == parent }) else {
                return item.threadRootID ?? parent
            }
            current = parent
        }
        return current
    }

    private func createPendingChatIfNeeded(_ backend: any BloomAPI) async throws {
        if let task = createChatTask {
            try await task.value
            return
        }
        guard chatID < 0, let recipient = pendingRecipient else { return }
        let task = Task<Void, any Error> {
            let created = try await backend.createChat(with: recipient)
            let oldID = chatID
            chatID = created.id
            chat = created
            pendingRecipient = nil
            onChatCreated?(oldID, created)
        }
        createChatTask = task
        defer { createChatTask = nil }
        try await task.value
    }

    private func resolvePending(_ item: MessageItem, message: DecryptedMessageWithReply) {
        let pendingIndex = data.firstIndex { $0.id == item.id }
            ?? data.firstIndex { $0.id < 0 && $0.clientMessageId == item.clientMessageId }
        let existingIndex = data.firstIndex { $0.id == message.id }
        unsentMessageIDs.remove(item.id)
        // The WebSocket echo can land before this HTTP response. It is already in `data`, but it
        // was built without the pending fallbacks. Merge those in and keep the bubble the user
        // already sees, so a reply never loses its root or quote when the response lands.
        if let existingIndex {
            mergeEcho(at: existingIndex, pending: pendingIndex, item: item, message: message)
            noteSeen(message)
            return
        }
        guard let pendingIndex else {
            noteSeen(message)
            return
        }
        replaceItem(
            at: pendingIndex,
            with: data[pendingIndex].merging(message, currentUserID: currentUserID)
        )
        noteSeen(message)
    }

    /// The echo can land before the HTTP response: keep the bubble already on screen and merge
    /// the pending fallbacks into it instead of replacing it.
    private func mergeEcho(
        at existingIndex: Int,
        pending pendingIndex: Int?,
        item: MessageItem,
        message: DecryptedMessageWithReply
    ) {
        let existing = data[existingIndex]
        guard let pendingIndex, pendingIndex != existingIndex else {
            replaceItem(
                at: existingIndex,
                with: existing.merging(message, currentUserID: currentUserID, fallback: item)
            )
            return
        }
        let merged = item.merging(message, currentUserID: currentUserID, fallback: existing)
        replaceItem(at: pendingIndex, with: merged)
        removeItem(at: existingIndex)
        if existing.renderID != merged.renderID {
            clearAppearing(existing.renderID)
        }
    }

    /// A sync can return the message a lost send already stored: adopt the pending row instead
    /// of appending a duplicate, keeping its local quote and thread fallbacks.
    func adoptPending(for message: DecryptedMessageWithReply, in items: inout [MessageItem]) -> Bool {
        guard let clientID = message.clientMessageId,
              let index = items.firstIndex(where: { $0.id < 0 && $0.clientMessageId == clientID })
        else { return false }
        let pending = items[index]
        items[index] = pending.merging(message, currentUserID: currentUserID)
        unsentMessageIDs.remove(pending.id)
        return true
    }

    /// The server marks a message as read by the other side; the bubble shows the tick.
    func noteSeen(_ message: DecryptedMessageWithReply) {
        guard message.seen != nil else { return }
        lastSeenId = max(lastSeenId, message.id)
    }
}
