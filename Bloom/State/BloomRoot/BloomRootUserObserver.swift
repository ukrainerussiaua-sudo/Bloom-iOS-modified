import BloomRoot
import Foundation
import OSLog

final class BloomRootUserObserver: NSObject, ClientUserListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor (User) -> Void

    init(onUpdate: @escaping @MainActor (User) -> Void) {
        self.onUpdate = onUpdate
    }

    func onUserUpdated(_ userJSON: Data?) {
        guard let data = userJSON else { return }

        Task { @MainActor in
            do {
                let user = try BloomRootJSON.makeDecoder().decode(User.self, from: data)
                self.onUpdate(user)
            } catch {
                Logger.bloom.error("user update decode failed: \(error, privacy: .public)")
            }
        }
    }
}
