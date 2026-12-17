//
//  BloomManager+Mute.swift
//  Bloom
//

import OSLog

extension BloomManager {
    func setChatMuted(chatID: Int, isMuted: Bool) async {
        do {
            try await backend.setChatMuted(chatID: chatID, isMuted: isMuted)
        } catch {
            Logger.bloom.error("chat mute failed: \(error, privacy: .public)")
            return
        }

        guard let index = conversations.firstIndex(where: { $0.id == chatID }) else { return }
        var chat = conversations[index]
        chat.rawChat.isMuted = isMuted
        conversations[index] = chat
    }
}
