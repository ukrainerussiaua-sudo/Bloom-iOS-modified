//
//  ChatScrollModel.swift
//  Bloom
//

import Foundation

/// The feed reports how far it is from the newest message; only a threshold crossing flips
/// `isScrolledUp`, so the composer does not re-render on every scroll frame.
@Observable
@MainActor
final class ChatScrollModel {
    /// The button appears once the user is a whole button height away from the newest message.
    static let threshold: CGFloat = 44

    private(set) var isScrolledUp = false
    weak var controller: ChatMessageCollectionController?

    func update(distance: CGFloat) {
        let scrolledUp = distance > Self.threshold
        guard scrolledUp != isScrolledUp else { return }
        isScrolledUp = scrolledUp
    }

    func scrollToBottom() {
        controller?.scrollToBottom()
    }
}
