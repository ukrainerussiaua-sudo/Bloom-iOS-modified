@preconcurrency import BloomRoot
import Foundation

final class BloomRootConnectionListener: NSObject, ClientConnectionListenerProtocol, @unchecked Sendable {
    private let onChange: @MainActor (Bool) -> Void

    init(onChange: @escaping @MainActor (Bool) -> Void) {
        self.onChange = onChange
    }

    func onConnected() {
        Task { @MainActor in
            onChange(true)
        }
    }

    func onDisconnected() {
        Task { @MainActor in
            onChange(false)
        }
    }
}
