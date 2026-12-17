//
//  ChatOrdering.swift
//  Bloom
//

import Foundation

enum ChatOrdering {
    static func sorted(_ chats: [ChatResponse]) -> [ChatResponse] {
        chats.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned
            }
            if lhs.isPinned {
                return pinnedOrder(lhs, rhs)
            }

            let lhsDate = lhs.lastMessage?.date ?? lhs.createdAt
            let rhsDate = rhs.lastMessage?.date ?? rhs.createdAt
            if lhsDate != rhsDate {
                return lhsDate > rhsDate
            }
            return lhs.id > rhs.id
        }
    }

    private static func pinnedOrder(_ lhs: ChatResponse, _ rhs: ChatResponse) -> Bool {
        switch (lhs.pinnedAt, rhs.pinnedAt) {
        case let (left?, right?) where left != right:
            return left > right
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        default:
            return lhs.id > rhs.id
        }
    }
}
