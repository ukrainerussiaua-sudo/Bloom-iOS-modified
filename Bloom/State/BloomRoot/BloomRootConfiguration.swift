import Foundation

struct BloomRootConfiguration: Sendable {
    let baseURL: String
    let websocketURL: String
    let storagePath: String
    let encryptionKey: Data

    static func production() throws -> BloomRootConfiguration {
        try BloomRootConfiguration(
            baseURL: "https://api.thebloom.pw",
            websocketURL: "wss://api.thebloom.pw/ws",
            storagePath: BloomRootStorage.databaseDirectory(),
            encryptionKey: BloomRootStorage.databaseKey()
        )
    }
}
