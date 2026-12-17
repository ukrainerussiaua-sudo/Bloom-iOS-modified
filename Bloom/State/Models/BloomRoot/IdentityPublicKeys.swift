import Foundation

struct IdentityPublicKeys: Codable, Hashable, Sendable {
    var mlKem768PublicKey: String
    var x448PublicKey: String
    var ed448PublicKey: String

    enum CodingKeys: String, CodingKey {
        case mlKem768PublicKey = "ml_kem768_public_key"
        case x448PublicKey = "x448_public_key"
        case ed448PublicKey = "ed448_public_key"
    }
}
