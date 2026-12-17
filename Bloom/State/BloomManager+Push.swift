import Foundation
import OSLog

@MainActor
extension BloomManager {
    func observePushTokenChanges() {
        pushTokenObserver = NotificationCenter.default.addObserver(
            forName: .pushTokenDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.registerPushTokenIfPossible()
            }
        }
    }

    func registerPushTokenIfPossible() {
        guard currentUser != nil,
              let token = PushNotificationCoordinator.shared.deviceToken else { return }

        Task { @MainActor [weak self] in
            guard let self else { return }

            do {
                try await backend.registerPushToken(
                    token: token,
                    environment: PushNotificationCoordinator.shared.environment
                )
            } catch {
                Logger.bloom.error("push token registration failed: \(error, privacy: .public)")
            }
        }
    }

    func unregisterPushToken() async {
        guard let token = PushNotificationCoordinator.shared.deviceToken else { return }

        do {
            try await backend.unregisterPushToken(token: token)
        } catch {
            Logger.bloom.error("push token unregistration failed: \(error, privacy: .public)")
        }
    }
}
