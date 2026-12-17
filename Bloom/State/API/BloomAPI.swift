//
//  BloomAPI.swift
//  Bloom
//

import Foundation

@MainActor
protocol BloomAPI: AnyObject {
    var onChatsUpdate: (@MainActor (Data) -> Void)? { get set }
    var onUserUpdate: (@MainActor (User) -> Void)? { get set }
    var onConnectionUpdate: (@MainActor (Bool) -> Void)? { get set }
    var onMessageUpdate: (@MainActor (DecryptedMessageWithReply) -> Void)? { get set }
    var onMessagesSeen: (@MainActor (MessageSeenEvent) -> Void)? { get set }
    var onTypingUpdate: (@MainActor (TypingUpdateEvent) -> Void)? { get set }
    var isConnected: Bool { get }
    var bloomRootMemory: BloomRootMemory { get }

    func initialize() async throws
    func restoreSession() async throws -> Data?
    func register() async throws -> (recoveryPhrase: String?, userJSON: Data)
    func login(recoveryKey: String) async throws -> Data
    func messages(chatID: Int, beforeID: Int, sourceType: String) async throws -> [DecryptedMessageWithReply]
    func syncMessages(chatID: Int, afterID: Int) async throws -> [DecryptedMessageWithReply]
    func loadThreadMessages(_ page: ThreadPage) async throws -> [DecryptedMessageWithReply]
    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws
    func sendMessage(
        chatID: Int,
        content: String,
        clientMessageID: String,
        replyToID: Int
    ) async throws -> DecryptedMessageWithReply
    func openChat(chatID: Int) async throws
    func closeChat(chatID: Int) async throws
    func startTyping(chatID: Int) async throws
    func stopTyping(chatID: Int) async throws
    func searchUsers(query: String) async throws -> [User]
    func user(id: String) async throws -> User
    func editUser(_ request: EditRequest) async throws -> User
    func freshUser(id: String) async throws -> User
    func createChat(with user: User) async throws -> ChatResponse
    func setChatMuted(chatID: Int, isMuted: Bool) async throws
    func setChatPinned(chatID: Int, isPinned: Bool) async throws
    func blockUser(id: String) async throws
    func unblockUser(id: String) async throws
    func isUserBlocked(id: String) async throws -> Bool
    func reportUser(id: String, reason: String) async throws
    func deleteAccount() async throws
    func savedRecoveryKey() -> String?
    func recoveryPhrase() -> String?
    func clearCredentials()
    func clearRecoveryKey()
    func registerPushToken(token: String, environment: String) async throws
    func unregisterPushToken(token: String) async throws

    func startSync()
    func stopSync()
    func freeMemory()
    func startUserUpdates()
    func stopUserUpdates()
}

extension BloomAPI {
    var bloomRootMemory: BloomRootMemory {
        .zero
    }
}
