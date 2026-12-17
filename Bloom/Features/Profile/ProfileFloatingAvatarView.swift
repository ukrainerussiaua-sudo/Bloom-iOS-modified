//
//  ProfileFloatingAvatarView.swift
//  Bloom
//

import SwiftUI

/// Places the gooey avatar above the scroll view and feeds it the current merge geometry.
/// It owns the per-frame observation, so `ProfileView` and the scroll content stay untouched.
struct ProfileFloatingAvatarView: View {
    let scrollState: ProfileScrollState
    let avatarID: String
    let avatarName: String

    var body: some View {
        if scrollState.restMidY != nil, scrollState.mergeProgress < 1 {
            GeometryReader { proxy in
                let originY = proxy.frame(in: .global).minY
                let avatarSize = Theme.profileHeader.avatarSize
                let width = max(avatarSize, scrollState.gooeyIslandSize.width) + 64
                let avatarCenter = CGPoint(x: width / 2, y: scrollState.avatarCenterY - originY)
                let islandCenter = CGPoint(x: width / 2, y: scrollState.islandCenterY - originY)
                let height = max(avatarCenter.y + scrollState.avatarRadius, islandCenter.y) + 64

                ProfileGooeyView(
                    frame: CGSize(width: width, height: height),
                    avatarCenter: avatarCenter,
                    avatarRadius: scrollState.avatarRadius,
                    avatarSize: avatarSize,
                    avatarID: avatarID,
                    avatarName: avatarName,
                    imageBlur: 12 * scrollState.mergeProgress,
                    islandCenter: islandCenter,
                    islandSize: scrollState.gooeyIslandSize,
                    mergeProgress: scrollState.mergeProgress
                )
                .position(x: proxy.size.width / 2, y: height / 2)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}
