//
//  ProfileFloatingNameView.swift
//  Bloom
//

import SwiftUI

/// The name shrinks from 26 pt bold to the 17 pt semibold toolbar title on the gooey clock.
/// The size is a `scaleEffect` of `17/26`; the weight switches at 0.85 because `Font.Weight`
/// is not interpolatable. It reads the merge progress itself, so the screen's body stays idle.
struct ProfileFloatingNameView: View {
    let scrollState: ProfileScrollState
    let name: String

    var body: some View {
        if let startY = scrollState.nameRestMidY, scrollState.mergeProgress > 0 {
            GeometryReader { proxy in
                let originY = proxy.frame(in: .global).minY
                let progress = scrollState.mergeProgress
                let start = startY - originY
                let end = scrollState.toolbarCenterY - originY
                let nameY = start + (end - start) * progress
                let scale = 1 + (Theme.toolbarTitle.fontSize / Theme.profileHeader.nameFontSize - 1) * progress
                let weight: Font.Weight = progress >= 0.85 ? Theme.toolbarTitle.fontWeight : .bold

                Text(name)
                    .font(.system(size: Theme.profileHeader.nameFontSize, weight: weight, design: .rounded))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: proxy.size.width - 2 * (Theme.spacing.lg + Theme.spacing.sm))
                    .scaleEffect(scale)
                    .position(x: proxy.size.width / 2, y: nameY)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
