//
//  ChatThreadBadgeView.swift
//  Bloom
//

import SwiftUI
import UIKit

/// "N replies ›" under a message that started a thread.
final class ChatThreadBadgeView: UIView {
    private let icon = UIImageView(image: UIImage(named: "chat.bubbles")?.withRenderingMode(.alwaysTemplate))
    private let label = UILabel()
    private let chevron = UIImageView(image: UIImage(named: "chevron.right")?.withRenderingMode(.alwaysTemplate))
    private var isMine = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        let color = UIColor(Theme.colors.secondaryText)
        icon.contentMode = .scaleAspectFit
        chevron.contentMode = .scaleAspectFit
        label.font = ChatBubbleLayout.threadFont
        label.textColor = color
        icon.tintColor = color
        chevron.tintColor = color
        for view in [icon, label, chevron] {
            addSubview(view)
        }
    }

    required init?(coder: NSCoder) {
        nil
    }

    func apply(text: String, me: Bool) {
        label.text = text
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
        chevron.frame = CGRect(
            x: bounds.width - trailing - 13,
            y: (bounds.height - 13) / 2 + 0.5,
            width: 13,
            height: 13
        )
        label.frame = CGRect(
            x: icon.frame.maxX + 5,
            y: 0,
            width: max(0, chevron.frame.minX - 5 - icon.frame.maxX - 5),
            height: bounds.height
        )
    }
}
