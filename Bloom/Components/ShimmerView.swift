//
//  ShimmerView.swift
//  Bloom
//

import SwiftUI

/// A soft light band that crosses a shape once, pauses, and repeats, to draw the eye to the
/// primary call to action. Drawn over the label, like a highlight on the glass surface, and the
/// same band lights up the 1.5 pt border as it passes.
struct ShimmerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sweep = Self.start

    private static let bandRatio: CGFloat = 0.3
    private static let start: CGFloat = -0.4
    private static let end: CGFloat = 1.05
    private static let sweepDuration: TimeInterval = 1
    private static let pause: Duration = .seconds(2.4)
    private static let peakOpacity = 0.18
    private static let borderWidth: CGFloat = 1.5
    private static let borderOpacity = 0.25
    private static let litBorderOpacity = 0.9
    private static let tilt = Angle.degrees(20)

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width

            ZStack {
                band(width: width, opacity: Self.peakOpacity)
                    .blur(radius: 6)

                Capsule()
                    .strokeBorder(lineWidth: Self.borderWidth)
                    .foregroundStyle(Theme.colors.white.opacity(Self.borderOpacity))

                Capsule()
                    .strokeBorder(lineWidth: Self.borderWidth)
                    .foregroundStyle(Theme.colors.white.opacity(Self.litBorderOpacity))
                    .mask { band(width: width, opacity: 1) }
            }
        }
        .allowsHitTesting(false)
        .task { await sweepForever() }
    }

    /// Both the surface highlight and the border mask use this builder, so they cannot drift apart.
    private func band(width: CGFloat, opacity: Double) -> some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .white.opacity(opacity), location: 0.5),
                .init(color: .clear, location: 1),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(width: width * Self.bandRatio)
        .rotationEffect(Self.tilt)
        .offset(x: sweep * width)
        .frame(width: width, height: .infinity, alignment: .leading)
    }

    /// A continuous sweep reads as a glitch; one pass followed by a pause reads as a hint.
    private func sweepForever() async {
        guard !reduceMotion else { return }

        while !Task.isCancelled {
            sweep = Self.start
            withAnimation(.linear(duration: Self.sweepDuration)) { sweep = Self.end }
            try? await Task.sleep(for: .seconds(Self.sweepDuration) + Self.pause)
        }
    }
}
