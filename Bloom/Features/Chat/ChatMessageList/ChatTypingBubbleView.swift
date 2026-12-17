//
//  ChatTypingBubbleView.swift
//  Bloom
//

import SwiftUI
import UIKit

/// The incoming bubble shown while the peer is typing.
final class ChatTypingBubbleView: UIView {
    private let dots = ChatTypingDotsView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(Theme.colors.secondaryBackground)
        layer.cornerRadius = ChatBubbleLayout.cornerRadius
        layer.cornerCurve = .continuous
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityLabel = String(localized: "typing…")
        addSubview(dots)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        dots.frame = bounds
    }

    func start() {
        dots.start()
    }

    func stop() {
        dots.stop()
    }
}
