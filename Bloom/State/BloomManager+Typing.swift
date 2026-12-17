import Foundation
import OSLog

@MainActor
extension BloomManager {
    func openChat(id: Int) async {
        guard id > 0 else { return }

        do {
            try await backend.openChat(chatID: id)
        } catch {
            Logger.bloom.error("open chat failed: \(error, privacy: .public)")
        }
    }

    func closeChat(id: Int) async {
        guard id > 0 else { return }

        do {
            try await backend.closeChat(chatID: id)
        } catch {
            Logger.bloom.error("close chat failed: \(error, privacy: .public)")
        }
    }

    func isTyping(chatID: Int) -> Bool {
        typingChatIDs.contains(chatID)
    }

    func handleTypingUpdate(_ event: TypingUpdateEvent) {
        guard event.chatId > 0 else { return }

        clearTyping(chatID: event.chatId)

        guard event.isTyping else { return }

        typingChatIDs.insert(event.chatId)
        typingExpiryTasks[event.chatId] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, let self else { return }
            self.typingChatIDs.remove(event.chatId)
            self.typingExpiryTasks[event.chatId] = nil
        }
    }

    func clearTyping(chatID: Int) {
        typingExpiryTasks[chatID]?.cancel()
        typingExpiryTasks[chatID] = nil
        typingChatIDs.remove(chatID)
    }

    func clearTyping() {
        for task in typingExpiryTasks.values {
            task.cancel()
        }
        typingExpiryTasks.removeAll()
        typingChatIDs.removeAll()
    }
}
