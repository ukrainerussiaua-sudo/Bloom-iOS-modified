//
//  ChatMessageCell.swift
//  Bloom
//

import UIKit

/// Everything a cell needs besides the row itself.
struct ChatCellState {
    let seenID: Int
    let lastOwnID: Int
    let lastReadOwnID: Int
    let isLifted: Bool
    /// Its bubble is flying into the thread, so the row stays empty in the feed behind.
    let isTransferred: Bool
    let accent: AppAccent
    let width: CGFloat
    let appearing: Set<UUID>
    let isStatusExpanded: Bool
    let isAfterDay: Bool
    let glassIncoming: Bool
    let onLongPress: (MessageItem, CGRect) -> Void
    let onStatusTap: (UUID) -> Void
    let onOpenThread: (Int) -> Void
}

/// One bubble plus the glass status pill in its corner. Frames are precomputed.
final class ChatMessageCell: UICollectionViewCell {
    static let reuseID = "ChatMessageCell"

    let bubble = ChatBubbleView()
    let typingBubble = ChatTypingBubbleView()
    let quoteView = ChatQuoteView()
    let threadView = ChatThreadBadgeView()
    let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
    let statusPill = ChatStatusPillModel()
    lazy var statusHost = ChatStatusHostView(model: statusPill)
    var item: MessageItem?
    var onLongPress: ((MessageItem, CGRect) -> Void)?
    var onStatusTap: ((UUID) -> Void)?
    var onOpenThread: ((Int) -> Void)?
    private var hasQuote = false
    private var hasThread = false
    var isAppearing = false
    /// An emoji bubble has no fill, so a backdrop blur would frost the list behind it.
    var allowsBlur = true
    private var isEmojiMessage = false
    var showsStatus = false
    /// The untransformed bubble frame, so a reveal's +135 translation cannot move the pill.
    var bubbleFrame: CGRect = .zero
    var isTypingMorphing = false

    private(set) var renderID: UUID?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.transform = CGAffineTransform(scaleX: 1, y: -1)
        // The receipt hangs a few points past the bubble, so the cell must not clip it.
        clipsToBounds = false
        contentView.clipsToBounds = false

        // Below the bubble: during the morph the message has to cover the fading typing pill,
        // otherwise its dots sit on top of an emoji-only message.
        typingBubble.isHidden = true
        contentView.addSubview(typingBubble)
        quoteView.isHidden = true
        contentView.addSubview(quoteView)
        contentView.addSubview(bubble)
        threadView.isHidden = true
        contentView.addSubview(threadView)
        quoteView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleQuoteTap)))
        threadView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleThreadTap)))
        blurView.layer.cornerRadius = ChatBubbleLayout.cornerRadius
        blurView.clipsToBounds = true
        blurView.isUserInteractionEnabled = false
        blurView.isHidden = true
        contentView.addSubview(blurView)
        contentView.addSubview(statusHost)

        let press = UILongPressGestureRecognizer(target: self, action: #selector(handlePress(_:)))
        press.minimumPressDuration = 0.32
        press.allowableMovement = 14
        bubble.addGestureRecognizer(press)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The row grows upward from the composer. Pinning the typing bubble to the cell's bottom
        // makes the row-height animation move it in lockstep with the message's transform.
        guard isTypingMorphing else { return }
        let size = ChatBubbleLayout.typingSize
        typingBubble.frame = CGRect(
            x: ChatBubbleLayout.horizontalMargin,
            y: max(0, bounds.height - size.height),
            width: size.width,
            height: size.height
        )
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        bubble.layer.removeAllAnimations()
        bubble.transform = .identity
        bubble.alpha = 1
        bubble.isHidden = false
        cancelTypingMorph()
        blurView.isHidden = true
        blurView.alpha = 1
        blurView.transform = .identity
        isAppearing = false
        isEmojiMessage = false
        bubbleFrame = .zero
        resetReplyViews()
        statusPill.reset()
        bubble.onTimePillTap = nil
        statusHost.layer.removeAllAnimations()
        statusHost.transform = .identity
        statusHost.isHidden = true
        showsStatus = false
        item = nil
        renderID = nil
        onLongPress = nil
        onStatusTap = nil
        onOpenThread = nil
    }

    func configure(
        row: MessageRow,
        metrics: ChatBubbleMetrics,
        state: ChatCellState
    ) {
        guard case let .message(item, isGroupStart, _) = row else { return }
        let previous = adopt(item)
        isEmojiMessage = metrics.emoji
        configureActions(state)
        if item.isTyping {
            configureTyping(metrics: metrics, state: state, isGroupStart: isGroupStart)
        } else {
            configureMessage(
                metrics: metrics,
                state: state,
                isGroupStart: isGroupStart,
                previous: previous
            )
        }
        setLifted(state.isLifted || state.isTransferred)
    }

    /// Only the same row may morph: a reused cell can still hold the typing item while it is
    /// configured for another message, and morphing from that stale frame lands anywhere.
    private func adopt(_ item: MessageItem) -> (wasTyping: Bool, frame: CGRect) {
        let previous = (
            wasTyping: self.item?.isTyping == true && self.item?.renderID == item.renderID,
            frame: typingBubble.frame
        )
        if isTypingMorphing, self.item?.renderID != item.renderID {
            cancelTypingMorph()
        }
        statusHost.isHidden = item.isTyping
        self.item = item
        renderID = item.renderID
        return previous
    }

    private func configureActions(_ state: ChatCellState) {
        onLongPress = state.onLongPress
        onStatusTap = state.onStatusTap
        onOpenThread = state.onOpenThread
        bubble.onTimePillTap = { [weak self] in
            guard let self, let renderID = self.renderID else { return }
            self.onStatusTap?(renderID)
        }
        statusPill.onLayerChange = { [weak self] in self?.handleStatusLayerChange($0) }
    }

    private func resetReplyViews() {
        for view in [quoteView, threadView] {
            view.layer.removeAllAnimations()
            view.alpha = 1
            view.transform = .identity
            view.isHidden = true
        }
        hasQuote = false
        hasThread = false
    }

    func configureReplyViews(metrics: ChatBubbleMetrics, item: MessageItem) {
        hasQuote = metrics.quoteSize != nil
        hasThread = metrics.threadText != nil
        if let preview = item.replyPreview {
            quoteView.apply(preview: preview, me: item.me)
        }
        if let text = metrics.threadText {
            threadView.apply(text: text, me: item.me)
        }
        quoteView.isHidden = !hasQuote
        threadView.isHidden = !hasThread
    }

    func setStatusOnTop(_ onTop: Bool) {
        contentView.bringSubviewToFront(onTop ? statusHost : bubble)
    }

    private func handleStatusLayerChange(_ onTop: Bool) {
        guard !UIAccessibility.isReduceMotionEnabled, allowsBlur else { return }
        setStatusOnTop(onTop)
    }

    func setEmojiStatus(_ phase: ChatStatusPillModel.Phase?, accent: AppAccent, expandedText: String) {
        bubble.setStatus(phase, accent: accent, expandedText: expandedText)
    }

    func setStatusExpanded(_ expanded: Bool, animated: Bool) {
        statusPill.setExpanded(expanded, animated: animated)
        bubble.setStatusExpanded(expanded, animated: animated)
    }

    func setLifted(_ lifted: Bool) {
        bubble.isHidden = lifted || item?.isTyping == true
        quoteView.isHidden = lifted || !hasQuote
        threadView.isHidden = lifted || !hasThread
        // `applyStatus` owns the animated hide; hiding again here would snap it shut.
        if lifted {
            statusPill.hide(animated: false)
        } else if showsStatus, !isEmojiMessage {
            setStatusOnTop(true)
            statusPill.show()
        }
        if lifted {
            blurView.isHidden = true
        }
        if !lifted, !isAppearing, !isTypingMorphing {
            bubble.alpha = 1
        }
    }
}
