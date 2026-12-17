import OSLog

@MainActor
extension MessagesStore {
    /// Adds or removes the peer's typing bubble. The bubble is a regular row, so the feed animates
    /// it like a message and the next incoming message can reuse its identity.
    func setPeerTyping(_ typing: Bool) {
        guard chatID >= 0 else { return }
        if typing {
            beginTyping()
        } else {
            endTyping()
        }
    }

    private func beginTyping() {
        typingRemovalTask?.cancel()
        typingRemovalTask = nil
        guard !peerIsTyping else { return }
        peerIsTyping = true
        // A stop event keeps the bubble for a moment; a message can still morph it.
        guard !data.contains(where: { $0.isTyping }) else { return }
        let item = MessageItem(
            id: Self.typingItemID,
            content: "",
            date: "",
            me: false,
            isTyping: true
        )
        typingRenderID = item.renderID
        markAppearing(item.renderID)
        appendItem(item)
    }

    private func endTyping() {
        guard peerIsTyping else { return }
        peerIsTyping = false
        typingRemovalTask?.cancel()
        typingRemovalTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, let self else { return }
            self.removeTypingItem()
        }
    }

    private func removeTypingItem() {
        typingRemovalTask = nil
        guard !peerIsTyping, let index = data.firstIndex(where: { $0.isTyping }) else { return }
        if let renderID = typingRenderID {
            clearAppearing(renderID)
        }
        typingRenderID = nil
        removeItem(at: index)
    }

    func startTyping() {
        guard chatID > 0, let backend else { return }
        let chatID = chatID

        Task {
            do {
                try await backend.startTyping(chatID: chatID)
            } catch {
                Logger.bloom.error("start typing failed: \(error, privacy: .public)")
            }
        }
    }

    func stopTyping() {
        guard chatID > 0, let backend else { return }
        let chatID = chatID

        Task {
            do {
                try await backend.stopTyping(chatID: chatID)
            } catch {
                Logger.bloom.error("stop typing failed: \(error, privacy: .public)")
            }
        }
    }
}
