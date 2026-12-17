//
//  MessagesStoreThreadTests.swift
//  Bloom
//

@testable import Bloom
import Foundation
import Testing

@Suite("Messages store threads")
struct MessagesStoreThreadTests {
    private static func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0 ..< 200 {
            if condition() {
                return true
            }
            await Task.yield()
        }
        return condition()
    }

    private static func root(id: Int, content: String = "root") -> MessageItem {
        MessageItem(id: id, content: content, date: "", me: false)
    }

    private static func message(
        id: Int,
        clientMessageID: String? = nil,
        threadRootID: Int? = nil,
        replyTo: DecryptedMessage? = nil,
        content: String = "hi"
    ) -> DecryptedMessageWithReply {
        DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id,
                chatId: 1,
                clientMessageId: clientMessageID,
                threadRootId: threadRootID,
                content: content,
                authorId: "user_me",
                timestamp: 1_700_000_000 + Int64(id),
                createdAt: Date(timeIntervalSince1970: TimeInterval(1_700_000_000 + id))
            ),
            replyTo: replyTo
        )
    }

    @Test("Quotes the open thread root when no message is tapped")
    func sendInOpenThreadQuotesRoot() async {
        let api = FakeAPI()
        api.sendResult = .success(Self.message(id: 42))
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")
        store.replaceAll([Self.root(id: 7, content: "parent")])
        store.threadRootID = 7

        store.send("hi")

        #expect(store.data.last?.replyToID == 7)
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.replyPreview == "parent")

        let resolved = await Self.eventually { store.data.last?.id == 42 }
        #expect(resolved)
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.replyPreview == "parent")
        #expect(api.sentMessages.first?.replyToID == 7)
    }

    @Test("An echo without reply fields keeps the pending quote and root")
    func echoWithoutReplyKeepsPendingMetadata() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me")
        let pending = MessageItem(
            id: -1,
            clientMessageId: "client-1",
            content: "hi",
            date: "",
            me: true,
            replyToID: 7,
            replyPreview: "parent",
            threadRootID: 7
        )
        store.replaceAll([Self.root(id: 7, content: "parent"), pending])

        store.receive(Self.message(id: 42, clientMessageID: "client-1"))

        #expect(store.data.map(\.id) == [7, 42])
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.replyToID == 7)
        #expect(store.data.last?.replyPreview == "parent")
        #expect(store.data.last?.renderID == pending.renderID)
    }

    @Test("A repeated echo does not erase the reply already on screen")
    func repeatedEchoKeepsReply() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me")
        let item = MessageItem(
            id: 42,
            clientMessageId: "client-1",
            content: "hi",
            date: "",
            me: true,
            replyToID: 7,
            replyPreview: "parent",
            threadRootID: 7
        )
        store.replaceAll([Self.root(id: 7, content: "parent"), item])

        store.receive(Self.message(id: 42, clientMessageID: "client-1"))

        #expect(store.data.count == 2)
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.replyToID == 7)
        #expect(store.data.last?.replyPreview == "parent")
    }

    @Test("The send response merges an echo that arrived without a client id")
    func sendResponseMergesEchoWithoutClientID() async {
        let api = FakeAPI()
        api.sendResult = .success(Self.message(id: 42))
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")
        store.replaceAll([Self.root(id: 7, content: "parent")])
        store.threadRootID = 7

        store.send("hi")
        let pendingRenderID = store.data.last?.renderID
        store.receive(Self.message(id: 42))

        let resolved = await Self.eventually { store.data.map(\.id) == [7, 42] }
        #expect(resolved)
        #expect(store.data.last?.renderID == pendingRenderID)
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.replyPreview == "parent")
        #expect(store.data.last?.replyToID == 7)
    }

    @Test("An empty quoted body falls back to the local preview")
    func emptyQuotedBodyFallsBack() {
        let parent = DecryptedMessage(
            id: 7,
            chatId: 1,
            content: "",
            authorId: "user_1",
            timestamp: 1_700_000_007,
            createdAt: Date(timeIntervalSince1970: 1_700_000_007)
        )
        let item = MessageItem(
            Self.message(id: 42, replyTo: parent),
            currentUserID: "user_me",
            fallbackReplyToID: 7,
            fallbackReplyPreview: "parent",
            fallbackThreadRootID: 7
        )
        #expect(item.replyToID == 7)
        #expect(item.replyPreview == "parent")
        #expect(item.threadRootID == 7)
    }

    @Test("A zero thread root is not treated as a thread")
    func zeroThreadRootIsIgnored() {
        let item = MessageItem(
            Self.message(id: 42, threadRootID: 0),
            currentUserID: "user_me",
            fallbackThreadRootID: 7
        )
        #expect(item.threadRootID == 7)
    }

    @Test("A read receipt keeps the quote and thread root")
    func seenKeepsReplyMetadata() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me")
        let reply = MessageItem(
            id: 8,
            content: "reply",
            date: "",
            me: true,
            replyToID: 7,
            replyPreview: "root",
            threadRootID: 7
        )
        store.replaceAll([reply])

        store.applySeen(MessageSeenEvent(
            type: "message.seen",
            userId: "peer",
            chatId: 1,
            seenAt: Date(),
            lastReadMessageId: 8,
            messages: [8]
        ))

        #expect(store.data.first?.seenAt != nil)
        #expect(store.data.first?.replyToID == 7)
        #expect(store.data.first?.replyPreview == "root")
        #expect(store.data.first?.threadRootID == 7)
    }

    @Test("Loads a thread through the SDK and keeps its root object")
    func loadsThreadThroughSDK() async {
        let api = FakeAPI()
        let root = Self.message(id: 7, content: "root")
        let reply = Self.message(id: 8, threadRootID: 7, replyTo: root.message)
        api.threadResult = .success([root, reply])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        await store.loadThread(7)

        #expect(store.data.map(\.id) == [7, 8])
        #expect(store.data.first?.threadRootID == nil)
        #expect(store.data.last?.threadRootID == 7)
        #expect(api.threadRequests.count == 1)
        #expect(api.threadRequests.first?.messageID == 7)
        #expect(api.threadRequests.first?.count == 100)
    }
}
