//
//  ChatTypingDotsView.swift
//  Bloom
//

import SwiftUI
import UIKit

/// Three dots that pulse one after another inside the typing bubble.
final class ChatTypingDotsView: UIView {
    private let dots = (0 ..< 3).map { _ in UIView() }
    private let diameter: CGFloat
    private let spacing: CGFloat
    private var isAnimating = false

    init(diameter: CGFloat = 7, spacing: CGFloat = 5) {
        self.diameter = diameter
        self.spacing = spacing
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        for dot in dots {
            dot.backgroundColor = UIColor(Theme.colors.secondaryText)
            dot.alpha = 0.55
            addSubview(dot)
        }
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            stop()
        } else {
            start()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let total = diameter * CGFloat(dots.count) + spacing * CGFloat(dots.count - 1)
        let startX = (bounds.width - total) / 2
        let dotY = (bounds.height - diameter) / 2
        for (index, dot) in dots.enumerated() {
            dot.frame = CGRect(
                x: startX + CGFloat(index) * (diameter + spacing),
                y: dotY,
                width: diameter,
                height: diameter
            )
            dot.layer.cornerRadius = diameter / 2
        }
    }

    func start() {
        guard !isAnimating, window != nil, superview?.isHidden != true else { return }
        guard !UIAccessibility.isReduceMotionEnabled else {
            for dot in dots {
                dot.alpha = 0.55
            }
            return
        }
        isAnimating = true
        let begin = CACurrentMediaTime()
        for (index, dot) in dots.enumerated() {
            let delay = Double(index) * 0.15
            dot.layer.add(Self.pulse(begin: begin + delay), forKey: "pulse")
            dot.layer.add(Self.scale(begin: begin + delay), forKey: "scale")
        }
    }

    func stop() {
        guard isAnimating else { return }
        isAnimating = false
        for dot in dots {
            dot.layer.removeAnimation(forKey: "pulse")
            dot.layer.removeAnimation(forKey: "scale")
            dot.alpha = 0.55
            dot.transform = .identity
        }
    }

    private static func pulse(begin: CFTimeInterval) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: "opacity")
        animation.values = [0.35, 1, 0.35]
        animation.keyTimes = [0, 0.5, 1]
        animation.duration = 1.1
        animation.beginTime = begin
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        return animation
    }

    private static func scale(begin: CFTimeInterval) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: "transform.scale")
        animation.values = [0.8, 1, 0.8]
        animation.keyTimes = [0, 0.5, 1]
        animation.duration = 1.1
        animation.beginTime = begin
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        return animation
    }
}
