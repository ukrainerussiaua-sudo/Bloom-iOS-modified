//
//  ChatLiftedContent.swift
//  Bloom
//

import SwiftUI
import UIKit

/// The live bubble re-rendered in the overlay at its exact window frame, with a configurable shadow.
struct ChatLiftedContent: View {
    let item: MessageItem
    let width: CGFloat
    let center: CGPoint
    let scale: CGFloat
    let shadow: ChatMenuShadowStyle
    let shadowOpacity: Double

    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue

    var body: some View {
        let metrics = ChatBubbleLayout.metrics(for: item, width: width)
        ChatBubbleViewRepresentable(
            item: item,
            metrics: metrics,
            accent: AppAccent(rawValue: accentRaw) ?? .blue
        )
        .frame(width: metrics.size.width, height: metrics.size.height)
        .scaleEffect(scale)
        .shadow(
            color: shadow.isEnabled ? shadow.color.opacity(shadowOpacity) : .clear,
            radius: shadow.radius,
            x: shadow.offset.width,
            y: shadow.offset.height
        )
        .position(center)
    }
}

/// The same UIKit bubble the row draws, so the lifted copy cannot re-wrap or resize.
private struct ChatBubbleViewRepresentable: UIViewRepresentable {
    let item: MessageItem
    let metrics: ChatBubbleMetrics
    let accent: AppAccent

    func makeUIView(context: Context) -> ChatBubbleView {
        let view = ChatBubbleView()
        view.apply(item: item, metrics: metrics, accent: accent, glass: false)
        return view
    }

    func updateUIView(_ view: ChatBubbleView, context: Context) {
        view.apply(item: item, metrics: metrics, accent: accent, glass: false)
    }
}
