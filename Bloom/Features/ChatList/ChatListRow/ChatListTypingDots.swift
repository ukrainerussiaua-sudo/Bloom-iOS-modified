//
//  ChatListTypingDots.swift
//  Bloom
//

import SwiftUI

/// The chat bubble's typing dots, slightly smaller for the chat list preview.
struct ChatListTypingDots: UIViewRepresentable {
    private enum Metrics {
        static let diameter: CGFloat = 6
        static let spacing: CGFloat = 4
    }

    func makeUIView(context: Context) -> ChatTypingDotsView {
        ChatTypingDotsView(diameter: Metrics.diameter, spacing: Metrics.spacing)
    }

    func updateUIView(_ uiView: ChatTypingDotsView, context: Context) {}

    func sizeThatFits(
        _ proposal: ProposedViewSize,
        uiView: ChatTypingDotsView,
        context: Context
    ) -> CGSize? {
        CGSize(width: Metrics.diameter * 3 + Metrics.spacing * 2, height: Metrics.diameter)
    }
}
