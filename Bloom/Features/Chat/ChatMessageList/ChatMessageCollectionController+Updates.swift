//
//  ChatMessageCollectionController+Updates.swift
//  Bloom
//

import UIKit

extension ChatMessageCollectionController {
    func apply(
        rows sourceRows: [MessageRow],
        appearing newAppearing: Set<UUID>,
        seenID newSeenID: Int,
        force: Bool
    ) {
        if isMorphingTyping {
            pendingMorphUpdate = PendingMorphUpdate(
                rows: sourceRows,
                appearing: newAppearing,
                seenID: newSeenID,
                force: force
            )
            return
        }
        let newRows = sourceRows.reversed()
        appearing = newAppearing
        let status = Self.statusIDs(in: newRows, seenID: newSeenID)
        lastOwnID = status.lastOwn
        lastReadOwnID = status.lastReadOwn
        guard force || newSeenID != seenID || !newRows.elementsEqual(rows) else { return }
        if isRemovingTyping, typingRemovalIndex(old: rows, new: newRows) == nil {
            // The feed changed under the fade (typing resumed or a message landed): drop the
            // pending delete and take the new state instead of deleting a stale row.
            isRemovingTyping = false
            pendingTypingRemoval = nil
        }
        let oldRows = rows
        applyDiff(newRows, old: oldRows, seenID: newSeenID, force: force)
        if collectionView.contentSize.height <= collectionView.bounds.height {
            loadOlderIfNeeded()
        }
        updateStickyDay()
    }

    private func applyDiff(_ newRows: Rows, old oldRows: Rows, seenID newSeenID: Int, force: Bool) {
        let wasAtBottom = !hasPositioned
            || collectionView.contentOffset.y <= -collectionView.contentInset.top + 4
        let sameStructure = newRows.count == oldRows.count
            && zip(newRows, oldRows).allSatisfy { $0.id == $1.id }
        if sameStructure, !force {
            let morphing = isTypingMorph(old: oldRows, new: newRows)
            applyInPlace(newRows, seenID: newSeenID, morphing: morphing, wasAtBottom: wasAtBottom)
        } else if oldRows.isEmpty || collectionView.bounds.width <= 0 {
            reload(newRows, seenID: newSeenID)
        } else if let removed = typingRemovalIndex(old: oldRows, new: newRows) {
            beginTypingRemoval(newRows, seenID: newSeenID, at: removed)
        } else if let inserted = insertionIndexes(old: oldRows, new: newRows, wasAtBottom: wasAtBottom) {
            // Older pages land at the far end: the shift is offscreen and the offset never moves.
            insert(newRows, seenID: newSeenID, at: inserted)
        } else {
            reload(newRows, seenID: newSeenID)
        }
    }

    private func applyInPlace(_ newRows: Rows, seenID newSeenID: Int, morphing: Bool, wasAtBottom: Bool) {
        seenID = newSeenID
        rows = newRows
        feed.rebuild(rows: newRows, width: collectionView.bounds.width)
        guard morphing, insertDepth == 0, !isScrolling else {
            if morphing {
                // A scroll or an insert is in flight: animating the transform without the row
                // height reads as a snap at the end, so the whole morph waits for it to settle.
                isMorphingTyping = true
                pendingMorphStart = true
                refreshVisibleCells(invalidate: false)
                return
            }
            // A pending message is confirmed while its insert is still animating: re-laying out now
            // would snap the shift, so only the cells are refreshed.
            refreshVisibleCells(invalidate: insertDepth == 0)
            return
        }
        isMorphingTyping = true
        refreshVisibleCells(invalidate: false)
        // One frame so the new row height and the message's metrics are measured before the
        // transform starts; starting both in the same pass let the layout race the morph.
        animateTypingMorph(wasAtBottom: wasAtBottom)
    }

    /// The peer's typing bubble became their message: same row id, only the content changed.
    private func isTypingMorph(old: Rows, new: Rows) -> Bool {
        for (oldRow, newRow) in zip(old, new) where oldRow.id == newRow.id {
            guard case let .message(oldItem, _, _) = oldRow,
                  case let .message(newItem, _, _) = newRow
            else { continue }
            if oldItem.isTyping, !newItem.isTyping {
                return true
            }
        }
        return false
    }

    /// The typing row is the only one that disappears without a message taking its place.
    private func typingRemovalIndex(old: Rows, new: Rows) -> Int? {
        guard old.count == new.count + 1,
              let index = old.firstIndex(where: {
                  if case let .message(item, _, _) = $0 {
                      return item.isTyping
                  }
                  return false
              })
        else { return nil }
        let offset = old.distance(from: old.startIndex, to: index)
        let oldIDs = old.enumerated().compactMap { $0.offset == offset ? nil : $0.element.id }
        guard oldIDs == new.map(\.id) else { return nil }
        return offset
    }

    private func beginTypingRemoval(_ newRows: Rows, seenID newSeenID: Int, at index: Int) {
        pendingTypingRemoval = PendingTypingRemoval(rows: newRows, seenID: newSeenID, index: index)
        guard !isRemovingTyping else { return }
        isRemovingTyping = true
        let commit: @MainActor () -> Void = { [weak self] in self?.commitTypingRemoval() }
        if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ChatMessageCell {
            cell.fadeOut(completion: commit)
        } else {
            commit()
        }
    }

    private func commitTypingRemoval() {
        isRemovingTyping = false
        guard let pending = pendingTypingRemoval else { return }
        pendingTypingRemoval = nil
        let updates = {
            self.seenID = pending.seenID
            self.rows = pending.rows
            self.feed.rebuild(rows: pending.rows, width: self.collectionView.bounds.width)
            self.collectionView.deleteItems(at: [IndexPath(item: pending.index, section: 0)])
        }
        collectionView.performBatchUpdates(updates) { [weak self] _ in
            guard let self else { return }
            self.refreshVisibleCells(invalidate: false)
            self.updateStickyDay()
            if self.collectionView.contentSize.height <= self.collectionView.bounds.height {
                self.loadOlderIfNeeded()
            }
        }
    }

    private func insert(
        _ newRows: Rows,
        seenID newSeenID: Int,
        at inserted: [IndexPath]
    ) {
        insertDepth += 1
        let updates = {
            self.seenID = newSeenID
            self.rows = newRows
            self.feed.rebuild(rows: newRows, width: self.collectionView.bounds.width)
            self.collectionView.insertItems(at: inserted)
        }
        let finish: (Bool) -> Void = { _ in
            self.insertDepth -= 1
            if !self.hasPositioned {
                self.collectionView.setContentOffset(
                    CGPoint(x: 0, y: -self.collectionView.contentInset.top),
                    animated: false
                )
                self.hasPositioned = true
            }
            // Grouping and the read receipt move between rows on every insert. No invalidation:
            // the batch already asked for the new sizes, and invalidating mid-scroll stops it.
            self.refreshVisibleCells(invalidate: false)
            self.startPendingMorphIfPossible()
        }
        // No `performWithoutAnimation`: it disables Core Animation actions for the whole transaction
        // and kills the scroll's deceleration at the load point.
        collectionView.performBatchUpdates(updates, completion: finish)
    }

    private func reload(_ newRows: Rows, seenID newSeenID: Int) {
        seenID = newSeenID
        rows = newRows
        feed.rebuild(rows: newRows, width: collectionView.bounds.width)
        reloadPreservingPosition()
    }

    private func refreshVisibleCells(invalidate: Bool = true) {
        // A pending message turning into the server one keeps its cell: reloading would cancel the
        // appearance animation mid-flight.
        for cell in collectionView.visibleCells {
            guard let indexPath = collectionView.indexPath(for: cell), indexPath.item < rows.count
            else { continue }
            configure(cell, row: row(at: indexPath.item), at: indexPath.item)
        }
        if invalidate {
            if isScrolling {
                needsRelayout = true
            } else {
                collectionView.collectionViewLayout.invalidateLayout()
            }
        }
    }

    var isScrolling: Bool {
        collectionView.isDragging || collectionView.isDecelerating
    }

    /// Rows are newest first. The pill marks the newest own message and, while that one is unread,
    /// the newest read one as well.
    private static func statusIDs(in rows: some Sequence<MessageRow>, seenID: Int) -> (lastOwn: Int, lastReadOwn: Int) {
        var lastOwn = 0
        var lastReadOwn = 0
        for row in rows {
            guard case let .message(item, _, _) = row, item.me else { continue }
            if lastOwn == 0 {
                lastOwn = item.id
            }
            if lastReadOwn == 0, item.seenAt != nil || (item.id > 0 && item.id <= seenID) {
                lastReadOwn = item.id
            }
            if lastOwn != 0, lastReadOwn != 0 {
                break
            }
        }
        return (lastOwn, lastReadOwn)
    }

    func reloadPreservingPosition() {
        let insetTop = collectionView.contentInset.top
        let wasAtBottom = !hasPositioned || collectionView.contentOffset.y <= -insetTop + 4
        let distance = max(0, collectionView.contentOffset.y + insetTop)
        collectionView.reloadData()
        collectionView.layoutIfNeeded()
        let targetY = wasAtBottom ? -collectionView.contentInset.top : -collectionView.contentInset.top + distance
        collectionView.setContentOffset(CGPoint(x: 0, y: targetY), animated: false)
        if wasAtBottom {
            hasPositioned = true
        }
        updateStickyDay()
    }
}
