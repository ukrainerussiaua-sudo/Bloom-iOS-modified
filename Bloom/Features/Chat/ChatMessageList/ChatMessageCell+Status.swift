//
//  ChatMessageCell+Status.swift
//  Bloom
//

import UIKit

private struct ChatStatusGeometry {
    let corner: CGPoint
    let badgeHeight: CGFloat?
    let morphOffset: CGPoint
}

extension ChatMessageCell {
    func applyStatus(item: MessageItem, metrics: ChatBubbleMetrics, state: ChatCellState) {
        let isSeen = item.id > 0 && (item.seenAt != nil || item.id <= state.seenID)
        // The newest own message keeps the pill; while it is unread, the newest read one keeps its too.
        showsStatus = item.me && (item.id == state.lastOwnID || item.id == state.lastReadOwnID)
        let phase: ChatStatusPillModel.Phase = item.id < 0 ? .sending : (isSeen ? .read : .sent)
        if metrics.emoji {
            let readTime = item.seenAt.map(MessagesStore.formatted)
            let expandedText = readTime.map { String(localized: "Read at \($0)") } ?? String(localized: "Read")
            updateEmojiStatus(
                phase: showsStatus ? phase : nil,
                accent: state.accent,
                expandedText: expandedText,
                expanded: state.isStatusExpanded
            )
            return
        }
        setEmojiStatus(nil, accent: state.accent, expandedText: "")
        guard showsStatus else {
            hideStatus()
            return
        }
        applyReceipt(item: item, metrics: metrics, state: state, phase: phase)
    }

    private func applyReceipt(
        item: MessageItem,
        metrics: ChatBubbleMetrics,
        state: ChatCellState,
        phase: ChatStatusPillModel.Phase
    ) {
        let text = item.seenAt.map(MessagesStore.formatted) ?? String(localized: "Read")
        let readTime = item.seenAt.map(MessagesStore.formatted)
        let geometry = statusGeometry(metrics: metrics)
        statusPill.configure(
            phase: phase,
            text: text,
            accent: state.accent,
            readTime: readTime,
            emojiBadgeHeight: geometry.badgeHeight,
            morphOffset: geometry.morphOffset
        )
        statusHost.pin(to: geometry.corner)
        statusPill.setExpanded(state.isStatusExpanded, animated: false)
        let renderID = item.renderID
        statusPill.onTap = { [weak self] in self?.onStatusTap?(renderID) }
        // A message that is still revealing gets its rise from `animateAppearance` with the bubble.
        setStatusOnTop(true)
        statusPill.show(hidden: state.appearing.contains(item.renderID))
    }

    private func updateEmojiStatus(
        phase: ChatStatusPillModel.Phase?,
        accent: AppAccent,
        expandedText: String,
        expanded: Bool
    ) {
        setEmojiStatus(phase, accent: accent, expandedText: expandedText)
        setStatusExpanded(phase != nil && expanded, animated: false)
        statusPill.hide(animated: false)
    }

    private func statusGeometry(metrics: ChatBubbleMetrics) -> ChatStatusGeometry {
        // An emoji bubble has no corner of its own: its time pill sits in the bottom-right. Put the
        // receipt beside it at the bottom instead of above it, where a tall emoji leaves it mid-height.
        // The receipt hangs off the bubble's corner, never the reply badge: the badge grows the row and
        // the bubble rises, so an extra offset here would pin the pill in place while the bubble moves.
        let corner = metrics.emoji
            ? CGPoint(x: bubbleFrame.minX + metrics.timeFrame.minX - 2, y: bubbleFrame.maxY - 2)
            : CGPoint(
                x: bubbleFrame.maxX + ChatBubbleLayout.statusPillOffset,
                y: bubbleFrame.maxY + ChatBubbleLayout.statusPillOffset
            )
        guard metrics.emoji else { return ChatStatusGeometry(corner: corner, badgeHeight: nil, morphOffset: .zero) }
        let badgeHeight = metrics.timeFrame.height
        let badgeCenter = CGPoint(
            x: bubbleFrame.minX + metrics.timeFrame.midX,
            y: bubbleFrame.minY + metrics.timeFrame.midY
        )
        let pillCenter = CGPoint(x: corner.x - badgeHeight / 2, y: corner.y - badgeHeight / 2)
        return ChatStatusGeometry(
            corner: corner,
            badgeHeight: badgeHeight,
            morphOffset: CGPoint(x: badgeCenter.x - pillCenter.x, y: badgeCenter.y - pillCenter.y)
        )
    }

    private func hideStatus() {
        guard statusPill.isVisible else { return }
        setStatusOnTop(true)
        statusPill.hide(animated: true)
    }
}
