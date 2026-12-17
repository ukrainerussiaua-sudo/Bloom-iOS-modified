//
//  ChatExportIllustration.swift
//  Bloom
//

import SwiftUI

/// The export sheet's hero: chat pills around the app's chat glyph.
struct ChatExportIllustration: View {
    private enum Layout {
        static let width: CGFloat = 260
        static let height: CGFloat = 190
        static let circle: CGFloat = 112
        static let glyph: CGFloat = 44
        static let bubble = CGSize(width: 52, height: 40)
        static let lineHeight: CGFloat = 4
    }

    var body: some View {
        ZStack {
            pill(width: 46, height: 16, color: Theme.colors.pressable)
                .offset(x: 74, y: 74)
            pill(width: 84, height: 20, color: Theme.colors.pressable)
                .offset(x: -88, y: 72)
            bubble(color: Theme.colors.pressable)
                .offset(x: 96, y: 18)
            bubble(color: Theme.colors.blue)
                .offset(x: -98, y: 16)
            pill(width: 58, height: 20, color: Theme.colors.blue)
                .offset(x: 82, y: -56)
            pill(width: 44, height: 18, color: Theme.colors.pressable)
                .offset(x: -100, y: -58)
            Circle()
                .fill(Theme.colors.background)
                .frame(width: Layout.circle, height: Layout.circle)
                .overlay {
                    Image("chat.bubbles")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: Layout.glyph, height: Layout.glyph)
                        .foregroundStyle(Theme.colors.text)
                }
        }
        .frame(width: Layout.width, height: Layout.height)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private func pill(width: CGFloat, height: CGFloat, color: Color) -> some View {
        Capsule()
            .fill(color)
            .frame(width: width, height: height)
    }

    private func bubble(color: Color) -> some View {
        RoundedRectangle(cornerRadius: Theme.radius.xs)
            .fill(color)
            .frame(width: Layout.bubble.width, height: Layout.bubble.height)
            .overlay(alignment: .leading) {
                VStack(alignment: .leading, spacing: Theme.spacing.xs) {
                    line(width: 22)
                    line(width: 14)
                }
                .padding(.leading, Theme.spacing.sm)
            }
    }

    private func line(width: CGFloat) -> some View {
        Capsule()
            .fill(Theme.colors.whiteSecondary)
            .frame(width: width, height: Layout.lineHeight)
    }
}

#if DEBUG
    #Preview {
        ChatExportIllustration()
            .padding(Theme.spacing.xxxl)
            .background(Theme.colors.secondaryBackground)
    }
#endif
