//
//  BloomManager.swift
//  Bloom
//

import Foundation
import Observation
import OSLog

@Observable
@MainActor
final class BloomManager {
    enum Startup {
        case starting
        case ready
        case failed
    }

    var currentUser: User?
    var conversations: [ChatResponse] = []
    private(set) var startup: Startup = .starting
    private(set) var startupError: String?
    var hasRestoredSession = false
    var hasLoadedChats = false
    var hasChatListError = false
    var isPinLimitReached = false
    private(set) var isConnected = false
    var typingChatIDs: Set<Int> = []

    @ObservationIgnored let backend: any BloomAPI
    @ObservationIgnored var typingExpiryTasks: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored weak var activeMessagesStore: MessagesStore?
    /// Kept after the chat closes so the profile can estimate the export size.
    @ObservationIgnored weak var lastMessagesStore: MessagesStore?
    @ObservationIgnored nonisolated(unsafe) var pushTokenObserver: NSObjectProtocol?
    var nextPendingChatID = -1
    var pendingChats: [Int: ChatResponse] = [:]

    var bloomRootMemory: BloomRootMemory {
        backend.bloomRootMemory
    }

    func freeMemory() {
        backend.freeMemory()
    }

    init(backend: any BloomAPI) {
        self.backend = backend
        isConnected = backend.isConnected

        backend.onUserUpdate = { [weak self] user in self?.currentUser = user }

        backend.onConnectionUpdate = { [weak self] connected in
            guard let self else { return }
            let wasConnected = isConnected
            isConnected = connected
            if !connected {
                clearTyping()
            }

            if connected, !wasConnected {
                registerPushTokenIfPossible()
                if let store = activeMessagesStore {
                    Task { await store.sync() }
                }
            }
        }

        backend.onMessageUpdate = { [weak self] message in self?.handleIncomingMessage(message) }
        backend.onMessagesSeen = { [weak self] event in self?.handleMessagesSeen(event) }
        backend.onTypingUpdate = { [weak self] event in self?.handleTypingUpdate(event) }

        observePushTokenChanges()

        Task { await start() }
    }

    deinit {
        if let pushTokenObserver {
            NotificationCenter.default.removeObserver(pushTokenObserver)
        }
    }

    func start() async {
        startup = .starting
        startupError = nil
        do {
            try await backend.initialize()
        } catch {
            Logger.bloom.error("backend failed to start: \(error, privacy: .public)")
            startupError = error.localizedDescription
            startup = .failed
            return
        }

        await restoreSession()

        startup = .ready
    }

    /// A missing or expired session is a normal state: the app opens on the welcome screen.
    private func restoreSession() async {
        guard let data = try? await backend.restoreSession() else { return }

        do {
            let user = try BloomRootJSON.makeDecoder().decode(User.self, from: data)
            hasRestoredSession = true
            setupSession(user: user)
        } catch {
            Logger.bloom.error("restored session decode failed: \(error, privacy: .public)")
        }
    }

    func registerUser() async -> (user: User?, mnemonic: String?) {
        let result: (recoveryPhrase: String?, userJSON: Data)
        do {
            result = try await backend.register()
        } catch {
            Logger.bloom.error("register failed: \(error, privacy: .public)")
            return (nil, nil)
        }

        do {
            let user = try BloomRootJSON.makeDecoder().decode(User.self, from: result.userJSON)
            setupSession(user: user)
            return (user, result.recoveryPhrase)
        } catch {
            // The account exists now and the phrase is the only way back into it:
            // hand it over even though the session could not be set up.
            Logger.bloom.error("registered user decode failed: \(error, privacy: .public)")
            return (nil, result.recoveryPhrase)
        }
    }

    func loginUser(recoveryKey: String? = nil) async -> User? {
        guard let key = recoveryKey ?? backend.savedRecoveryKey() else { return nil }

        do {
            let data = try await backend.login(recoveryKey: key)
            let user = try BloomRootJSON.makeDecoder().decode(User.self, from: data)
            setupSession(user: user)
            return user
        } catch {
            Logger.bloom.error("login failed: \(error, privacy: .public)")
            return nil
        }
    }

    func checkSession() -> Bool {
        backend.savedRecoveryKey() != nil
    }

    func recoveryPhrase() -> String? {
        backend.recoveryPhrase()
    }

    func searchUsers(_ query: String) async throws -> [User] {
        try await backend.searchUsers(query: query)
    }

    func user(id: String) async -> User? {
        do {
            return try await backend.user(id: id)
        } catch {
            Logger.bloom.error("user load failed: \(error, privacy: .public)")
            return nil
        }
    }

    func freshUser(id: String) async -> User? {
        do {
            return try await backend.freshUser(id: id)
        } catch {
            Logger.bloom.error("fresh user load failed: \(error, privacy: .public)")
            return nil
        }
    }

    func openChat(with user: User) async -> Int? {
        if let existing = conversations.first(where: { $0.recipient?.id == user.id }) {
            return existing.id
        }
        if let pending = pendingChats.values.first(where: { $0.recipient?.id == user.id }) {
            return pending.id
        }

        let tempID = nextPendingChatID
        nextPendingChatID -= 1
        let rawChat = RawChat(
            id: tempID,
            members: [user],
            handshake: nil,
            title: nil,
            type: "direct",
            createdAt: .now, isMuted: nil
        )
        let chat = ChatResponse(rawChat: rawChat, me: currentUser, recipient: user)
        pendingChats[tempID] = chat
        return tempID
    }

    private func setupSession(user: User) {
        currentUser = user
        backend.startUserUpdates()
        startSyncingChats()
        registerPushTokenIfPossible()
    }

    private func startSyncingChats() {
        hasLoadedChats = false
        hasChatListError = false
        clearTyping()
        backend.onChatsUpdate = { [weak self] data in
            self?.parseAndSetChats(data)
        }
        backend.startSync()
        isConnected = backend.isConnected
    }

    func stopSyncingChats() {
        backend.stopSync()
        backend.onChatsUpdate = nil
        isConnected = false
        clearTyping()
    }

    private func parseAndSetChats(_ data: Data) {
        applyChats(data)
    }

    private func applyChats(_ data: Data) {
        defer { hasLoadedChats = true }

        do {
            let chats = try BloomRootJSON.makeDecoder().decode([ChatResponse].self, from: data)
            conversations = ChatOrdering.sorted(chats)
            hasChatListError = false
        } catch {
            hasChatListError = true
            Logger.bloom.error("chat list decode failed: \(error, privacy: .public)")
        }
    }
}
