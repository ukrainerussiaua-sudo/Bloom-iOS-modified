//
//  KeyboardTracker.swift
//  Bloom
//

import Observation
import SwiftUI
import UIKit

@Observable
@MainActor
final class KeyboardTracker: NSObject {
    static let hiddenPadding: CGFloat = 28
    static let visiblePadding: CGFloat = 16

    private(set) var progress: CGFloat = 0
    /// Bumped when the back swipe takes the keyboard away, so the composer drops its focus state too.
    private(set) var focusResets = 0
    /// Bumped when the chat menu closes, so the composer takes the keyboard back.
    private(set) var focusRestores = 0

    @ObservationIgnored private weak var window: UIWindow?
    @ObservationIgnored private var safeAreaBottom: CGFloat = 0
    @ObservationIgnored private var keyboardHeight: CGFloat = 0
    @ObservationIgnored private var keyboardDocked = false
    /// Screen position of the content's bottom edge when the menu opened; `nil` when nothing is held.
    @ObservationIgnored private var lockedViewportBottom: CGFloat?
    @ObservationIgnored private var shouldRestoreAfterMenu = false
    /// Set when the menu closed and the composer is bringing the keyboard back; the hold is dropped
    /// as soon as the keyboard is fully up, so a later keyboard open/close cannot leave a pit.
    @ObservationIgnored private var awaitingKeyboardRestore = false
    /// The keyboard's own animation, so the feed moves on the same curve instead of a hardcoded one.
    @ObservationIgnored private var animationDuration: TimeInterval = 0.25
    @ObservationIgnored private var animationCurve: UIView.AnimationCurve = .easeInOut
    /// Called in the keyboard notification itself, before SwiftUI's next update: the feed starts its
    /// inset animation in the same run loop as UIKit's keyboard, so the two cannot drift apart.
    @ObservationIgnored private var keyboardObservers: [KeyboardObserver] = []

    private final class KeyboardObserver {
        weak var owner: AnyObject?
        let handler: () -> Void

        init(owner: AnyObject, handler: @escaping () -> Void) {
            self.owner = owner
            self.handler = handler
        }
    }

    /// The feed and a thread opened on top of it share one tracker, so both follow the keyboard alike.
    func observeKeyboard(_ owner: AnyObject, _ handler: @escaping () -> Void) {
        keyboardObservers.removeAll { $0.owner == nil }
        keyboardObservers.append(KeyboardObserver(owner: owner, handler: handler))
    }

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardChanged(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    static func padding(for progress: CGFloat) -> CGFloat {
        hiddenPadding + (visiblePadding - hiddenPadding) * progress
    }

    static func bottomInset(for progress: CGFloat) -> CGFloat {
        hiddenPadding + (Theme.spacing.md - hiddenPadding) * progress
    }

    static func dockedHeight(for frame: CGRect, in bounds: CGRect) -> CGFloat {
        let overlap = bounds.intersection(frame)
        guard !overlap.isNull, frame.maxY >= bounds.maxY - 0.5 else { return 0 }
        return overlap.height
    }

    static func progress(safeArea: CGFloat, restingInset: CGFloat, keyboardHeight: CGFloat) -> CGFloat {
        guard keyboardHeight > restingInset else { return 0 }
        return min(1, max(0, (safeArea - restingInset) / (keyboardHeight - restingInset)))
    }

    func attach(in window: UIWindow) {
        self.window = window
        updateProgress()
    }

    func update(safeAreaBottom: CGFloat) {
        self.safeAreaBottom = safeAreaBottom
        updateProgress()
    }

    /// Keyboard height while it is on screen, `nil` when it is hidden. Observed: the feed's inset
    /// and the composer both follow it, so it must invalidate SwiftUI on open and close.
    private(set) var visibleHeight: CGFloat?

    /// Empty room under the last message while the menu holds the keyboard's place: it opens up as
    /// the content's bottom edge drops back down and closes again as the keyboard returns, so the
    /// messages never move.
    func frozenPadding(viewportBottom: CGFloat) -> CGFloat {
        guard let lockedViewportBottom else { return 0 }
        return max(0, viewportBottom - lockedViewportBottom)
    }

    /// Drops the keyboard without moving the messages: the room it frees is handed to the scroll
    /// content, so the menu backdrop can cover the whole screen.
    func suspendForContextMenu(viewportBottom: CGFloat) {
        shouldRestoreAfterMenu = visibleHeight != nil
        awaitingKeyboardRestore = false
        lockedViewportBottom = viewportBottom
        resetFocus()
    }

    /// Called once the bubble is back in the list: the composer takes the keyboard back.
    func resumeAfterContextMenu() {
        guard shouldRestoreAfterMenu else {
            // The menu opened over a hidden keyboard: nothing holds the messages, drop the lock.
            lockedViewportBottom = nil
            return
        }
        shouldRestoreAfterMenu = false
        awaitingKeyboardRestore = true
        focusRestores &+= 1
    }

    /// The screen is going away: drop the hold without bringing the keyboard back.
    func resetContextMenuLock() {
        lockedViewportBottom = nil
        shouldRestoreAfterMenu = false
        awaitingKeyboardRestore = false
    }

    /// Runs the animation with the duration and curve the keyboard is using right now.
    func animateWithKeyboard(_ animations: @escaping () -> Void) {
        let curve = UIView.AnimationOptions(rawValue: UInt(animationCurve.rawValue) << 16)
        UIView.animate(
            withDuration: animationDuration,
            delay: 0,
            options: [.beginFromCurrentState, curve],
            animations: animations
        )
    }

    func dismiss() {
        if let window {
            window.endEditing(true)
        } else {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
            )
        }
    }

    /// Brings the composer's keyboard back, e.g. when Reply opens the thread.
    func focusComposer() {
        focusRestores &+= 1
    }

    /// Resigns the keyboard and clears the composer's focus, so a cancelled back swipe cannot restore it.
    func resetFocus() {
        focusResets &+= 1
        dismiss()
    }

    @objc private func keyboardChanged(_ notification: Notification) {
        guard let window,
              let info = notification.userInfo,
              let frame = (info[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
        else { return }
        if let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double {
            animationDuration = duration
        }
        if let curve = info[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt {
            animationCurve = UIView.AnimationCurve(rawValue: Int(curve)) ?? .easeInOut
        }
        let frameInWindow = window.convert(frame, from: window.screen.coordinateSpace)
        let height = Self.dockedHeight(for: frameInWindow, in: window.bounds)
        keyboardDocked = height > 0
        if height > 0 {
            keyboardHeight = height
        }
        let visible = height > 0 ? height : nil
        if visibleHeight != visible {
            visibleHeight = visible
        }
        updateProgress()
        keyboardObservers.removeAll { $0.owner == nil }
        for observer in keyboardObservers {
            observer.handler()
        }
    }

    private func updateProgress() {
        guard let window else { return }
        // The safe area is the system's own per-frame keyboard animation: deriving the progress
        // from it keeps the composer on the keyboard's curve instead of a hardcoded one.
        let target = Self.progress(
            safeArea: safeAreaBottom,
            restingInset: window.safeAreaInsets.bottom,
            keyboardHeight: keyboardHeight
        )
        if awaitingKeyboardRestore, target >= 1 {
            awaitingKeyboardRestore = false
            lockedViewportBottom = nil
        }
        guard progress != target else { return }
        progress = target
    }
}
