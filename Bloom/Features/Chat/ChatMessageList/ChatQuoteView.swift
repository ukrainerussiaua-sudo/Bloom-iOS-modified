//
//  ChatQuoteView.swift
//  Bloom
//

import SwiftUI
import UIKit

/// The message a reply answers, as a line above its bubble.
final class ChatQuoteView: UIView {
    private let icon = UIImageView(image: UIImage(named: "arrow.turn.right")?.withRenderingMode(.alwaysTemplate))
    private let label = UILabel()
    private var isMine = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        let color = UIColor(Theme.colors.secondaryText)
        icon.contentMode = .scaleAspectFit
        icon.tintColor = color
        addSubview(icon)
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.font = ChatBubbleLayout.quoteFont
        label.textColor = color
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        nil
    }

    func apply(preview: String, me: Bool) {
        label.text = preview
        isMine = me
        setNeedsLayout()
    }

    /// 10 pt inside the button, plus 4 pt on the side the bubble is anchored to.
    private var leading: CGFloat {
        10 + (isMine ? 0 : 4)
    }

    private var trailing: CGFloat {
        10 + (isMine ? 4 : 0)
    }

    /// The tap target reaches a little past the text, without drawing a background for it.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -Theme.spacing.xs, dy: -Theme.spacing.xxs).contains(point)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        icon.frame = CGRect(x: leading, y: (bounds.height - 13) / 2, width: 13, height: 13)
        label.frame = CGRect(
            x: icon.frame.maxX + 5,
            y: 0,
            width: max(0, bounds.width - icon.frame.maxX - 5 - trailing),
            height: bounds.height
        )
    }
}
