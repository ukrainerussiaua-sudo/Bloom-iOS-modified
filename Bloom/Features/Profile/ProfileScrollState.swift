//
//  ProfileScrollState.swift
//  Bloom
//

import SwiftUI
import UIKit

/// The profile's scroll-driven merge geometry. It lives outside the screen's body so a scroll tick
/// only invalidates the views that draw the merge, never `ProfileView.body` or the scroll content.
@Observable
@MainActor
final class ProfileScrollState {
    var avatarMidY: CGFloat?
    var restMidY: CGFloat?
    var nameRestMidY: CGFloat?
    var statusBarInset: CGFloat = 47

    /// True while the content sits at its resting position. While it does, the rest positions follow
    /// every layout report, so insets that settle late (iOS 18) cannot leave a stale baseline that
    /// reads as a scroll and melts the avatar at rest.
    var isAtRest = true {
        didSet {
            guard isAtRest, !oldValue else { return }
            if let avatarMidY { restMidY = avatarMidY }
        }
    }

    /// The window's status bar inset: 47 pt on a notch, 59 pt or more with a Dynamic Island.
    /// The scroll view's own probe reports its content inset, which is larger and not what the cutout needs.
    static var windowTopInset: CGFloat {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene?.windows.first { $0.isKeyWindow }?.safeAreaInsets.top ?? 47
    }

    /// Top inset of the status bar: 59 pt or more means a Dynamic Island, 47 pt means a notch.
    var hasIsland: Bool {
        statusBarInset >= 59
    }

    var islandHeight: CGFloat {
        hasIsland ? Theme.profileHeader.islandHeight : Theme.profileHeader.notchHeight
    }

    var cutoutWidth: CGFloat {
        hasIsland ? Theme.profileHeader.islandWidth : Theme.profileHeader.notchWidth
    }

    /// The cutout's centre, as in the React Native app: 16 pt + a quarter of the inset on island
    /// phones, half the height on notch ones.
    var islandCenterY: CGFloat {
        hasIsland ? islandHeight / 2 + statusBarInset / 4 : islandHeight / 2
    }

    /// The gooey cutout is a little narrower and taller than the hardware island so the melt reads cleanly.
    var gooeyIslandSize: CGSize {
        hasIsland
            ? CGSize(width: cutoutWidth - 10, height: islandHeight + 7.5)
            : CGSize(width: cutoutWidth, height: islandHeight + 9)
    }

    /// The avatar slot's centre while the screen is at the top. It is captured once at rest: the slot
    /// does not change its own layout while scrolling, so a per-frame measurement would freeze the
    /// avatar in place while the content moves under it.
    var avatarRestMidY: CGFloat {
        restMidY ?? 0
    }

    /// How far the avatar flies before it sits inside the cutout.
    var avatarTravel: CGFloat {
        max(avatarRestMidY - islandCenterY, 1)
    }

    var mergeProgress: CGFloat {
        #if DEBUG
            if let forced = ProfileMergeProbe.forcedProgress {
                return forced
            }
        #endif
        // The slot sits in the scroll content, so its own travel is the scroll offset and needs no
        // baseline from a scroll event, which used to land before the content insets had settled.
        let rest = avatarRestMidY
        return min(max((rest - (avatarMidY ?? rest)) / avatarTravel, 0), 1)
    }

    /// The ball shrinks faster than it travels and ends below the cutout's height.
    var avatarRadius: CGFloat {
        let start = Theme.profileHeader.avatarSize / 2
        return start + (islandHeight / 2 - 4 - start) * pow(mergeProgress, 0.75)
    }

    /// One to one with the scroll, the same as the React Native app: the ball is pinned to the content.
    var avatarCenterY: CGFloat {
        max(avatarRestMidY - avatarTravel * mergeProgress, islandCenterY)
    }

    /// The toolbar title's centre line, where the flying name lands.
    var toolbarCenterY: CGFloat {
        statusBarInset + Theme.toolbarTitle.barCenter
    }

    func updateStatusBarInset(_ value: CGFloat) {
        guard value > 0 else { return }
        statusBarInset = value
    }

    func reportAvatarMidY(_ value: CGFloat) {
        guard value > 0 else { return }
        avatarMidY = value
        if restMidY == nil || isAtRest {
            restMidY = value
        }
    }

    func reportNameMidY(_ value: CGFloat) {
        guard value > 0, nameRestMidY == nil || isAtRest else { return }
        nameRestMidY = value
    }
}
