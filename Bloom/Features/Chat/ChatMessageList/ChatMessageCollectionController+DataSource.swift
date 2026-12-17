//
//  ChatMessageCollectionController+DataSource.swift
//  Bloom
//

import UIKit

// MARK: - Insertion

extension ChatMessageCollectionController {
    /// Older rows are appended at the far end, so the offset does not move and the scroll keeps its
    /// inertia. New messages are inserted at index 0 only while the list sits at the bottom.
    func insertionIndexes<Old: Collection, New: Collection>(
        old: Old,
        new: New,
        wasAtBottom: Bool
    ) -> [IndexPath]? where Old.Element == MessageRow, New.Element == MessageRow {
        guard new.count > old.count else { return nil }
        let insertedCount = new.count - old.count
        let oldRows = Array(old)
        let newRows = Array(new)
        // Compare ids, not rows: the boundary row changes its grouping flags on every page.
        let start = (0 ..< oldRows.count).first { newRows[$0].id != oldRows[$0].id } ?? oldRows.count
        guard zip(newRows[(start + insertedCount)...], oldRows[start...]).allSatisfy({ $0.id == $1.id })
        else { return nil }
        // Older pages land at the far end: the shift is offscreen and the offset never moves.
        guard start == oldRows.count || wasAtBottom else { return nil }
        return (start ..< (start + insertedCount)).map { IndexPath(item: $0, section: 0) }
    }
}

// MARK: - UICollectionViewDataSource

extension ChatMessageCollectionController: UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        rows.count
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {
        let row = row(at: indexPath.item)
        let identifier: String
        switch row {
        case .day: identifier = ChatDayCell.reuseID
        case .message: identifier = ChatMessageCell.reuseID
        }
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: identifier, for: indexPath)
        configure(cell, row: row, at: indexPath.item)
        return cell
    }

    func configure(_ cell: UICollectionViewCell, row: MessageRow, at index: Int) {
        let width = collectionView.bounds.width
        switch (cell, row) {
        case let (cell as ChatDayCell, .day(_, title)):
            cell.configure(title: title, width: width, height: feed.baseHeight(for: row, width: width))
        case let (cell as ChatMessageCell, .message):
            configure(cell, row: row, width: width, at: index)
        default:
            break
        }
    }

    private func configure(_ cell: ChatMessageCell, row: MessageRow, width: CGFloat, at index: Int) {
        guard case let .message(item, _, _) = row else { return }
        let metrics = feed.bubble(for: row, width: width)
            ?? ChatBubbleLayout.metrics(for: item, width: width)
        let isAfterDay = index + 1 < rows.count && self.row(at: index + 1).isDay
        cell.configure(row: row, metrics: metrics, state: state(for: item, isAfterDay: isAfterDay, width: width))
    }

    private func state(for item: MessageItem, isAfterDay: Bool, width: CGFloat) -> ChatCellState {
        ChatCellState(
            seenID: seenID,
            lastOwnID: lastOwnID,
            lastReadOwnID: lastReadOwnID,
            isLifted: lifted == item.renderID,
            isTransferred: hiddenMessages.contains(item.id),
            accent: accent,
            width: width,
            appearing: appearing,
            isStatusExpanded: expandedStatus.contains(item.renderID),
            isAfterDay: isAfterDay,
            glassIncoming: glassIncoming,
            onLongPress: { [weak self] item, anchor in
                self?.presentMenu(item: item, anchor: anchor)
            },
            onStatusTap: { [weak self] renderID in
                self?.toggleStatus(renderID)
            },
            onOpenThread: { [weak self] id in
                self?.onOpenThread?(id)
            }
        )
    }
}

// MARK: - UICollectionViewDelegateFlowLayout

extension ChatMessageCollectionController: UICollectionViewDelegateFlowLayout {
    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        let row = row(at: indexPath.item)
        let height = feed.height(for: row, width: collectionView.bounds.width)
        return CGSize(width: collectionView.bounds.width, height: height)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        willDisplay cell: UICollectionViewCell,
        forItemAt indexPath: IndexPath
    ) {
        guard indexPath.item < rows.count else { return }
        if indexPath.item >= rows.count - 10 {
            loadOlderIfNeeded()
        }
        guard case let .message(item, _, _) = row(at: indexPath.item),
              let cell = cell as? ChatMessageCell
        else { return }
        animateEntrance(for: cell, item: item)
        guard appearing.contains(item.renderID) else { return }
        let renderID = item.renderID
        // The cell is not in the window yet; an animator started here would snap to its end state.
        DispatchQueue.main.async { [weak self, weak cell] in
            guard let cell, cell.window != nil, cell.renderID == renderID else { return }
            cell.animateAppearance { [weak self] in
                self?.onDidShow?(renderID)
            }
        }
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        flight.cancel()
        keyboard?.dismiss()
    }

    /// Prefetches a page while the top is still two screens away, so a fast fling finds it ready.
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let remaining = scrollView.contentSize.height - (scrollView.contentOffset.y + scrollView.bounds.height)
        if remaining < scrollView.bounds.height * 2 {
            loadOlderIfNeeded()
        }
        updateStickyDay()
        onScrollDistance?(max(0, scrollView.contentOffset.y + scrollView.contentInset.top))
        if collectionView.isDragging || collectionView.isDecelerating {
            isPinnedToBottom = scrollView.contentOffset.y <= -scrollView.contentInset.top + 4
            showStickyDay()
        }
    }

    /// The status bar jump leaves the newest message; the composer must not drag it back.
    func scrollViewDidScrollToTop(_ scrollView: UIScrollView) {
        isPinnedToBottom = false
    }

    /// Older pages sit above, so an upward fling is the only one that can meet a batch insert
    /// mid-flight. UIKit is stopped here and `flight` continues from the real lift-off speed.
    func scrollViewWillEndDragging(
        _ scrollView: UIScrollView,
        withVelocity velocity: CGPoint,
        targetContentOffset: UnsafeMutablePointer<CGPoint>
    ) {
        let current = scrollView.contentOffset.y
        let projected = targetContentOffset.pointee.y
        let minY = -scrollView.contentInset.top
        // The projected offset is clamped to the loaded content, so it only tells the direction.
        guard hasMore, projected > current + 1, current >= minY - 1 else { return }
        targetContentOffset.pointee = scrollView.contentOffset
        flight.begin(velocity: abs(velocity.y) * 1000)
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate {
            finishScrolling()
        }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        finishScrolling()
    }
}
