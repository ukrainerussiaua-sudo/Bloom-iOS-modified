import Foundation

struct EncryptedGroupKey: Codable, Hashable, Sendable {
    var version: String
    var ciphertext: String
    var nonce: String
    var salt: String
}
