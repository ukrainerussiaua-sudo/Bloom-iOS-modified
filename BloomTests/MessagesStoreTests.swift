//
//  MessagesStoreTests.swift
//  Bloom
//

@testable import Bloom
import Foundation
import Testing

@Suite("Messages store")
struct MessagesStoreTests {
    /// `send` starts an unstructured task, so the assertion waits for its result.
    private static func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0 ..< 200 {
            if condition() {
                return true
            }
            await Task.yield()
        }
        return condition()
    }

    private static func message(id: Int) -> DecryptedMessageWithReply {
        DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id,
                chatId: 1,
                content: "hi",
                authorId: "user_me",
                timestamp: 1_700_000_042,
                createdAt: Date(timeIntervalSince1970: 1_700_000_042)
            )
        )
    }

    @Test("Loads messages sorted by id")
    func loadsMessagesSorted() async {
        let api = FakeAPI()
        api.messagesResult = .success([
            Fixtures.message(id: 3),
            Fixtures.message(id: 1),
            Fixtures.message(id: 2),
        ])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        await store.load()

        #expect(store.data.map(\.id) == [1, 2, 3])
        #expect(store.isLoading == false)
        #expect(store.loadFailed == false)
    }

    @Test("Marks own messages")
    func marksOwnMessages() async {
        let api = FakeAPI()
        api.messagesResult = .success([
            Fixtures.message(id: 1, authorId: "user_me"),
            Fixtures.message(id: 2, authorId: "user_1"),
        ])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        await store.load()

        #expect(store.data.map(\.me) == [true, false])
    }

    @Test("Reports a failed load")
    func reportsFailedLoad() async {
        let api = FakeAPI()
        api.messagesResult = .failure(StubError())
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        await store.load()

        #expect(store.loadFailed)
        #expect(store.data.isEmpty)
        #expect(store.isLoading == false)
    }

    @Test("Shows the message immediately and replaces it with the server copy")
    func sendsOptimistically() async {
        let api = FakeAPI()
        api.sendResult = .success(Fixtures.message(id: 10, content: "hi"))
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        store.send("  hi \n")
        #expect(store.data.count == 1)
        #expect(store.data.first?.id == -1)
        let renderID = store.data.first?.renderID

        let replaced = await Self.eventually { store.data.first?.id == 10 }
        #expect(replaced)
        #expect(store.data.first?.renderID == renderID)
        #expect(api.sentMessages.first?.content == "hi")
    }

    @Test("Keeps the pending message and retries when sending fails")
    func keepsFailedSendVisible() async {
        let api = FakeAPI()
        api.sendResult = .failure(StubError())
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        store.send("hi")
        #expect(store.data.count == 1)

        try? await Task.sleep(for: .seconds(2))
        #expect(store.data.count == 1)
        #expect(store.data.first?.id == -1)
        #expect(store.unsentMessageIDs == [-1])
        #expect(api.sentMessages.count == 3)
    }

    @Test("Ignores empty messages")
    func ignoresEmptyMessage() {
        let api = FakeAPI()
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        store.send("   \n ")

        #expect(store.data.isEmpty)
        #expect(api.sentMessages.isEmpty)
    }

    @Test("Records the seen id when the server confirms it")
    func recordsSeenID() async {
        let api = FakeAPI()
        api.sendResult = .success(Fixtures.message(id: 11, seen: true))
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        store.send("hi")

        let seen = await Self.eventually { store.lastSeenId == 11 }
        #expect(seen)
    }

    @Test("A store without a backend stays empty")
    func previewStoreIsInert() async {
        let store = MessagesStore()

        await store.load()
        store.send("hi")

        #expect(store.data.isEmpty)
        #expect(store.isLoading == false)
        #expect(store.loadFailed == false)
    }

    @Test("Keeps a reply in its thread when the echo arrives before the send response")
    func mergesEchoBeforeSendResponse() async {
        let api = FakeAPI()
        let echo = DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: 42,
                chatId: 1,
                content: "hi",
                authorId: "user_me",
                timestamp: 1_700_000_042,
                createdAt: Date(timeIntervalSince1970: 1_700_000_042)
            )
        )
        api.sendResult = .success(echo)
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")
        let target = MessageItem(id: 7, content: "parent", date: "", me: false)
        store.replaceAll([target])
        store.beginReply(target)

        store.send("hi")
        store.receive(echo)

        let merged = await Self.eventually { store.data.map(\.id) == [7, 42] }
        #expect(merged)
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.replyToID == 7)
        #expect(store.data.last?.replyPreview == "parent")
        #expect(api.sentMessages.first?.replyToID == 7)
    }

    @Test("Keeps local reply metadata when a load response omits it")
    func loadKeepsLocalReplyMetadata() async {
        let api = FakeAPI()
        api.messagesResult = .success([Self.message(id: 42)])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")
        store.replaceAll([
            MessageItem(
                id: 42,
                content: "hi",
                date: "",
                me: true,
                replyToID: 7,
                replyPreview: "parent",
                threadRootID: 7
            ),
        ])

        await store.load()

        #expect(store.data.count == 1)
        #expect(store.data.first?.threadRootID == 7)
        #expect(store.data.first?.replyToID == 7)
        #expect(store.data.first?.replyPreview == "parent")
    }

    @Test("Infers a missing thread root from the reply chain")
    func infersThreadRootFromReplyChain() {
        let store = MessagesStore()
        let root = MessageItem(id: 7, content: "root", date: "", me: false)
        let reply = MessageItem(id: 8, content: "reply", date: "", me: false, replyToID: 7)

        store.replaceAll([root, reply])

        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.threadID == 7)
    }

    @Test("Corrects an immediate-parent guess for a reply to a reply")
    func correctsImmediateParentThreadRoot() {
        let store = MessagesStore()
        let root = MessageItem(id: 7, content: "root", date: "", me: false)
        let reply = MessageItem(id: 8, content: "reply", date: "", me: false, replyToID: 7)
        let nested = MessageItem(id: 9, content: "nested", date: "", me: false, replyToID: 8, threadRootID: 8)
        let pending = MessageItem(id: -1, content: "pending", date: "", me: true, replyToID: 8, threadRootID: 8)
        let orphan = MessageItem(id: 10, content: "orphan", date: "", me: false, threadRootID: 7)
        let child = MessageItem(id: 11, content: "child", date: "", me: false, replyToID: 10)

        store.replaceAll([root, reply, nested, pending, orphan, child])

        #expect(store.data.first { $0.id == 9 }?.threadRootID == 7)
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.data.last?.threadID == 7)
    }

    @Test("Keeps the grouped rows in sync with the messages")
    func rebuildsRows() async {
        let api = FakeAPI()
        api.messagesResult = .success([
            Fixtures.message(id: 1, authorId: "user_1"), Fixtures.message(id: 2, authorId: "user_1"),
        ])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        await store.load()

        let messageIDs = store.rows.compactMap { row -> Int? in
            if case let .message(item, _, _) = row {
                return item.id
            }
            return nil
        }
        #expect(messageIDs == store.data.map(\.id))
    }
}
