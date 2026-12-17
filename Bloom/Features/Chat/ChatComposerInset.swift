//
//  ChatComposerInset.swift
//  Bloom
//

import SwiftUI

/// Owns the per-frame keyboard geometry so the composer's own body stays out of it.
struct ChatComposerInset: View {
    /// The footer height without the animated paddings: feeding the animated size back into the feed
    /// would re-lay it out on every keyboard frame.
    let scroll: ChatScrollModel
    let onFooterHeight: (CGFloat) -> Void

    @Environment(KeyboardTracker.self) private var keyboard

    var body: some View {
        ChatFooterView(scroll: scroll)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                onFooterHeight(height)
            }
            .padding(.horizontal, KeyboardTracker.padding(for: keyboard.progress))
            .padding(.top, Theme.spacing.md)
            .padding(.bottom, KeyboardTracker.bottomInset(for: keyboard.progress))
    }
}
