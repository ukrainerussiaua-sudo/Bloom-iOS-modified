import BloomRoot
import Foundation

final class BloomRootChatsObserver: NSObject, ClientChatsListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor (Data) -> Void

    init(onUpdate: @escaping @MainActor (Data) -> Void) {
        self.onUpdate = onUpdate
    }

    func onChatsUpdated(_ chatsJSON: Data?) {
        guard let data = chatsJSON else { return }

        Task { @MainActor in
            self.onUpdate(data)
        }
    }
}
