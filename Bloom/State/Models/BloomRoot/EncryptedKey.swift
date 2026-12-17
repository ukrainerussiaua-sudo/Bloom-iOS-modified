import Foundation

struct EncryptedKey: Codable, Hashable, Sendable {
    var version: String
    var ciphertext: String
    var nonce: String
    var salt: String
    var signature: String
}
