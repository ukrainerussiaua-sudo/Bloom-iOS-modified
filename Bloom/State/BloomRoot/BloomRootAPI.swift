import Foundation
import OSLog

@MainActor
final class BloomRootAPI: BloomAPI {
    var onChatsUpdate: (@MainActor (Data) -> Void)?
    var onUserUpdate: (@MainActor (User) -> Void)?
    var onConnectionUpdate: (@MainActor (Bool) -> Void)?
    var onMessageUpdate: (@MainActor (DecryptedMessageWithReply) -> Void)?
    var onMessagesSeen: (@MainActor (MessageSeenEvent) -> Void)?
    var onTypingUpdate: (@MainActor (TypingUpdateEvent) -> Void)?

    let client: BloomRootClient
    /// False until the first chat payload arrives, so a late connection can refill a skeleton screen.
    private var hasReceivedChats = false
    private var chatsObserver: BloomRootChatsObserver?
    private var userObserver: BloomRootUserObserver?
    private var connectionObserver: BloomRootConnectionListener?
    private var messagesObserver: BloomRootMessagesObserver?
    private var messagesSeenObserver: BloomRootMessagesSeenObserver?
    private var typingObserver: BloomRootTypingObserver?

    var isConnected: Bool {
        client.isWebSocketConnected()
    }

    var bloomRootMemory: BloomRootMemory {
        client.memoryUsage()
    }

    init(client: BloomRootClient) {
        self.client = client
    }

    func initialize() async throws {
        try await client.initialize()
    }

    func restoreSession() async throws -> Data? {
        try await client.restoreSession().userJSON
    }

    func register() async throws -> (recoveryPhrase: String?, userJSON: Data) {
        let result = try await client.register()
        guard let userJSON = result.userJSON else {
            throw BloomAPIError.missingPayload
        }

        saveRecoveryKey(result.rawRecoveryKey)
        return (try? MnemonicPhrase.phrase(fromRawKey: result.rawRecoveryKey), userJSON)
    }

    func login(recoveryKey: String) async throws -> Data {
        let rawKey = try MnemonicPhrase.rawKey(from: recoveryKey)
        let result = try await client.login(rawRecoveryKey: rawKey)
        guard let userJSON = result.userJSON else {
            throw BloomAPIError.missingPayload
        }

        saveRecoveryKey(rawKey)
        return userJSON
    }

    func sendMessage(
        chatID: Int,
        content: String,
        clientMessageID: String,
        replyToID: Int
    ) async throws -> DecryptedMessageWithReply {
        try await client.sendMessage(
            chatID: chatID,
            replyToID: replyToID,
            content: content,
            clientMessageID: clientMessageID
        )
    }

    func openChat(chatID: Int) async throws {
        try await client.openChat(chatID: chatID)
    }

    func closeChat(chatID: Int) async throws {
        try await client.closeChat(chatID: chatID)
    }

    func startTyping(chatID: Int) async throws {
        try await client.startTyping(chatID: chatID)
    }

    func stopTyping(chatID: Int) async throws {
        try await client.stopTyping(chatID: chatID)
    }

    func searchUsers(query: String) async throws -> [User] {
        try await client.searchUsers(query: query)
    }

    func createChat(with user: User) async throws -> ChatResponse {
        try await client.createChat(CreateChatRequest(userId: user.id))
    }

    func setChatMuted(chatID: Int, isMuted: Bool) async throws {
        try await client.setChatMuted(chatID: chatID, isMuted: isMuted)
    }

    func setChatPinned(chatID: Int, isPinned: Bool) async throws {
        try await client.setChatPinned(chatID: chatID, isPinned: isPinned)
    }

    func savedRecoveryKey() -> String? {
        ICloudKeychain.read()
    }

    func recoveryPhrase() -> String? {
        guard let rawKey = ICloudKeychain.read() else { return nil }
        return try? MnemonicPhrase.phrase(fromRawKey: rawKey)
    }

    func clearCredentials() {
        client.clearCredentials()
    }

    func clearRecoveryKey() {
        ICloudKeychain.delete()
    }

    func freeMemory() {
        client.freeMemory()
    }

    static func isNotFound(_ error: Error) -> Bool {
        let description = String(describing: error).lowercased()
        return description.contains("404") || description.contains("not found")
    }

    private func saveRecoveryKey(_ rawKey: String) {
        do {
            try ICloudKeychain.save(rawKey)
        } catch {
            Logger.bloom.error("icloud keychain save failed: \(error, privacy: .public)")
        }
    }
}

extension BloomRootAPI {
    func startUserUpdates() {
        guard userObserver == nil else { return }

        let observer = BloomRootUserObserver { [weak self] user in
            self?.onUserUpdate?(user)
        }
        userObserver = observer
        client.registerUserListener(observer)
    }

    func stopUserUpdates() {
        client.unregisterUserListener()
        userObserver = nil
    }

    func startSync() {
        onConnectionUpdate?(client.isWebSocketConnected())
        guard chatsObserver == nil else { return }

        let connection = BloomRootConnectionListener { [weak self] connected in
            guard let self else { return }
            onConnectionUpdate?(connected)
            // Connected after a failed first fetch: ask again instead of leaving the list on its skeleton.
            if connected, !hasReceivedChats {
                refreshChats()
            }
        }
        connectionObserver = connection
        client.registerConnectionListener(connection)

        let observer = BloomRootChatsObserver { [weak self] in self?.deliverChats($0) }
        chatsObserver = observer
        client.registerChatsListener(observer)

        let messages = BloomRootMessagesObserver { [weak self] in self?.onMessageUpdate?($0) }
        messagesObserver = messages
        client.registerMessagesListener(messages)

        registerMessagesSeenUpdates()

        let typing = BloomRootTypingObserver { [weak self] in self?.onTypingUpdate?($0) }
        typingObserver = typing
        client.registerTypingListener(typing)

        client.startChatsSync()
        onConnectionUpdate?(client.isWebSocketConnected())
        refreshChats()
    }

    func stopSync() {
        client.stopChatsSync()
        hasReceivedChats = false
        client.unregisterChatsListener()
        chatsObserver = nil
        client.unregisterMessagesListener()
        messagesObserver = nil
        client.unregisterMessagesSeenListener()
        messagesSeenObserver = nil
        client.unregisterTypingListener()
        typingObserver = nil
        client.unregisterConnectionListener()
        connectionObserver = nil
        onConnectionUpdate?(false)
    }

    private func registerMessagesSeenUpdates() {
        let seen = BloomRootMessagesSeenObserver { [weak self] event in
            self?.onMessagesSeen?(event)
        }
        messagesSeenObserver = seen
        client.registerMessagesSeenListener(seen)
    }

    private func deliverChats(_ data: Data) {
        hasReceivedChats = true
        onChatsUpdate?(data)
    }

    private func refreshChats() {
        Task { [weak self] in
            guard let self else { return }

            do {
                let data = try await self.client.getChatsData()
                self.deliverChats(data)
            } catch {
                guard Self.isNotFound(error) else { return }
                self.deliverChats(Data("[]".utf8))
            }
        }
    }
}
