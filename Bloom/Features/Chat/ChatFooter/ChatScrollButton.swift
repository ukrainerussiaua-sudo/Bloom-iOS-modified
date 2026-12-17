//
//  ChatScrollButton.swift
//  Bloom
//

import SwiftUI

/// Floats over the feed once the newest message is more than a button away. Kept in its own view so
/// crossing the threshold invalidates this button, not the composer's field and glass.
struct ChatScrollButton: View {
    static let size: CGFloat = 44
    static let iconSize: CGFloat = 26
    /// Slower and springier than the composer's morph, so the button reads as a separate arrival.
    static let morph = Animation.spring(duration: 0.42, bounce: 0.35)

    let scroll: ChatScrollModel
    let namespace: Namespace.ID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(ClearGlassSetting.storageKey) private var clearGlass = false

    var body: some View {
        ZStack {
            if scroll.isScrolledUp {
                button
            }
        }
    }

    private var button: some View {
        Button {
            scroll.scrollToBottom()
        } label: {
            Image("chevron.bottom")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: Self.iconSize, height: Self.iconSize)
                .foregroundStyle(Theme.colors.text)
                .frame(width: Self.size, height: Self.size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .bloomGlass((clearGlass ? BloomGlass.clear : BloomGlass.regular).interactive(), in: .circle)
        .bloomGlassID("scrollToBottom", in: namespace)
        .bloomGlassTransition(reduceMotion: reduceMotion)
        .accessibilityLabel("Scroll to latest message")
        .accessibilityIdentifier("chatScrollToBottomButton")
    }
}
