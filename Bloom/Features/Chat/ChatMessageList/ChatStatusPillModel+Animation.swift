//
//  ChatStatusPillModel+Animation.swift
//  Bloom
//

import SwiftUI
import UIKit

extension ChatStatusPillModel {
    /// On an emoji-only bubble the receipt matches the time badge: same height, square when collapsed.
    func configure(
        phase: Phase,
        text: String,
        accent: AppAccent,
        readTime: String? = nil,
        emojiBadgeHeight: CGFloat? = nil,
        morphOffset: CGPoint = .zero
    ) {
        let changed = self.phase != phase
        self.accent = accent
        self.phase = phase
        self.text = text
        isEmoji = emojiBadgeHeight != nil
        collapsedSize = emojiBadgeHeight ?? Self.size
        self.morphOffset = morphOffset
        updateExpandedText(readTime)
        if changed {
            updateDraw(animated: isVisible && isSettled)
        }
        updateInteractive()
    }

    /// `hidden` leaves the pill transparent until the message reveal drives it in with the bubble.
    func show(hidden: Bool = false) {
        guard !isVisible else { return }
        isVisible = true
        isHiding = false
        flightTask?.cancel()
        rise = 0
        flightProgress = hidden ? 0 : 1
        scaleProgress = hidden ? 0 : 1
        morphProgress = hidden ? 0 : 1
        opacity = hidden ? 0 : 1
        blur = 0
        isSettled = !hidden
        updateDraw(animated: false)
        updateInteractive()
    }

    /// Flies the pill in from under the message, then scales and fades it into the corner.
    func playAppearance(rise: CGFloat) {
        guard isVisible else { return }
        flightTask?.cancel()
        isHiding = false
        onLayerChange?(false)
        prepareAppearance(rise: rise)
        if isEmoji {
            startEmojiMorph()
        } else {
            startOrbit()
        }
        flightTask = Task { @MainActor [weak self] in await self?.runAppearance() }
    }

    private func prepareAppearance(rise: CGFloat) {
        self.rise = rise
        flightProgress = 0
        scaleProgress = 0
        morphProgress = 1
        opacity = 0
        blur = isEmoji ? 0 : Self.flightBlur
        isSettled = false
        firstDrawn = false
        secondDrawn = false
        updateInteractive()
    }

    /// The emoji receipt is the same size as the time badge, so it slides out of it.
    private func startEmojiMorph() {
        flightProgress = 1
        scaleProgress = 1
        morphProgress = 0
        withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
            morphProgress = 1
            opacity = 1
            firstDrawn = phase != .sending
            secondDrawn = phase == .read
        }
    }

    private func startOrbit() {
        withAnimation(.smooth(duration: Self.appearDuration)) {
            flightProgress = 1
        }
        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            scaleProgress = 1
            opacity = 1
            blur = 0
            firstDrawn = phase != .sending
            secondDrawn = phase == .read
        }
    }

    private func runAppearance() async {
        try? await Task.sleep(for: .seconds(Self.appearDuration / 2))
        guard !Task.isCancelled, isVisible else { return }
        onLayerChange?(true)
        try? await Task.sleep(for: .seconds(Self.appearDuration / 2))
        guard !Task.isCancelled, isVisible else { return }
        rise = 0
        isSettled = true
        updateInteractive()
    }

    /// Fades and shrinks the pill in place, or slides it back into the emoji time badge.
    func hide(animated: Bool) {
        guard isVisible else { return }
        isVisible = false
        isHiding = true
        isSettled = false
        flightTask?.cancel()
        updateInteractive()
        guard animated else {
            clearHiddenState()
            return
        }
        rise = Self.hideRise
        flightProgress = 1
        if isEmoji {
            hideEmoji()
        } else {
            hideStandard()
        }
        flightTask = Task { @MainActor [weak self] in await self?.runHide() }
    }

    private func hideEmoji() {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
            morphProgress = 0
            opacity = 0
        }
    }

    private func hideStandard() {
        // Fade and shrink in place: travelling down made the pill cross the next message's
        // status pill. The longer ease-in keeps the glass from turning dark halfway through.
        withAnimation(.easeIn(duration: 0.4)) {
            scaleProgress = 0
            opacity = 0
            blur = Self.flightBlur
        }
    }

    private func clearFlightState() {
        flightProgress = 0
        scaleProgress = 0
        opacity = 0
        blur = 0
        rise = 0
        morphProgress = 1
    }

    private func clearHiddenState() {
        rise = 0
        flightProgress = 0
        scaleProgress = 0
        morphProgress = 0
        opacity = 0
        blur = 0
    }

    private func runHide() async {
        try? await Task.sleep(for: .seconds(Self.hideDuration / 2))
        guard !Task.isCancelled else { return }
        onLayerChange?(false)
    }

    func setExpanded(_ expanded: Bool, animated: Bool) {
        guard expanded != isExpanded else { return }
        let shift = tickShiftValue(expanded: expanded)
        if animated {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.68)) {
                isExpanded = expanded
                tickShift = shift
            }
        } else {
            isExpanded = expanded
            tickShift = shift
        }
    }

    func tap() {
        guard isInteractive, phase == .read else { return }
        onTap?()
    }

    /// Returns the pill to its offscreen state before the cell is reused.
    func reset() {
        flightTask?.cancel()
        flightTask = nil
        isVisible = false
        isHiding = false
        isSettled = false
        phase = .sending
        text = ""
        expandedText = ""
        accent = .blue
        isExpanded = false
        expandedWidth = Self.size
        collapsedSize = Self.size
        isEmoji = false
        morphOffset = .zero
        clearFlightState()
        firstDrawn = false
        secondDrawn = false
        tickShift = 0
        isInteractive = false
        onTap = nil
        onLayerChange = nil
    }

    private func updateExpandedText(_ readTime: String?) {
        expandedText = readTime.map { String(localized: "Read at \($0)") } ?? String(localized: "Read")
        let font: UIFont = ChatBubbleLayout.statusFont
        let labelWidth = ceil((expandedText as NSString).size(withAttributes: [.font: font]).width)
        expandedWidth = max(collapsedSize, labelWidth + 20)
    }

    private func updateDraw(animated: Bool) {
        let first = phase != .sending
        let second = phase == .read
        let shift = tickShiftValue(expanded: isExpanded)
        guard animated else {
            firstDrawn = first
            secondDrawn = second
            tickShift = shift
            return
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 1)) {
            firstDrawn = first
            secondDrawn = second
            tickShift = shift
        }
    }
}
