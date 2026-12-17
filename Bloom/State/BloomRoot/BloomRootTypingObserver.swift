@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootTypingObserver: NSObject, ClientTypingListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor (TypingUpdateEvent) -> Void

    init(onUpdate: @escaping @MainActor (TypingUpdateEvent) -> Void) {
        self.onUpdate = onUpdate
    }

    func onTypingUpdated(_ typingJSON: Data?) {
        guard let typingJSON else { return }

        Task { @MainActor in
            do {
                let event = try BloomRootJSON.makeDecoder().decode(TypingUpdateEvent.self, from: typingJSON)
                onUpdate(event)
            } catch {
                Logger.bloom.error("typing listener decode failed: \(error, privacy: .public)")
            }
        }
    }
}
