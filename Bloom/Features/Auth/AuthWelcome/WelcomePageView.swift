//
//  WelcomePageView.swift
//  Bloom
//

import SwiftUI

struct WelcomePageView<Icon: View>: View {
    let title: Text
    let subtitle: LocalizedStringKey
    /// Width the copy wraps at: wider than the page so the paragraph stays on two lines,
    /// as in the design. The neighbouring copies are faded out by `progress`, so the
    /// overhang never shows up beside the centred tile.
    var textWidth: CGFloat?
    /// Width of one page, used to normalise the distance to the centre of the carousel.
    var pageWidth: CGFloat = 0
    /// Delay of the tile entrance, so the side tiles follow the centred one.
    var tileDelay: Double = 0
    var appeared: Bool = true
    /// Only the centred page blurs in. The neighbours already carry the carousel's
    /// distance blur, and animating another blur on top of it made that blur flicker.
    var blurIn: Bool = true
    @ViewBuilder var icon: Icon

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Read once, so the effects below capture values instead of the view.
        let page = pageWidth
        let reduced = reduceMotion

        VStack(spacing: Theme.spacing.xxl) {
            Spacer()

            icon
                .frame(width: 138, height: 138)
                .compositingGroup()
                // Linear in `progress`, the rate the copy moves at too: the tile and the
                // text travel together instead of the tile easing off on its own, which
                // made it look like it parked and then jumped.
                .visualEffect { content, proxy in
                    let progress = PageGeometry.progress(proxy, pageWidth: page)
                    let distance = abs(progress)
                    // Reduce Motion keeps the depth cues (scale, lift, fade) and drops
                    // the rotation and blur, which read as movement.
                    return content
                        .scaleEffect(1 - distance * 0.1)
                        .rotationEffect(.degrees(reduced ? 0 : progress * 10))
                        .offset(y: distance * 16)
                        .blur(radius: reduced ? 0 : distance * 8)
                        .opacity(1 - Double(distance) * 0.35)
                }
                .offset(y: appeared ? 0 : 16)
                .blur(radius: blurIn && !appeared ? 8 : 0)
                .opacity(appeared ? 1 : 0)
                .animation(.smooth(duration: 0.75).delay(tileDelay), value: appeared)

            VStack(spacing: Theme.spacing.sm) {
                title
                    .multilineTextAlignment(.center)

                Text(subtitle)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.colors.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .frame(width: textWidth)
            .compositingGroup()
            // The copy travels faster than the tile, and the neighbours' copies are a
            // full page apart, so theirs reach zero exactly as the centred one does: at
            // any moment only the page nearest the middle shows text, but it does not
            // blink out on the first few points of a swipe.
            .visualEffect { content, proxy in
                let progress = PageGeometry.progress(proxy, pageWidth: page)
                return content
                    .offset(x: reduced ? 0 : progress * 80)
                    .opacity(1 - min(Double(abs(progress)) * 2, 1))
            }
            .offset(y: appeared ? 0 : 16)
            .blur(radius: blurIn && !appeared ? 8 : 0)
            .opacity(appeared ? 1 : 0)
            .animation(.smooth(duration: 0.75).delay(0.14), value: appeared)

            Spacer()
        }
    }
}

/// Where a page sits relative to the centre of the carousel: 0 when it fills the middle,
/// ±1 when a neighbour does.
///
/// Read from the geometry proxy inside `visualEffect`, which runs on the render pass:
/// measuring into `@State` instead made every page re-evaluate its body on every scroll
/// frame. The scroll view's own bounds, expressed in the page's coordinates, give the
/// centre without needing the parent to publish one.
///
/// File scope rather than a member: the effect closure is `@Sendable`, and a member of the
/// generic view would capture its metatype.
private enum PageGeometry {
    nonisolated static func progress(_ proxy: GeometryProxy, pageWidth: CGFloat) -> CGFloat {
        guard pageWidth > 0, let bounds = proxy.bounds(of: .scrollView) else { return 0 }
        let progress = (proxy.size.width / 2 - bounds.midX) / pageWidth
        return min(max(progress, -1), 1)
    }
}

struct WelcomeFeatureTile: View {
    let feature: WelcomeFeature

    var body: some View {
        RoundedRectangle(cornerRadius: 34)
            .fill(feature.gradient)
            .overlay {
                Image(feature.icon)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 82, height: 82)
                    .foregroundStyle(feature.iconColor)
                    .shadow(color: .white.opacity(0.55), radius: 0.5, y: 1)
                    .shadow(color: .black.opacity(0.16), radius: 1.5, y: -0.5)
            }
            .shadow(color: .black.opacity(0.2), radius: 20, x: 4, y: 4)
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 40) {
        WelcomePageView(
            title: Text("Easy conversations").font(.system(size: 32, weight: .semibold, design: .rounded)),
            subtitle: "Voice notes, quick replies and a clean interface",
            textWidth: 313
        ) {
            WelcomeFeatureTile(feature: WelcomeFeature.all[1])
        }
        .frame(height: 320)
    }
}
