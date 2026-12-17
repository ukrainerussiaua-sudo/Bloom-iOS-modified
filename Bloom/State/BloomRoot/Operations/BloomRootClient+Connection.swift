@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func isWebSocketConnected() -> Bool {
        client.isWebSocketConnected()
    }

    func registerConnectionListener(_ listener: ClientConnectionListenerProtocol?) {
        client.register(listener)
    }

    func unregisterConnectionListener() {
        client.unregisterConnectionListener()
    }
}
