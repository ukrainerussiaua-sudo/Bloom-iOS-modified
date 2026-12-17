//
//  MessagesStore+Threads.swift
//  Bloom
//

import DequeModule
import Foundation

extension MessagesStore {
    /// The server stores threads flat, but older rows may not carry `thread_root_id`.
    /// Walk their `reply_to` chain to the loaded root so replying joins the real thread.
    /// Returns nil when no row needs a new root.
    func resolvedThreadRoots(_ data: Deque<MessageItem>) -> Deque<MessageItem>? {
        guard data.contains(where: { $0.id > 0 && $0.replyToID != nil }) else { return nil }
        var byID: [Int: MessageItem] = [:]
        data.lazy.filter { $0.id > 0 }.forEach { byID[$0.id] = $0 }
        var roots: [Int: Int] = [:]
        var items = Array(data)
        var changed = false
        for index in items.indices where resolveRoot(at: index, items: &items, byID: &byID, roots: &roots) {
            changed = true
        }
        return changed ? Deque(items) : nil
    }

    func resolveRoot(
        at index: Int,
        items: inout [MessageItem],
        byID: inout [Int: MessageItem],
        roots: inout [Int: Int]
    ) -> Bool {
        let item = items[index]
        guard item.id > 0, let parentID = item.replyToID, parentID != item.id else { return false }
        // A server root is authoritative unless it points at a loaded reply.
        if let rootID = item.threadRootID, byID[rootID]?.threadRootID == nil {
            return false
        }
        var path = Set<Int>()
        guard let root = threadRoot(of: item.id, byID: byID, roots: &roots, path: &path),
              root != item.id
        else { return false }
        items[index] = item.withThreadRootID(root)
        byID[item.id] = items[index]
        return true
    }

    /// Follows `reply_to` up to the first loaded root; memoized and cycle-guarded.
    func threadRoot(
        of id: Int,
        byID: [Int: MessageItem],
        roots: inout [Int: Int],
        path: inout Set<Int>
    ) -> Int? {
        if let cached = roots[id] {
            return cached
        }
        guard let item = byID[id] else { return nil }
        guard let parentID = item.replyToID, parentID != id, path.insert(id).inserted else {
            let root = item.threadRootID ?? id
            roots[id] = root
            return root
        }
        if byID[parentID] != nil {
            guard let root = threadRoot(of: parentID, byID: byID, roots: &roots, path: &path) else {
                return nil
            }
            roots[id] = root
            return root
        }
        let root = item.threadRootID ?? parentID
        roots[id] = root
        return root
    }
}
