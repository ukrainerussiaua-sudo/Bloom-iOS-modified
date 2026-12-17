//
//  FakeAPI.swift
//  Bloom
//

@testable import Bloom
import Foundation

struct StubError: Error {}

struct SentMessage {
    let chatID: Int
    let content: String
    let replyToID: Int
}

@MainActor
final class FakeAPI: BloomAPI {
    var onChatsUpdate: (@MainActor (Data) -> Void)?
    var onUserUpdate: (@MainActor (User) -> Void)?
    var onConnectionUpdate: (@MainActor (Bool) -> Void)?
    var onMessageUpdate: (@MainActor (DecryptedMessageWithReply) -> Void)?
    var onMessagesSeen: (@MainActor (MessageSeenEvent) -> Void)?
    var onTypingUpdate: (@MainActor (TypingUpdateEvent) -> Void)?
    var isConnected = true

    var initializeError: Error?
    var restoreData: Data?
    var restoreError: Error?
    var registerResult: (recoveryPhrase: String?, userJSON: Data)?
    var loginData: Data?
    var messagesResult: Result<[DecryptedMessageWithReply], Error>?
    var messagesPages: [Result<[DecryptedMessageWithReply], Error>] = []
    var syncResult: Result<[DecryptedMessageWithReply], Error>?
    var threadResult: Result<[DecryptedMessageWithReply], Error>?
    var sendResult: Result<DecryptedMessageWithReply, Error>?
    var searchResult: Result<[User], Error>?
    var userResult: Result<User, Error>?
    var editUserResult: Result<User, Error>?
    var createChatResult: Result<ChatResponse, Error>?
    var deleteAccountError: Error?
    var savedKey: String?

    private(set) var initializeCount = 0
    private(set) var syncStartCount = 0
    private(set) var syncStopCount = 0
    private(set) var userUpdateStartCount = 0
    private(set) var userUpdateStopCount = 0
    private(set) var clearedCredentials = false
    private(set) var clearedRecoveryKey = false
    private(set) var deletedAccount = false
    private(set) var sentMessages: [SentMessage] = []
    private(set) var createChatCount = 0
    private(set) var messageRequests: [(beforeID: Int, sourceType: String)] = []
    struct ThreadRequest {
        let chatID: Int
        let messageID: Int
        let beforeID: Int
        let afterID: Int
        let count: Int

        init(_ page: ThreadPage) {
            chatID = page.chatID
            messageID = page.messageID
            beforeID = page.beforeID
            afterID = page.afterID
            count = page.count
        }
    }

    private(set) var threadRequests: [ThreadRequest] = []
    private(set) var seenMessages: [(chatID: Int, messageIDs: [Int])] = []
    private(set) var loginKeys: [String] = []
    private(set) var searchQueries: [String] = []

    func initialize() async throws {
        initializeCount += 1
        if let initializeError {
            throw initializeError
        }
    }

    func restoreSession() throws -> Data? {
        if let restoreError {
            throw restoreError
        }
        return restoreData
    }

    func register() async throws -> (recoveryPhrase: String?, userJSON: Data) {
        guard let registerResult else { throw StubError() }
        return registerResult
    }

    func login(recoveryKey: String) async throws -> Data {
        loginKeys.append(recoveryKey)
        guard let loginData else { throw StubError() }
        return loginData
    }

    func messages(chatID: Int, beforeID: Int, sourceType: String) async throws -> [DecryptedMessageWithReply] {
        messageRequests.append((beforeID, sourceType))
        if !messagesPages.isEmpty {
            return try messagesPages.removeFirst().get()
        }
        guard let messagesResult else { throw StubError() }
        return try messagesResult.get()
    }

    func syncMessages(chatID: Int, afterID: Int) async throws -> [DecryptedMessageWithReply] {
        guard let syncResult else { throw StubError() }
        return try syncResult.get()
    }

    func loadThreadMessages(_ page: ThreadPage) async throws -> [DecryptedMessageWithReply] {
        threadRequests.append(ThreadRequest(page))
        guard let threadResult else { throw StubError() }
        return try threadResult.get()
    }

    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws {
        seenMessages.append((chatID, messageIDs))
    }

    func sendMessage(
        chatID: Int,
        content: String,
        clientMessageID: String,
        replyToID: Int
    ) async throws -> DecryptedMessageWithReply {
        sentMessages.append(SentMessage(chatID: chatID, content: content, replyToID: replyToID))
        guard let sendResult else { throw StubError() }
        return try sendResult.get()
    }

    func openChat(chatID _: Int) async throws {}

    func closeChat(chatID _: Int) async throws {}

    func startTyping(chatID _: Int) async throws {}

    func stopTyping(chatID _: Int) async throws {}

    func searchUsers(query: String) async throws -> [User] {
        searchQueries.append(query)
        guard let searchResult else { throw StubError() }
        return try searchResult.get()
    }

    func user(id: String) async throws -> User {
        guard let userResult else { throw StubError() }
        return try userResult.get()
    }

    func freshUser(id: String) async throws -> User {
        try await user(id: id)
    }

    func editUser(_ request: EditRequest) async throws -> User {
        guard let editUserResult else { throw StubError() }
        return try editUserResult.get()
    }

    func createChat(with user: User) async throws -> ChatResponse {
        createChatCount += 1
        guard let createChatResult else { throw StubError() }
        return try createChatResult.get()
    }

    func setChatMuted(chatID: Int, isMuted: Bool) async throws {}
    func setChatPinned(chatID: Int, isPinned: Bool) async throws {}

    func blockUser(id _: String) async throws {}
    func unblockUser(id _: String) async throws {}
    func isUserBlocked(id _: String) async throws -> Bool { false }
    func reportUser(id _: String, reason _: String) async throws {}

    func deleteAccount() async throws {
        if let deleteAccountError {
            throw deleteAccountError
        }
        deletedAccount = true
    }

    func savedRecoveryKey() -> String? {
        savedKey
    }

    func recoveryPhrase() -> String? {
        nil
    }

    func clearCredentials() {
        clearedCredentials = true
        savedKey = nil
        restoreData = nil
    }

    func clearRecoveryKey() {
        clearedRecoveryKey = true
        savedKey = nil
    }

    func registerPushToken(token _: String, environment _: String) async throws {}
    func unregisterPushToken(token _: String) async throws {}
    func freeMemory() {}

    func startSync() {
        syncStartCount += 1
    }

    func stopSync() {
        syncStopCount += 1
    }

    func startUserUpdates() {
        userUpdateStartCount += 1
    }

    func stopUserUpdates() {
        userUpdateStopCount += 1
    }
}
