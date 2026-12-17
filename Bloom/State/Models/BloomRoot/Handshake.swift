import Foundation

struct Handshake: Codable, Hashable, Sendable {
    var version: String
    var receiverCiphertext: String
    var senderEphemeralX448: String
    var senderSignature: String
    var encryptedSyncKey: EncryptedSyncKey

    enum CodingKeys: String, CodingKey {
        case version
        case receiverCiphertext = "receiver_ciphertext"
        case senderEphemeralX448 = "sender_ephemeral_x448"
        case senderSignature = "sender_signature"
        case encryptedSyncKey = "encrypted_sync_key"
    }
}
