import Foundation

@MainActor
extension BloomRootAPI {
    func loadThreadMessages(_ page: ThreadPage) async throws -> [DecryptedMessageWithReply] {
        do {
            return try await client.loadThreadMessages(
                chatID: page.chatID,
                messageID: page.messageID,
                beforeID: page.beforeID,
                afterID: page.afterID,
                count: page.count
            )
        } catch {
            if Self.isNotFound(error) {
                return []
            }
            throw error
        }
    }
}
