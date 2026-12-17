@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootMessagesSeenObserver: NSObject, ClientMessagesSeenListenerProtocol, @unchecked Sendable {
    private let onSeen: @MainActor (MessageSeenEvent) -> Void

    init(onSeen: @escaping @MainActor (MessageSeenEvent) -> Void) {
        self.onSeen = onSeen
    }

    func onMessagesSeen(_ messagesSeenJSON: Data?) {
        guard let messagesSeenJSON else { return }

        Task { @MainActor in
            do {
                let event = try BloomRootJSON.makeDecoder().decode(
                    MessageSeenEvent.self,
                    from: messagesSeenJSON
                )
                onSeen(event)
            } catch {
                Logger.bloom.error("messages seen listener decode failed: \(error, privacy: .public)")
            }
        }
    }
}
