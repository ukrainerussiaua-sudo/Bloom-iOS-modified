//
//  ChatMessageCell+Typing.swift
//  Bloom
//

import UIKit

extension ChatMessageCell {
    func resetTypingBubble() {
        typingBubble.layer.removeAllAnimations()
        typingBubble.stop()
        typingBubble.transform = .identity
        typingBubble.alpha = 1
        typingBubble.isHidden = true
    }

    func configureTyping(metrics: ChatBubbleMetrics, state: ChatCellState, isGroupStart: Bool) {
        if isTypingMorphing {
            cancelTypingMorph()
        }
        layoutTypingBubble(metrics: metrics, state: state, isGroupStart: isGroupStart)
        typingBubble.isHidden = false
        typingBubble.start()
        bubble.isHidden = true
        quoteView.isHidden = true
        threadView.isHidden = true
        blurView.isHidden = true
        showsStatus = false
        // Prepared before the cell is in the hierarchy: an animator started in `willDisplay`
        // does not run yet and snaps straight to the final frame.
        if let renderID, state.appearing.contains(renderID), !isAppearing, window == nil {
            isAppearing = true
            typingBubble.alpha = 0
            typingBubble.transform = CGAffineTransform(translationX: 0, y: ChatBubbleLayout.appearanceRise)
        } else if !isAppearing {
            typingBubble.alpha = 1
            typingBubble.transform = .identity
        }
    }

    func configureMessage(
        metrics: ChatBubbleMetrics,
        state: ChatCellState,
        isGroupStart: Bool,
        previous: (wasTyping: Bool, frame: CGRect)
    ) {
        guard let item else { return }
        if !previous.wasTyping, !isTypingMorphing {
            typingBubble.stop()
            typingBubble.isHidden = true
        }
        bubble.isHidden = false
        layoutBubble(metrics: metrics, state: state, isGroupStart: isGroupStart)
        bubble.apply(item: item, metrics: metrics, accent: state.accent, glass: state.glassIncoming)
        configureReplyViews(metrics: metrics, item: item)
        allowsBlur = !metrics.emoji
        if !isAppearing {
            blurView.isHidden = true
        }
        if previous.wasTyping {
            morphFromTyping(from: previous.frame)
        } else if !isTypingMorphing, let renderID, state.appearing.contains(renderID), window == nil {
            // A visible cell is already revealing (or has finished); preparing it again would
            // leave it transparent with no `willDisplay` to start the animation.
            prepareAppearance()
        }
        applyStatus(item: item, metrics: metrics, state: state)
    }

    private func layoutTypingBubble(metrics: ChatBubbleMetrics, state: ChatCellState, isGroupStart: Bool) {
        let top = state.isAfterDay ? 0 : (isGroupStart ? Theme.spacing.lg : Theme.spacing.micro)
        let size = metrics.size
        let frame = CGRect(x: ChatBubbleLayout.horizontalMargin, y: top, width: size.width, height: size.height)
        bubbleFrame = frame
        typingBubble.frame = frame
    }

    /// The peer sent a message: prepare the message on the typing bubble's rect. The controller
    /// starts the morph once the new row height has settled, so a second layout pass cannot snap it.
    private func morphFromTyping(from current: CGRect) {
        isAppearing = false
        let typingSize = typingBubble.bounds.size
        guard typingSize.width > 0, typingSize.height > 0,
              bubbleFrame.width > 0, bubbleFrame.height > 0,
              current.width > 0, current.height > 0,
              !UIAccessibility.isReduceMotionEnabled
        else {
            finishMorph()
            return
        }
        prepareMorph(current: current)
    }

    func startTypingMorph() {
        guard isTypingMorphing else { return }
        // Same timing as the row-height animation in `applyInPlace`: the message's transform has
        // to advance with the cell's height, or the bubble's bottom drifts off the composer.
        UIView.animate(
            withDuration: ChatBubbleLayout.typingMorphDuration,
            delay: 0,
            usingSpringWithDamping: 1,
            initialSpringVelocity: 0,
            options: [.beginFromCurrentState, .allowUserInteraction]
        ) {
            self.typingBubble.alpha = 0
            self.bubble.alpha = 1
            self.bubble.transform = .identity
        } completion: { [weak self] _ in
            guard let self, self.isTypingMorphing else { return }
            self.finishMorph()
        }
    }

    private func prepareMorph(current: CGRect) {
        isTypingMorphing = true
        typingBubble.layer.removeAllAnimations()
        typingBubble.transform = .identity
        typingBubble.alpha = 1
        typingBubble.isHidden = false
        typingBubble.frame = current
        bubble.layer.removeAllAnimations()
        bubble.alpha = 0
        bubble.transform = morphTransform()
    }

    /// Starts the message exactly as tall as the typing bubble and grows it with the row, anchored
    /// to its top-left. The scale curve matches the row-height animation, so the bubble's top rides
    /// the row's top and its bottom stays on the composer instead of sliding up from below.
    private func morphTransform() -> CGAffineTransform {
        let scale = min(1, ChatBubbleLayout.typingSize.height / bubbleFrame.height)
        return CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale,
            tx: -bubbleFrame.width * (1 - scale) / 2,
            ty: -bubbleFrame.height * (1 - scale) / 2
        )
    }

    func cancelTypingMorph() {
        isTypingMorphing = false
        bubble.layer.removeAllAnimations()
        bubble.alpha = 1
        bubble.transform = .identity
        resetTypingBubble()
    }

    private func finishMorph() {
        isTypingMorphing = false
        typingBubble.isHidden = true
        typingBubble.stop()
        typingBubble.alpha = 1
        typingBubble.transform = .identity
        typingBubble.frame = .zero
        bubble.alpha = 1
        bubble.transform = .identity
    }
}
