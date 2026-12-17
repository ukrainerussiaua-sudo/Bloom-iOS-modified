//
//  MessageItem.swift
//  Bloom
//

import Foundation

nonisolated struct MessageItem: Identifiable, Hashable, Sendable {
    let id: Int
    let clientMessageId: String?
    let content: String
    let date: String
    let sentAt: Date
    let me: Bool
    let renderID: UUID
    let isOnlyEmojis: Bool
    let isSingleEmoji: Bool
    let emojiSize: CGFloat
    /// When the other side read this message; nil until the server reports it.
    let seenAt: Date?
    /// A local placeholder bubble for the peer's typing state, never persisted.
    let isTyping: Bool
    /// The message this one answers, as the server reports it.
    let replyToID: Int?
    /// The quoted text, kept locally so the quote renders before the parent is loaded.
    let replyPreview: String?
    /// The root of the flat thread this message belongs to; nil for a root itself.
    let threadRootID: Int?
    /// How many replies the server says the whole thread has, including ones not loaded here.
    let threadReplyCount: Int?

    /// The id that identifies the thread in the UI: the root for a reply, the message itself for a root.
    var threadID: Int {
        threadRootID ?? id
    }

    /// Old rows can predate `thread_root_id`; their reply chain still identifies the flat thread.
    func withThreadRootID(_ root: Int) -> MessageItem {
        MessageItem(
            id: id,
            clientMessageId: clientMessageId,
            content: content,
            date: date,
            sentAt: sentAt,
            me: me,
            renderID: renderID,
            seenAt: seenAt,
            isTyping: isTyping,
            replyToID: replyToID,
            replyPreview: replyPreview,
            threadRootID: root,
            threadReplyCount: threadReplyCount
        )
    }

    init(
        id: Int,
        clientMessageId: String? = nil,
        content: String,
        date: String,
        sentAt: Date = .now,
        me: Bool,
        renderID: UUID = UUID(),
        seenAt: Date? = nil,
        isTyping: Bool = false,
        replyToID: Int? = nil,
        replyPreview: String? = nil,
        threadRootID: Int? = nil,
        threadReplyCount: Int? = nil
    ) {
        self.id = id
        self.clientMessageId = clientMessageId
        self.content = content
        self.date = date
        self.sentAt = sentAt
        self.me = me
        self.renderID = renderID
        self.seenAt = seenAt
        self.isTyping = isTyping
        self.replyToID = replyToID
        self.replyPreview = replyPreview
        self.threadRootID = threadRootID
        self.threadReplyCount = threadReplyCount
        isOnlyEmojis = content.isOnlyEmojis
        let count = content.count
        isSingleEmoji = count == 1 && isOnlyEmojis
        switch count {
        case 0: emojiSize = 0
        case 1: emojiSize = 120
        case 2: emojiSize = 80
        default: emojiSize = max(32, 120 / (CGFloat(count) * 0.75))
        }
    }
}

extension MessageItem {
    /// `fallback` keeps the locally quoted text when the server echo omits `reply_to`.
    init(
        _ message: DecryptedMessageWithReply,
        currentUserID: String,
        renderID: UUID = UUID(),
        fallbackReplyToID: Int? = nil,
        fallbackReplyPreview: String? = nil,
        fallbackThreadRootID: Int? = nil
    ) {
        let replyToID = Self.validID(message.replyTo?.id) ?? fallbackReplyToID
        let preview = (message.replyTo?.content.isEmpty == false ? message.replyTo?.content : nil)
            ?? fallbackReplyPreview
        let explicitRoot = Self.validID(message.threadRootId)
            ?? Self.validID(message.replyTo?.threadRootId)
        let root = explicitRoot
            ?? fallbackThreadRootID
            ?? Self.validID(message.replyTo?.id)
        self.init(
            id: message.id,
            clientMessageId: message.clientMessageId,
            content: message.content,
            date: MessagesStore.formatted(message.date),
            sentAt: message.date,
            me: message.authorId == currentUserID,
            renderID: renderID,
            seenAt: message.seen,
            replyToID: replyToID,
            replyPreview: preview,
            // The server's thread_root_id is authoritative. A pending send already knows the
            // root, so keep it before guessing from the quoted message: for a reply to a reply,
            // replyTo.id is not the root and would push the message out of the open thread.
            threadRootID: root == message.id ? nil : root,
            threadReplyCount: message.thread?.replyCount
        )
    }

    /// Merges a server copy into the row already on screen. The server wins where it has a
    /// value, but an omitted reply, root, client id or seen date never erases what we know.
    func merging(
        _ message: DecryptedMessageWithReply,
        currentUserID: String,
        fallback: MessageItem? = nil
    ) -> MessageItem {
        let source = fallback ?? self
        let incoming = MessageItem(
            message,
            currentUserID: currentUserID,
            renderID: renderID,
            fallbackReplyToID: source.replyToID,
            fallbackReplyPreview: source.replyPreview,
            fallbackThreadRootID: source.threadRootID
        )
        let clientID = (incoming.clientMessageId?.isEmpty == false ? incoming.clientMessageId : nil)
            ?? source.clientMessageId
            ?? clientMessageId
        return merged(with: incoming, source: source, message: message, clientID: clientID)
    }

    private func merged(
        with incoming: MessageItem,
        source: MessageItem,
        message: DecryptedMessageWithReply,
        clientID: String?
    ) -> MessageItem {
        MessageItem(
            id: incoming.id,
            clientMessageId: clientID,
            content: incoming.content.isEmpty
                ? (content.isEmpty ? source.content : content)
                : incoming.content,
            date: incoming.date,
            sentAt: incoming.sentAt,
            me: message.authorId.isEmpty ? me : incoming.me,
            renderID: renderID,
            seenAt: incoming.seenAt ?? seenAt ?? source.seenAt,
            isTyping: incoming.isTyping,
            replyToID: incoming.replyToID ?? source.replyToID ?? replyToID,
            replyPreview: incoming.replyPreview ?? source.replyPreview ?? replyPreview,
            threadRootID: incoming.threadRootID ?? source.threadRootID ?? threadRootID,
            threadReplyCount: incoming.threadReplyCount ?? source.threadReplyCount ?? threadReplyCount
        )
    }

    private static func validID(_ id: Int?) -> Int? {
        guard let id, id > 0 else { return nil }
        return id
    }
}
