//
//  BloomManagerChatTests.swift
//  Bloom
//

@testable import Bloom
import Foundation
import Testing

@Suite("Bloom manager chats")
struct BloomManagerChatTests {
    @Test("Replaces the chat list from a backend update")
    func appliesChatUpdates() async throws {
        let api = FakeAPI()
        api.loginData = try Fixtures.userJSON(Fixtures.user())
        let manager = BloomManager(backend: api)
        _ = await manager.loginUser(recoveryKey: "key")

        try api.onChatsUpdate?(Fixtures.chatsJSON([7, 8]))

        #expect(Set(manager.conversations.map(\.id)) == [7, 8])
        #expect(manager.hasLoadedChats)
    }

    @Test("Keeps the previous chat list when an update is malformed")
    func keepsChatsOnBrokenUpdate() async throws {
        let api = FakeAPI()
        api.loginData = try Fixtures.userJSON(Fixtures.user())
        let manager = BloomManager(backend: api)
        _ = await manager.loginUser(recoveryKey: "key")
        try api.onChatsUpdate?(Fixtures.chatsJSON([7]))

        api.onChatsUpdate?(Data("{\"id\":".utf8))

        #expect(manager.conversations.map(\.id) == [7])
        #expect(manager.hasChatListError)
    }

    @Test("Clears the chat list error once a readable payload arrives")
    func clearsChatListError() async throws {
        let api = FakeAPI()
        api.loginData = try Fixtures.userJSON(Fixtures.user())
        let manager = BloomManager(backend: api)
        _ = await manager.loginUser(recoveryKey: "key")
        api.onChatsUpdate?(Data("{\"id\":".utf8))

        try api.onChatsUpdate?(Fixtures.chatsJSON([7]))

        #expect(manager.hasChatListError == false)
    }

    @Test("Opens a chat once and keeps it pending until a message is sent")
    func openChatInsertsOnce() async throws {
        let api = FakeAPI()
        let manager = BloomManager(backend: api)
        let peer = Fixtures.user("user_1", name: "Ann")

        let first = try #require(await manager.openChat(with: peer))
        let second = await manager.openChat(with: peer)

        #expect(first < 0)
        #expect(second == first)
        #expect(manager.pendingChats[first]?.recipient?.id == "user_1")
        #expect(manager.conversations.isEmpty)
    }

    @Test("Reuses a chat that already exists")
    func reusesExistingChat() async throws {
        let api = FakeAPI()
        api.loginData = try Fixtures.userJSON(Fixtures.user())
        let manager = BloomManager(backend: api)
        _ = await manager.loginUser(recoveryKey: "key")
        try api.onChatsUpdate?(Fixtures.chatsJSON([7]))

        let id = await manager.openChat(with: Fixtures.user("user_1", name: "Ann"))

        #expect(id == 7)
        #expect(manager.pendingChats.isEmpty)
    }

    @Test("Searches users and propagates failures")
    func searchesUsers() async throws {
        let api = FakeAPI()
        api.searchResult = .success([Fixtures.user("user_1")])
        let manager = BloomManager(backend: api)

        let found = try await manager.searchUsers("ann")
        #expect(found.map(\.id) == ["user_1"])
        #expect(api.searchQueries == ["ann"])

        api.searchResult = .failure(StubError())
        await #expect(throws: StubError.self) {
            try await manager.searchUsers("ann")
        }
    }

    @Test("Keeps pinned chats above a chat that just received a message")
    func incomingMessageKeepsPinnedFirst() {
        let manager = BloomManager(backend: FakeAPI())
        manager.conversations = [
            Self.chat(id: 1, pinned: true),
            Self.chat(id: 2, pinned: false),
            Self.chat(id: 3, pinned: false),
        ]

        manager.handleIncomingMessage(Self.incoming(id: 20, chatID: 2))

        #expect(manager.conversations.map(\.id) == [1, 2, 3])
        #expect(manager.conversations[1].lastMessage?.id == 20)
    }

    @Test("Reactivates the messages store after leaving a chat")
    func reactivatesMessagesStore() {
        let manager = BloomManager(backend: FakeAPI())
        let store = manager.makeMessagesStore(chatID: 1)
        manager.activateMessagesStore(store)
        manager.deactivateMessagesStore(store)

        manager.activateMessagesStore(store)

        #expect(manager.activeMessagesStore === store)
    }

    private static func chat(id: Int, pinned: Bool) -> ChatResponse {
        ChatResponse(
            rawChat: RawChat(
                id: id,
                members: nil,
                handshake: nil,
                title: "Chat \(id)",
                type: "direct",
                createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                online: nil,
                lastSeenAt: nil,
                isMuted: nil,
                isPinned: pinned,
                pinnedAt: pinned ? Date(timeIntervalSince1970: 1_700_000_000) : nil
            )
        )
    }

    private static func incoming(id: Int, chatID: Int) -> DecryptedMessageWithReply {
        DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id,
                chatId: chatID,
                content: "hello",
                authorId: "user_1",
                timestamp: 1_700_000_000 + Int64(id),
                createdAt: Date(timeIntervalSince1970: 1_700_000_000 + Double(id))
            )
        )
    }

    @Test("Builds a message store bound to the current user")
    func makesMessagesStore() async throws {
        let api = FakeAPI()
        api.loginData = try Fixtures.userJSON(Fixtures.user())
        let manager = BloomManager(backend: api)
        _ = await manager.loginUser(recoveryKey: "key")
        api.messagesResult = .success([
            Fixtures.message(id: 1, authorId: "user_me"),
            Fixtures.message(id: 2, authorId: "user_1"),
        ])

        let store = manager.makeMessagesStore(chatID: 5)
        await store.load()

        #expect(store.data.map(\.me) == [true, false])
    }
}
