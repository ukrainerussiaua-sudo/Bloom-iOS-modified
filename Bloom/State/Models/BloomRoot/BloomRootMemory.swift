import Foundation

struct BloomRootMemory: Decodable, Equatable, Sendable {
    var heapAlloc: UInt64
    var heapInuse: UInt64
    var heapIdle: UInt64
    var heapReleased: UInt64
    var heapSys: UInt64
    var stackInuse: UInt64
    var stackSys: UInt64
    var mspanInuse: UInt64
    var mcacheInuse: UInt64
    var buckHashSys: UInt64
    var gcSys: UInt64
    var otherSys: UInt64
    var sys: UInt64

    static let zero = BloomRootMemory(
        heapAlloc: 0,
        heapInuse: 0,
        heapIdle: 0,
        heapReleased: 0,
        heapSys: 0,
        stackInuse: 0,
        stackSys: 0,
        mspanInuse: 0,
        mcacheInuse: 0,
        buckHashSys: 0,
        gcSys: 0,
        otherSys: 0,
        sys: 0
    )
}
