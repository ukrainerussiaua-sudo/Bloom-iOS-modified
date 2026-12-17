import Foundation

struct EncryptedSyncKey: Codable, Hashable, Sendable {
    var ciphertext: String
    var nonce: String
}
