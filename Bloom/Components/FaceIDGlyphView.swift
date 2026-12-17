//
//  FaceIDGlyphView.swift
//  Bloom
//

import Lottie
import SwiftUI

/// The animated Face ID glyph from `faceId.json`. The file fills black, so the glyph is drawn
/// as a mask over the tint colour instead of relying on the fill.
struct FaceIDGlyphView: View {
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let size: CGFloat = 25
    /// The animation canvas; masking at full canvas and scaling down keeps the glyph uncropped.
    private static let canvas: CGFloat = 28

    var body: some View {
        tint
            .frame(width: Self.canvas, height: Self.canvas)
            .mask {
                LottieView(animation: LottieAnimation.named("faceId"))
                    .resizable()
                    .playbackMode(playbackMode)
            }
            .scaleEffect(Self.size / Self.canvas)
            .frame(width: Self.size, height: Self.size)
            .accessibilityHidden(true)
    }

    /// Reduce Motion keeps one readable frame instead of the loop.
    private var playbackMode: LottiePlaybackMode {
        reduceMotion
            ? .paused(at: .progress(0.4))
            : .playing(.fromProgress(0, toProgress: 1, loopMode: .loop))
    }
}
