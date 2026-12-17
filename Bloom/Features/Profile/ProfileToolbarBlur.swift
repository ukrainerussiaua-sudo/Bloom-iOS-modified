//
//  ProfileToolbarBlur.swift
//  Bloom
//

import SwiftUI

/// The profile's own top blur: no dimming tint, but the same radius and overlap as the shared
/// header blur so the merged avatar and name sit on a softer edge than a standard header.
/// It reads the merge progress itself, so the screen's body never invalidates while scrolling.
struct ProfileToolbarBlur: View {
    let scrollState: ProfileScrollState

    private var isVisible: Bool {
        scrollState.mergeProgress >= 1
    }

    var body: some View {
        VariableBlurView(
            height: scrollState.statusBarInset + VariableBlurView.overlap,
            color: nil,
            dimming: false
        )
        .allowsHitTesting(false)
        .opacity(isVisible ? 1 : 0)
        .animation(.easeOut(duration: 0.2), value: isVisible)
    }
}

extension View {
    /// Fades the profile-only top blur in once the avatar has fully merged into the cutout.
    func profileToolbarBlur(scrollState: ProfileScrollState) -> some View {
        overlay(alignment: .top) {
            ProfileToolbarBlur(scrollState: scrollState)
        }
    }
}
