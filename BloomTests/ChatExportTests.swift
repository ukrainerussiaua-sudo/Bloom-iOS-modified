//
//  ChatExportTests.swift
//  Bloom
//

@testable import Bloom
import Foundation
import Testing

@Suite("Chat export")
struct ChatExportTests {
    @Test("Exports the whole history when the store has not loaded yet")
    func exportsWithoutLoadedStore() async {
        let api = FakeAPI()
        api.syncResult = .success([Fixtures.message(id: 1), Fixtures.message(id: 2)])
        api.messagesResult = .success([])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        let items = await store.exportMessages()

        #expect(items?.map(\.id) == [1, 2])
    }

    @Test("Returns nil instead of a partial export when a page fails")
    func refusesPartialExport() async {
        let api = FakeAPI()
        api.syncResult = .failure(StubError())
        api.messagesResult = .failure(StubError())
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        let items = await store.exportMessages()

        #expect(items == nil)
    }

    @Test("The JSON file carries the messages")
    func jsonExport() throws {
        let file = try ChatExport.file(
            title: "Chat",
            format: .json,
            messages: [MessageItem(Fixtures.message(id: 1), currentUserID: "user_me")]
        )
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any]
        let messages = json?["messages"] as? [[String: Any]]
        #expect(messages?.count == 1)
        #expect(messages?.first?["text"] as? String == "hello")
    }
}
