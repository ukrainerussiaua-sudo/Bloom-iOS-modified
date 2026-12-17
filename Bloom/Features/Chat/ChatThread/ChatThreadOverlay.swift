//
//  ChatThreadOverlay.swift
//  Bloom
//

import SwiftUI

/// The replies to one message, drawn by the feed's own list over the blurred and scaled chat behind it.
struct ChatThreadOverlay: View {
    let store: MessagesStore
    let accent: AppAccent
    let topInset: CGFloat
    let composerHeight: CGFloat

    @Environment(ChatThreadModel.self) private var thread
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(KeyboardTracker.self) private var keyboard

    var body: some View {
        ZStack {
            if let parentID = thread.parentID {
                ChatThreadList(
                    items: items(parentID: parentID),
                    accent: accent,
                    seenID: store.lastSeenId,
                    topInset: topInset,
                    composerHeight: composerHeight,
                    keyboard: keyboard,
                    sources: thread.sources,
                    onReply: { store.beginReply($0) },
                    onClose: { thread.close() }
                )
                .ignoresSafeArea()
                .transition(.identity)
            }
        }
        .allowsHitTesting(thread.parentID != nil)
        .animation(reduceMotion ? nil : .smooth(duration: 0.5), value: thread.parentID)
    }

    private func items(parentID: Int) -> [MessageItem] {
        let parent = store.data.first { $0.id == parentID }
        // The server stores threads flat: every reply points at the root, even a reply to a reply.
        let replies = store.data.filter { $0.threadID == parentID && $0.id != parentID && !$0.isTyping }
        return (parent.map { [$0] } ?? []) + replies
    }
}
