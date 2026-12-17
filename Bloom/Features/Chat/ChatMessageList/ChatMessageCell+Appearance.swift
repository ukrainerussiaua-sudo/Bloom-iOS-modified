//
//  ChatMessageCell+Appearance.swift
//  Bloom
//

import UIKit

extension ChatMessageCell {
    /// Starts the reveal already transparent and translated, so the first frame does not pop.
    func prepareAppearance() {
        guard !isAppearing else { return }
        isAppearing = true
        bubble.layer.removeAllAnimations()
        bubble.alpha = 0
        bubble.transform = CGAffineTransform(translationX: 0, y: ChatBubbleLayout.appearanceRise)
        blurView.isHidden = !allowsBlur
        blurView.alpha = allowsBlur ? 1 : 0
        blurView.transform = bubble.transform
        quoteView.alpha = 0
        threadView.alpha = 0
    }

    func animateAppearance(completion: @escaping @MainActor @Sendable () -> Void) {
        // The typing morph owns the bubble's transform; a reveal would restart it from the composer.
        guard !isTypingMorphing else {
            Task { @MainActor in completion() }
            return
        }
        if item?.isTyping == true {
            animateTypingAppearance(completion: completion)
            return
        }

        prepareAppearance()
        guard isAppearing else { return }
        if showsStatus {
            // Let the hidden first frame render, otherwise SwiftUI inserts the pill already
            // at its final scale/opacity and the appearance pops instead of animating.
            let pill = statusPill
            Task { @MainActor in
                await Task.yield()
                pill.playAppearance(rise: 24)
            }
        }
        // Off the current update: `willDisplay` runs inside the collection view's layout, and the
        // store change must not re-enter SwiftUI from there.
        Task { @MainActor in completion() }
        reveal()
    }

    private func animateTypingAppearance(completion: @escaping @MainActor @Sendable () -> Void) {
        let typing = typingBubble
        guard isAppearing, typing.alpha == 0 else {
            Task { @MainActor in completion() }
            return
        }
        let animator = UIViewPropertyAnimator(
            duration: ChatBubbleLayout.appearanceDuration,
            timingParameters: UISpringTimingParameters(dampingRatio: 1)
        )
        animator.addAnimations {
            typing.alpha = 1
            typing.transform = .identity
        }
        animator.addCompletion { _ in
            self.isAppearing = false
        }
        animator.startAnimation()
        Task { @MainActor in completion() }
    }

    private func reveal() {
        // Same reveal as the SwiftUI list: opacity, a 135 pt rise and a fading blur. The content
        // view is flipped, so a positive y starts the bubble under the composer.
        blurView.isHidden = !allowsBlur
        blurView.alpha = allowsBlur ? 1 : 0
        bubble.alpha = 0
        bubble.transform = CGAffineTransform(translationX: 0, y: ChatBubbleLayout.appearanceRise)
        blurView.transform = bubble.transform
        quoteView.alpha = 0
        threadView.alpha = 0
        let animator = UIViewPropertyAnimator(
            duration: ChatBubbleLayout.appearanceDuration,
            timingParameters: UISpringTimingParameters(dampingRatio: 1)
        )
        animator.addAnimations {
            self.bubble.alpha = 1
            self.bubble.transform = .identity
            self.blurView.alpha = 0
            self.blurView.transform = .identity
            self.quoteView.alpha = 1
            self.threadView.alpha = 1
        }
        animator.addCompletion { _ in
            self.isAppearing = false
            self.blurView.isHidden = true
            self.blurView.alpha = 1
        }
        animator.startAnimation()
    }
}
