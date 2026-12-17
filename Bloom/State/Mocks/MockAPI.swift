//
//  MockAPI.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    final class MockAPI: BloomAPI {
        var onChatsUpdate: (@MainActor (Data) -> Void)?
        var onUserUpdate: (@MainActor (User) -> Void)?
        var onConnectionUpdate: (@MainActor (Bool) -> Void)?
        var onMessageUpdate: (@MainActor (DecryptedMessageWithReply) -> Void)?
        var onMessagesSeen: (@MainActor (MessageSeenEvent) -> Void)?
        var onTypingUpdate: (@MainActor (TypingUpdateEvent) -> Void)?

        var isConnected: Bool {
            scenario != .error
        }

        private let scenario = MockScenario.current
        private let latency = Duration.milliseconds(150)
        private var recoveryKey: String?
        private var syncTask: Task<Void, Never>?
        private var messagesByChat: [Int: [DecryptedMessageWithReply]] = [:]
        private var chatState = MockChatState()
        var blockedUserIDs: Set<String> = ProcessInfo.processInfo.arguments.contains("-MockBlockedUser")
            ? ["user_1"]
            : []
        var me = MockData.me

        func initialize() async throws {}

        func restoreSession() async throws -> Data? {
            nil
        }

        func register() async throws -> (recoveryPhrase: String?, userJSON: Data) {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            recoveryKey = MockData.mnemonic
            return try (MockData.mnemonic, MockData.encoded(MockData.me))
        }

        func login(recoveryKey: String) async throws -> Data {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            self.recoveryKey = recoveryKey
            return try MockData.encoded(MockData.me)
        }

        func messages(chatID: Int, beforeID: Int, sourceType _: String) async throws -> [DecryptedMessageWithReply] {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            let all = messages(for: chatID)
            return beforeID > 0
                ? Array(all.filter { $0.id < beforeID }.suffix(20))
                : Array(all.suffix(20))
        }

        func syncMessages(chatID: Int, afterID: Int) async throws -> [DecryptedMessageWithReply] {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            return messages(for: chatID).filter { $0.id > afterID }
        }

        func loadThreadMessages(_ page: ThreadPage) async throws -> [DecryptedMessageWithReply] {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            let all = messages(for: page.chatID)
            let rootID = all.first { $0.message.id == page.messageID }?.message.threadRootId ?? page.messageID
            var thread = all.filter { $0.message.id == rootID || $0.message.threadRootId == rootID }
            if page.beforeID > 0 {
                thread = thread.filter { $0.message.id < page.beforeID }
                return Array(thread.suffix(page.count))
            }
            if page.afterID > 0 {
                thread = thread.filter { $0.message.id > page.afterID }
            }
            return Array(thread.prefix(page.count))
        }

        func markMessagesSeen(chatID _: Int, messageIDs _: [Int]) async throws {}

        func sendMessage(
            chatID: Int,
            content: String,
            clientMessageID: String,
            replyToID: Int
        ) async throws -> DecryptedMessageWithReply {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            var stored = messages(for: chatID)
            let replyTo = stored.first { $0.message.id == replyToID }?.message
            let threadRootID = replyTo.map { $0.threadRootId ?? $0.id }
            let message = DecryptedMessageWithReply(
                message: DecryptedMessage(
                    id: (stored.last?.id ?? 0) + 1,
                    clientMessageId: clientMessageID,
                    threadRootId: threadRootID,
                    content: content,
                    authorId: MockData.me.id,
                    timestamp: Int64(Date().timeIntervalSince1970 * 1000),
                    createdAt: .now
                ),
                replyTo: replyTo
            )
            stored.append(message)
            messagesByChat[chatID] = stored
            return message
        }

        func openChat(chatID _: Int) async throws {}

        func closeChat(chatID _: Int) async throws {}

        func startTyping(chatID _: Int) async throws {}

        func stopTyping(chatID _: Int) async throws {}

        func searchUsers(query: String) async throws -> [User] {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            let text = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? MockData.people : MockData.people.filter { user in
                user.username.lowercased().contains(text)
                    || (user.displayName ?? "").lowercased().contains(text)
            }
        }

        func user(id: String) async throws -> User {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            guard let user = MockData.people.first(where: { $0.id == id }) ?? (id == me.id ? me : nil) else {
                throw BloomAPIError.missingPayload
            }
            return user
        }

        func freshUser(id: String) async throws -> User {
            try await user(id: id)
        }

        func createChat(with user: User) async throws -> ChatResponse {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            let chat = MockData.chat(with: user)
            messagesByChat[chat.id] = MockData.messages(forChatID: chat.id)
            return ChatResponse(
                rawChat: RawChat(
                    id: chat.id,
                    members: nil,
                    handshake: nil,
                    title: chat.title,
                    type: chat.type,
                    createdAt: chat.createdAt,
                    isMuted: nil
                ),
                me: chat.me,
                recipient: chat.recipient,
                lastMessage: chat.lastMessage,
                chatFingerprint: chat.chatFingerprint
            )
        }

        func setChatMuted(chatID: Int, isMuted: Bool) async throws {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            chatState.setMuted(chatID, isMuted)
            if let data = chatState.encodedChats() {
                onChatsUpdate?(data)
            }
        }

        func setChatPinned(chatID: Int, isPinned: Bool) async throws {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            chatState.setPinned(chatID, isPinned)
            if let data = chatState.encodedChats() {
                onChatsUpdate?(data)
            }
        }

        func savedRecoveryKey() -> String? {
            recoveryKey
        }

        func clearRecoveryKey() {
            recoveryKey = nil
        }

        func clearCredentials() {
            recoveryKey = nil
        }

        func registerPushToken(token: String, environment: String) async throws {}

        func unregisterPushToken(token: String) async throws {}

        func recoveryPhrase() -> String? {
            MockData.mnemonic
        }

        func startSync() {
            syncTask?.cancel()
            onConnectionUpdate?(isConnected)
            syncTask = Task { @MainActor in
                try? await Task.sleep(for: latency)
                guard !Task.isCancelled, let data = chatState.encodedChats() else { return }
                onChatsUpdate?(data)
            }
        }

        func stopSync() {
            syncTask?.cancel()
            syncTask = nil
            onConnectionUpdate?(false)
        }

        func freeMemory() {}

        func startUserUpdates() {}

        func stopUserUpdates() {}

        private func messages(for chatID: Int) -> [DecryptedMessageWithReply] {
            if let stored = messagesByChat[chatID] {
                return stored
            }

            let seeded = MockData.messages(forChatID: chatID)
            messagesByChat[chatID] = seeded
            return seeded
        }

        func failIfNeeded() throws {
            if scenario == .error {
                throw BloomAPIError.unavailable
            }
        }
    }
#endif
