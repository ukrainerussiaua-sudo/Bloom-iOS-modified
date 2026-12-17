//
//  MockChatState.swift
//  Bloom
//

#if DEBUG
    import Foundation

    struct MockChatState {
        var mutedChatIDs: Set<Int> = []
        var pinnedChatIDs: Set<Int> = []
        var pinnedAtByChatID: [Int: Date] = [:]

        mutating func setMuted(_ chatID: Int, _ isMuted: Bool) {
            if isMuted {
                mutedChatIDs.insert(chatID)
            } else {
                mutedChatIDs.remove(chatID)
            }
        }

        mutating func setPinned(_ chatID: Int, _ isPinned: Bool) {
            if isPinned {
                pinnedChatIDs.insert(chatID)
            } else {
                pinnedChatIDs.remove(chatID)
            }
            pinnedAtByChatID[chatID] = isPinned ? .now : nil
        }

        func encodedChats() -> Data? {
            try? MockData.encodedChats(
                mutedChatIDs: mutedChatIDs,
                pinnedChatIDs: pinnedChatIDs,
                pinnedAt: pinnedAtByChatID
            )
        }
    }
#endif
