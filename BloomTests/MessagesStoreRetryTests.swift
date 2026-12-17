//
//  MessagesStoreRetryTests.swift
//  Bloom
//

@testable import Bloom
import Foundation
import Testing

@Suite("Messages store retries")
struct MessagesStoreRetryTests {
    private static func reply(
        id: Int,
        clientMessageID: String? = nil
    ) -> DecryptedMessageWithReply {
        DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id,
                chatId: 1,
                clientMessageId: clientMessageID,
                content: "hi",
                authorId: "user_me",
                timestamp: 1_700_000_000 + Int64(id),
                createdAt: Date(timeIntervalSince1970: TimeInterval(1_700_000_000 + id))
            )
        )
    }

    @Test("Adopts a stored send instead of duplicating it")
    func syncAdoptsStoredSend() async {
        let api = FakeAPI()
        api.syncResult = .success([Self.reply(id: 42, clientMessageID: "client-1")])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")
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
        store.replaceAll([
            MessageItem(id: 1, content: "older", date: "", me: false),
            pending,
        ])
        store.unsentMessageIDs.insert(-1)

        await store.sync()

        #expect(store.data.map(\.id) == [1, 42])
        #expect(store.data.last?.renderID == pending.renderID)
        #expect(store.data.last?.replyPreview == "parent")
        #expect(store.data.last?.threadRootID == 7)
        #expect(store.unsentMessageIDs.isEmpty)
    }

    @Test("Resends a kept row after a failure")
    func retryResolvesKeptRow() async {
        let api = FakeAPI()
        api.sendResult = .failure(StubError())
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        store.send("hi")
        try? await Task.sleep(for: .seconds(2))
        #expect(store.data.first?.id == -1)

        let clientID = store.data.first?.clientMessageId
        api.sendResult = .success(Self.reply(id: 43, clientMessageID: clientID))
        await store.retryUnsentMessages()

        #expect(store.data.map(\.id) == [43])
        #expect(store.unsentMessageIDs.isEmpty)
    }

    private static func createdChat() -> ChatResponse {
        ChatResponse(
            rawChat: RawChat(
                id: 2,
                members: nil,
                handshake: nil,
                title: nil,
                type: "direct",
                createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                online: nil,
                lastSeenAt: nil,
                isMuted: nil,
                isPinned: nil,
                pinnedAt: nil
            )
        )
    }

    @Test("Creates a pending chat only once for back-to-back sends")
    func pendingChatCreatedOnce() async {
        let api = FakeAPI()
        api.createChatResult = .success(Self.createdChat())
        api.sendResult = .success(Self.reply(id: 50))
        let store = MessagesStore(
            chatID: -1,
            pendingRecipient: Fixtures.user("user_1", name: "Ann"),
            backend: api,
            currentUserID: "user_me"
        )

        store.send("first")
        store.send("second")

        #expect(await eventually { api.sentMessages.count == 2 })
        #expect(api.createChatCount == 1)
    }
}
