//
//  ChatMessageCell+Press.swift
//  Bloom
//

import UIKit

extension ChatMessageCell {
    @objc func handlePress(_ gesture: UILongPressGestureRecognizer) {
        guard let item, !item.isTyping else { return }
        switch gesture.state {
        case .began:
            UIView.animate(withDuration: 0.12) {
                self.bubble.alpha = 0.55
            }
            onLongPress?(item, bubble.convert(bubble.bounds, to: nil).standardized)
        case .ended, .cancelled, .failed:
            UIView.animate(withDuration: 0.12) {
                self.bubble.alpha = 1
            }
        default:
            break
        }
    }

    @objc func handleQuoteTap() {
        guard let item, item.replyToID != nil else { return }
        onOpenThread?(item.threadID)
    }

    @objc func handleThreadTap() {
        guard let item, !item.isTyping else { return }
        onOpenThread?(item.threadID)
    }

    /// The typing row is about to leave the feed: fall it back out before the batch collapses the row.
    func fadeOut(completion: @escaping @MainActor () -> Void) {
        guard !UIAccessibility.isReduceMotionEnabled else {
            completion()
            return
        }
        if item?.isTyping == true {
            fadeTypingOut(completion: completion)
        } else {
            fadeBubbleOut(completion: completion)
        }
    }

    /// The exact reverse of the typing reveal: it drops toward the composer and fades.
    private func fadeTypingOut(completion: @escaping @MainActor () -> Void) {
        UIView.animate(
            withDuration: ChatBubbleLayout.appearanceDuration,
            delay: 0,
            usingSpringWithDamping: 1,
            initialSpringVelocity: 0,
            options: [.beginFromCurrentState]
        ) {
            self.typingBubble.alpha = 0
            self.typingBubble.transform = CGAffineTransform(
                translationX: 0,
                y: ChatBubbleLayout.appearanceRise
            )
        } completion: { _ in
            completion()
        }
    }

    private func fadeBubbleOut(completion: @escaping @MainActor () -> Void) {
        UIView.animate(
            withDuration: 0.235,
            delay: 0,
            usingSpringWithDamping: 1,
            initialSpringVelocity: 0,
            options: [.beginFromCurrentState]
        ) {
            self.bubble.alpha = 0
            self.bubble.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
        } completion: { _ in
            completion()
        }
    }
}
