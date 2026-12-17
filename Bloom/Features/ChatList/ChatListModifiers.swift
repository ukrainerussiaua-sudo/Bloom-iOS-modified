//
//  ChatListModifiers.swift
//  Bloom
//
//  Created by Аскольд on 12.08.2026.
//

import BlurSwiftUI
import BlurUIKit
import SwiftUI

struct VariableBlurView: View {
    /// Final radius after the profile's 1.5x boost, written out to keep the call site simple.
    static let maximumBlurRadius: CGFloat = 4.875
    /// The blur reaches 12 pt past the safe area so its edge is not visible under the toolbar.
    static let overlap: CGFloat = 12

    let height: CGFloat
    let color: Color?
    var dimming = true

    var body: some View {
        VariableBlur(direction: .down)
            .maximumBlurRadius(Self.maximumBlurRadius)
            .dimmingClearExtension(.relative(fraction: 0.3))
            .dimmingAlpha(dimming ? .interfaceStyle(lightModeAlpha: 0.9, darkModeAlpha: 0.9) : nil)
            .passesTouchesThrough(true)
            .dimmingTintColor(color)
            .frame(height: height)
            .ignoresSafeArea(edges: .top)
    }
}

struct TopVariableBlurModifier: ViewModifier, Animatable {
    var color: Color = Theme.colors.background
    /// Height of extra tint painted behind the blur, for the gap a top bounce opens.
    var fill: CGFloat = 0
    /// Mixes the pinned block colour into the tint, so the header follows the list.
    var tintProgress: CGFloat?

    var animatableData: CGFloat {
        get { tintProgress ?? 0 }
        set { tintProgress = newValue }
    }

    private var resolvedColor: Color {
        guard let tintProgress else {
            return color
        }
        return color.mix(with: Theme.colors.secondaryBackground, by: tintProgress)
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                GeometryReader { geometry in
                    ZStack(alignment: .top) {
                        if fill > 0 {
                            resolvedColor
                                .frame(height: fill)
                                .ignoresSafeArea(edges: .top)
                        }
                        VariableBlurView(
                            height: geometry.safeAreaInsets.top + VariableBlurView.overlap,
                            color: resolvedColor
                        )
                    }
                }
            }
    }
}

struct BottomSafeAreaGradientModifier: ViewModifier {
    let height: CGFloat?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                GeometryReader { geometry in
                    ZStack(alignment: .bottom) {
                        LinearGradient(
                            colors: [
                                Theme.colors.background.opacity(0.8),
                                Theme.colors.background.opacity(0.45),
                                Theme.colors.background.opacity(0),
                            ],
                            startPoint: .bottom,
                            endPoint: .top
                        )
                        .frame(height: (height != nil) ? height : geometry.safeAreaInsets.bottom)
                    }
                    .frame(
                        width: geometry.size.width,
                        height: height ?? geometry.size.height,
                        alignment: .bottom
                    )
                    .ignoresSafeArea(edges: .bottom)
                    .allowsHitTesting(false)
                    .offset(y: (height != nil) ? 0 : geometry.safeAreaInsets.bottom)
                }
            }
    }
}

extension View {
    func topVariableBlur(color: Color = Theme.colors.background, fill: CGFloat = 0) -> some View {
        modifier(TopVariableBlurModifier(color: color, fill: fill))
    }

    func topVariableBlur(fill: CGFloat, tintProgress: CGFloat) -> some View {
        modifier(TopVariableBlurModifier(fill: fill, tintProgress: tintProgress))
    }

    func bottomSafeAreaGradient(height: CGFloat? = nil) -> some View {
        modifier(BottomSafeAreaGradientModifier(height: height))
    }
}
