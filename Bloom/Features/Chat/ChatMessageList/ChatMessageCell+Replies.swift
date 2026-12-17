//
//  ChatMessageCell+Replies.swift
//  Bloom
//

import UIKit

extension ChatMessageCell {
    func layoutBubble(metrics: ChatBubbleMetrics, state: ChatCellState, isGroupStart: Bool) {
        let top = state.isAfterDay ? 0 : (isGroupStart ? Theme.spacing.lg : Theme.spacing.micro)
        let quote = metrics.quoteSize
        let thread = metrics.threadSize
        let bubbleTop = top + (quote?.height ?? 0) + (quote == nil ? 0 : ChatBubbleLayout.quoteGap)
        // A reconfigure during the reveal (a pending message becoming the server one) can change
        // the bubble's height. Set bounds/center, not frame: assigning a frame while translated
        // cancels the +135 offset and the reveal snaps.
        let frame = CGRect(
            x: alignedX(metrics.size.width, state: state),
            y: bubbleTop,
            width: metrics.size.width,
            height: metrics.size.height
        )
        bubbleFrame = frame
        bubble.bounds = CGRect(origin: .zero, size: frame.size)
        bubble.center = CGPoint(x: frame.midX, y: frame.midY)
        blurView.bounds = bubble.bounds
        blurView.center = bubble.center
        if let quote {
            place(quoteView, size: quote, top: top, state: state)
        }
        if let thread {
            let threadTop = bubbleTop + metrics.size.height + ChatBubbleLayout.threadGap
            place(threadView, size: thread, top: threadTop, state: state)
        }
    }

    private func place(_ view: UIView, size: CGSize, top: CGFloat, state: ChatCellState) {
        view.frame = CGRect(x: alignedX(size.width, state: state), y: top, width: size.width, height: size.height)
    }

    private func alignedX(_ width: CGFloat, state: ChatCellState) -> CGFloat {
        item?.me == true
            ? state.width - ChatBubbleLayout.horizontalMargin - width
            : ChatBubbleLayout.horizontalMargin
    }
}
