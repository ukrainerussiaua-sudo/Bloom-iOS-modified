//
//  MessagesStoreLoadTests.swift
//  Bloom
//

@testable import Bloom
import Testing

@Suite("Messages store load")
struct MessagesStoreLoadTests {
    private static func messages(_ ids: ClosedRange<Int>) -> [DecryptedMessageWithReply] {
        ids.map { Fixtures.message(id: $0) }
    }

    @Test("Merges cached messages with the latest page")
    func loadMergesCacheAndLatest() async {
        let api = FakeAPI()
        api.messagesPages = [
            .success(Self.messages(1 ... 3)),
            .success(Self.messages(3 ... 5)),
        ]
        api.syncResult = .success([])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        await store.load()

        #expect(store.data.map(\.id) == [1, 2, 3, 4, 5])
        #expect(api.messageRequests.map(\.sourceType) == ["storage", "auto"])
    }

    @Test("Loads older history after the latest page without duplicates")
    func loadAddsOlderWithoutDuplicates() async {
        let api = FakeAPI()
        api.messagesPages = [
            .success(Self.messages(21 ... 40)),
            .success(Self.messages(21 ... 40)),
            .success(Self.messages(1 ... 20)),
        ]
        api.syncResult = .success([])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        await store.load()
        let loaded = await eventually {
            store.data.count == 40 && !store.isLoadingOlder
        }

        #expect(loaded)
        #expect(store.data.map(\.id) == Array(1 ... 40))
    }
}
