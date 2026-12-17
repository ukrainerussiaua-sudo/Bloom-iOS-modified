//
//  ChatMessageCollectionController+Morph.swift
//  Bloom
//

import UIKit

/// An update that arrived while the typing morph was animating; replayed when it finishes.
struct PendingMorphUpdate {
    let rows: [MessageRow]
    let appearing: Set<UUID>
    let seenID: Int
    let force: Bool
}

extension ChatMessageCollectionController {
    /// Waits one frame so the new row height and the message's metrics are measured, then starts
    /// the message transform and the row-height animation in the same pass.
    func animateTypingMorph(wasAtBottom: Bool) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in
            guard let self, self.isMorphingTyping else { return }
            self.startVisibleTypingMorphs()
            UIView.animate(
                withDuration: ChatBubbleLayout.typingMorphDuration,
                delay: 0,
                usingSpringWithDamping: 1,
                initialSpringVelocity: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.collectionView.collectionViewLayout.invalidateLayout()
                self.collectionView.layoutIfNeeded()
            } completion: { _ in
                self.isMorphingTyping = false
                if wasAtBottom {
                    self.collectionView.setContentOffset(
                        CGPoint(x: 0, y: -self.collectionView.contentInset.top),
                        animated: false
                    )
                }
                self.flushMorphUpdate()
            }
        }
    }

    func startVisibleTypingMorphs() {
        for cell in collectionView.visibleCells {
            (cell as? ChatMessageCell)?.startTypingMorph()
        }
    }

    /// Runs a morph that waited for a scroll or an insert to settle.
    func startPendingMorphIfPossible() {
        guard pendingMorphStart, !isScrolling, insertDepth == 0 else { return }
        pendingMorphStart = false
        let wasAtBottom = !hasPositioned
            || collectionView.contentOffset.y <= -collectionView.contentInset.top + 4
        animateTypingMorph(wasAtBottom: wasAtBottom)
    }

    /// The scroll settled: apply a layout invalidation that was skipped mid-scroll.
    func finishScrolling() {
        if pendingMorphStart {
            // The morph's own animation invalidates the layout; invalidating here would snap the
            // row height first and leave the transform without a layout animation.
            needsRelayout = false
        } else if needsRelayout {
            needsRelayout = false
            collectionView.collectionViewLayout.invalidateLayout()
        }
        startPendingMorphIfPossible()
        scheduleStickyHide()
    }

    private func flushMorphUpdate() {
        guard let pending = pendingMorphUpdate else { return }
        pendingMorphUpdate = nil
        apply(
            rows: pending.rows,
            appearing: pending.appearing,
            seenID: pending.seenID,
            force: pending.force
        )
    }
}
