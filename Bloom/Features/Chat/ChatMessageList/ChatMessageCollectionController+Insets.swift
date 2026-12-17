//
//  ChatMessageCollectionController+Insets.swift
//  Bloom
//

import UIKit

extension ChatMessageCollectionController {
    /// Keeps the last message on the composer's edge: the keyboard moves the inset and the offset
    /// together, and the menu hands the keyboard's room to the content instead.
    /// `animated` is true only for a keyboard frame; a growing composer is tracked per frame.
    func applyInsets(animated: Bool) {
        let hold = keyboard?.frozenPadding(viewportBottom: viewportBottom - bottomInset) ?? 0
        let inset = UIEdgeInsets(top: bottomInset + hold, left: 0, bottom: topInset, right: 0)
        guard collectionView.contentInset != inset else { return }
        guard hasPositioned, isPinnedToBottom else {
            setInset(inset)
            return
        }
        let target = CGPoint(x: 0, y: -inset.top)
        if animated, let keyboard {
            // Same duration and curve as the keyboard, so the last message stays on its edge.
            setInset(inset)
            keyboard.animateWithKeyboard { [weak self] in
                self?.collectionView.contentOffset = target
            }
        } else if collectionView.isTracking || collectionView.isDecelerating {
            setInset(inset)
            collectionView.contentOffset = target
        } else {
            animateOffset(to: target, inset: inset, shrinking: inset.top < collectionView.contentInset.top)
        }
    }

    private func animateOffset(to target: CGPoint, inset: UIEdgeInsets, shrinking: Bool) {
        if shrinking {
            // A shrinking inset clamps the offset to the new bottom before the animation starts,
            // so the feed would jump. Move the content first and hand the room back afterwards.
            UIView.animate(withDuration: 0.2, delay: 0, options: [.beginFromCurrentState, .curveEaseInOut]) {
                self.collectionView.contentOffset = target
            } completion: { finished in
                guard finished else { return }
                self.setInset(inset)
            }
        } else {
            // A growing composer changes the inset in one layout pass; move the last message with
            // the same 0.2 s the composer's height animates over instead of jumping.
            setInset(inset)
            UIView.animate(withDuration: 0.2, delay: 0, options: [.beginFromCurrentState, .curveEaseInOut]) {
                self.collectionView.contentOffset = target
            }
        }
    }

    private func setInset(_ inset: UIEdgeInsets) {
        collectionView.contentInset = inset
        collectionView.scrollIndicatorInsets = inset
    }
}
