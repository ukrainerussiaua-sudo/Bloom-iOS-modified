@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootMessagesObserver: NSObject, ClientMessagesListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor (DecryptedMessageWithReply) -> Void

    init(onUpdate: @escaping @MainActor (DecryptedMessageWithReply) -> Void) {
        self.onUpdate = onUpdate
    }

    func onNewMessage(_ messageJSON: Data?) {
        guard let messageJSON else { return }

        Task { @MainActor in
            do {
                let message = try BloomRootJSON.makeDecoder().decode(
                    DecryptedMessageWithReply.self,
                    from: messageJSON
                )
                onUpdate(message)
            } catch {
                Logger.bloom.error("message listener decode failed: \(error, privacy: .public)")
            }
        }
    }
}
