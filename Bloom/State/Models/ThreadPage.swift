//
//  ThreadPage.swift
//  Bloom
//

import Foundation

/// One page of a thread, so the SDK's five-argument call stays behind a single value.
nonisolated struct ThreadPage: Sendable {
    let chatID: Int
    let messageID: Int
    var beforeID: Int = 0
    var afterID: Int = 0
    var count: Int = 100
}
