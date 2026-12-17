import Foundation

struct WsEvent: Codable, Hashable, Sendable {
    var type: String
    var data: Data
}
