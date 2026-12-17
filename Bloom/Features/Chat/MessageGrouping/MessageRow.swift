//
//  MessageRow.swift
//  Bloom
//

import Foundation

/// One line of the message list. Flat on purpose: a bubble keeps its identity when older messages
/// are prepended into the group above it, which a group keyed by its first message cannot do.
nonisolated enum MessageRow: Identifiable, Equatable, Sendable {
    case day(date: Date, title: String)
    case message(item: MessageItem, isGroupStart: Bool, isGroupEnd: Bool)

    nonisolated enum RowID: Hashable, Sendable {
        case day(Date)
        case message(UUID)
    }

    var id: RowID {
        switch self {
        case let .day(date, _):
            .day(date)
        case let .message(item, _, _):
            .message(item.renderID)
        }
    }

    var isDay: Bool {
        if case .day = self {
            return true
        }
        return false
    }
}
