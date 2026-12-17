//
//  ChatMessageCollectionController+Transfer.swift
//  Bloom
//

import UIKit

/// A thread opens over the feed: a bubble that is already on screen flies out of its twin, one that is
/// not on screen grows into place. Nothing fades, so no bubble is ever drawn twice.
extension ChatMessageCollectionController {
    /// Window frames of the bubbles on screen right now, keyed by message id.
    var visibleBubbleFrames: [Int: CGRect] {
        var frames: [Int: CGRect] = [:]
        for case let cell as ChatMessageCell in collectionView.visibleCells {
            guard let item = cell.item else { continue }
            frames[item.id] = cell.bubble.convert(cell.bubble.bounds, to: nil)
        }
        return frames
    }

    func updateLifted(_ id: UUID?) {
        guard id != lifted else { return }
        lifted = id
        updateVisibility()
    }

    /// Lifted by the menu or flown into the thread: either way the row shows nothing.
    func updateVisibility() {
        for case let cell as ChatMessageCell in collectionView.visibleCells {
            guard let item = cell.item else { continue }
            cell.setLifted(cell.renderID == lifted || hiddenMessages.contains(item.id))
        }
    }

    /// Rows leaving or re-entering the feed: the ones coming back fly home from the thread.
    func applyHiddenMessages(_ hidden: Set<Int>) {
        guard hiddenMessages != hidden else { return }
        let returned = hiddenMessages.subtracting(hidden)
        hiddenMessages = hidden
        // One pass: hide what left the feed and fly back what returned.
        for case let cell as ChatMessageCell in collectionView.visibleCells {
            guard let id = cell.item?.id else { continue }
            cell.setLifted(cell.renderID == lifted || hidden.contains(id))
            if returned.contains(id) {
                playReturn(for: cell, id: id)
            }
        }
    }

    private func playReturn(for cell: ChatMessageCell, id: Int) {
        guard let source = returnSources[id] else { return }
        let bubble = cell.bubble
        let target = bubble.convert(bubble.bounds, to: nil)
        guard target.width > 0, target.height > 0 else { return }
        let transform = Self.flightTransform(from: source, to: target)
        bubble.transform = transform
        cell.statusHost.transform = transform
        UIView.animate(
            withDuration: 0.5,
            delay: 0,
            usingSpringWithDamping: 1,
            initialSpringVelocity: 0,
            options: [.beginFromCurrentState]
        ) {
            bubble.transform = .identity
            cell.statusHost.transform = .identity
        }
    }

    func animateEntrance(for cell: ChatMessageCell, item: MessageItem) {
        guard animatesEntrance, enteredMessages.insert(item.renderID).inserted else { return }
        let source = transferSources[item.id]
        // Parked invisible for the first frame: a bubble still waiting for its flight must never
        // show up at its destination.
        cell.bubble.alpha = 0
        cell.statusHost.alpha = 0
        if source == nil {
            // No twin on screen: the bubble grows in instead of flying.
            cell.bubble.transform = CGAffineTransform(scaleX: 1.2, y: 1.2)
        }
        let renderID = cell.renderID
        // The cell is not in the window yet; an animation started here would snap to its end state.
        DispatchQueue.main.async { [weak self, weak cell] in
            guard let cell, cell.renderID == renderID else { return }
            guard cell.window != nil else {
                self?.resetEntrance(cell)
                return
            }
            self?.runEntrance(for: cell, source: source)
        }
    }

    private func runEntrance(for cell: ChatMessageCell, source: CGRect?) {
        let bubble = cell.bubble
        let target = bubble.convert(bubble.bounds, to: nil)
        guard target.width > 0, target.height > 0 else {
            resetEntrance(cell)
            return
        }
        if let source {
            let transform = Self.flightTransform(from: source, to: target)
            bubble.transform = transform
            // The receipt hangs outside the bubble, so it needs the same map to travel along.
            cell.statusHost.transform = transform
            // No fade on the flight: the bubble was parked invisible for one frame only.
            bubble.alpha = 1
            cell.statusHost.alpha = 1
        }
        UIView.animate(
            withDuration: 0.5,
            delay: 0,
            usingSpringWithDamping: 1,
            initialSpringVelocity: 0,
            options: [.beginFromCurrentState]
        ) {
            bubble.transform = .identity
            bubble.alpha = 1
            cell.statusHost.transform = .identity
            cell.statusHost.alpha = 1
        }
    }

    private func resetEntrance(_ cell: ChatMessageCell) {
        cell.bubble.alpha = 1
        cell.bubble.transform = .identity
        cell.statusHost.alpha = 1
        cell.statusHost.transform = .identity
    }

    /// Starts the bubble exactly where its twin in the feed sits.
    private static func flightTransform(from source: CGRect, to target: CGRect) -> CGAffineTransform {
        let ratio = source.width / target.width
        return CGAffineTransform(scaleX: ratio, y: ratio).concatenating(
            CGAffineTransform(translationX: source.midX - target.midX, y: source.midY - target.midY)
        )
    }
}
