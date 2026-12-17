//
//  BloomManager+Messages.swift
//  Bloom
//

import Foundation

@MainActor
extension BloomManager {
    func makeMessagesStore(chatID: Int) -> MessagesStore {
        let chat = conversations.first { $0.id == chatID } ?? pendingChats[chatID]
        return MessagesStore(
            chatID: chatID,
            chat: chat,
            pendingRecipient: chatID < 0 ? chat?.recipient : nil,
            backend: backend,
            currentUserID: currentUser?.id ?? "",
            onChatCreated: { [weak self] oldID, created in
                guard let self else { return }
                pendingChats.removeValue(forKey: oldID)
                if !conversations.contains(where: { $0.id == created.id }) {
                    conversations.insert(created, at: 0)
                }
            },
            onMessageSent: { [weak self] chatID, message in
                guard let self, let index = conversations.firstIndex(where: { $0.id == chatID })
                else {
                    return
                }
                promote(index, message: message)
            }
        )
    }

    func activateMessagesStore(_ store: MessagesStore) {
        activeMessagesStore = store
        lastMessagesStore = store
    }

    func deactivateMessagesStore(_ store: MessagesStore) {
        if activeMessagesStore === store {
            activeMessagesStore = nil
        }
    }

    func handleIncomingMessage(_ message: DecryptedMessageWithReply) {
        guard let chatID = message.chatId else { return }

        if message.authorId != currentUser?.id {
            clearTyping(chatID: chatID)
        }

        if let index = conversations.firstIndex(where: { $0.id == chatID }) {
            promote(index, message: message)
        }

        if activeMessagesStore?.chatID == chatID {
            activeMessagesStore?.receive(message)
        }
    }

    func handleMessagesSeen(_ event: MessageSeenEvent) {
        guard activeMessagesStore?.chatID == event.chatId else { return }
        activeMessagesStore?.applySeen(event)
    }

    private func promote(_ index: Int, message: DecryptedMessageWithReply) {
        conversations[index].lastMessage = message
        conversations = ChatOrdering.sorted(conversations)
    }
}
