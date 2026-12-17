//
//  ChatStatusPillModel.swift
//  Bloom
//

import SwiftUI
import UIKit

/// Drives the SwiftUI receipt pill that a UIKit message cell hosts.
@Observable
final class ChatStatusPillModel {
    enum Phase: Equatable {
        case sending
        case sent
        case read
    }

    static let size = ChatBubbleLayout.statusPillSize
    static let appearDuration: TimeInterval = 0.375
    static let hideRise: CGFloat = 0
    static let flightBlur: CGFloat = 4
    static let hideDuration: TimeInterval = 0.36

    var phase: Phase = .sending
    var text = ""
    var expandedText = ""
    var accent: AppAccent = .blue
    var isExpanded = false
    var expandedWidth = ChatBubbleLayout.statusPillSize
    var isVisible = false
    var isHiding = false
    var collapsedSize = ChatBubbleLayout.statusPillSize
    var isEmoji = false
    var morphOffset: CGPoint = .zero
    var morphProgress: CGFloat = 1
    var flightProgress: CGFloat = 0
    var scaleProgress: CGFloat = 0
    var opacity: Double = 0
    var blur: CGFloat = 0
    var rise: CGFloat = 0
    var firstDrawn = false
    var secondDrawn = false
    var tickShift: CGFloat = 0
    var isInteractive = false

    @ObservationIgnored var flightTask: Task<Void, Never>?
    @ObservationIgnored var isSettled = false
    @ObservationIgnored var onTap: (() -> Void)?
    /// Called with `true` when the pill should come above the bubble, `false` for below.
    @ObservationIgnored var onLayerChange: ((Bool) -> Void)?

    var expandedHeight: CGFloat {
        max(29, collapsedSize)
    }

    /// The single tick sits a little left; the pair sits centered so the two overlap cleanly.
    func tickShiftValue(expanded: Bool) -> CGFloat {
        phase == .sent && !expanded ? -2.5 : 0
    }

    func updateInteractive() {
        isInteractive = isVisible && isSettled && phase == .read
    }
}
