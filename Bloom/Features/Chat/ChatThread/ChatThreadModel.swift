//
//  ChatThreadModel.swift
//  Bloom
//

import Observation
import SwiftUI

/// Which message's replies are open over the feed.
@Observable
@MainActor
final class ChatThreadModel {
    var parentID: Int?
    /// Window frames of the bubbles already on screen, so the thread's copies fly out of them.
    private(set) var sources: [Int: CGRect] = [:]
    /// Where the thread's bubbles were when it closed, so the feed rows fly back home.
    private(set) var returnSources: [Int: CGRect] = [:]
    /// The list behind the overlay, read once on close to learn where its bubbles ended up.
    weak var controller: ChatMessageCollectionController?

    func open(_ id: Int, sources: [Int: CGRect] = [:]) {
        self.sources = sources
        returnSources = [:]
        withAnimation(.smooth(duration: 0.5)) { parentID = id }
    }

    /// Moves an already-open thread to the root the SDK resolved.
    func retarget(to id: Int) {
        guard parentID != nil, parentID != id else { return }
        sources = [:]
        parentID = id
    }

    /// Closing is one step: the thread list goes away now, the feed rows fly home from where they were.
    func close() {
        guard parentID != nil else { return }
        returnSources = controller?.visibleBubbleFrames ?? [:]
        sources = [:]
        withAnimation(.smooth(duration: 0.5)) { parentID = nil }
    }
}
