//
//  ChatMenuActions.swift
//  Bloom
//

import Foundation

/// What the menu can do with the lifted message. The row owns the callbacks.
struct ChatMenuActions {
    var copy: () -> Void = {}
    var reply: (() -> Void)?
    var forward: () -> Void = {}
    var delete: (() -> Void)?

    var rows: [ChatMenuAction] {
        var rows: [ChatMenuAction] = [.copy]
        if reply != nil {
            rows.append(.reply)
        }
        rows.append(.forward)
        if delete != nil {
            rows.append(.delete)
        }
        return rows
    }
}

enum ChatMenuAction {
    case copy
    case reply
    case forward
    case delete
}
