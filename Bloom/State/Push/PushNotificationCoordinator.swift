import Foundation

extension Notification.Name {
    static let pushTokenDidChange = Notification.Name("BloomPushTokenDidChange")
    static let openChatFromPush = Notification.Name("BloomOpenChatFromPush")
}

@MainActor
final class PushNotificationCoordinator {
    static let shared = PushNotificationCoordinator()

    private(set) var deviceToken: String?
    private var pendingChatID: Int?

    var environment: String {
        #if DEBUG
            "sandbox"
        #else
            "production"
        #endif
    }

    func updateDeviceToken(_ token: String) {
        deviceToken = token
        NotificationCenter.default.post(name: .pushTokenDidChange, object: nil)
    }

    func setPendingChatID(_ chatID: Int) {
        pendingChatID = chatID
        NotificationCenter.default.post(name: .openChatFromPush, object: nil)
    }

    func consumePendingChatID() -> Int? {
        defer { pendingChatID = nil }
        return pendingChatID
    }
}
