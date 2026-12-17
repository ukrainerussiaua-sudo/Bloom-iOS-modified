//
//  SettingsIconBadge.swift
//  Bloom
//

import SwiftUI

/// A 30 pt tile with a soft gradient and a darker icon, mirroring `WelcomeFeatureTile`.
struct SettingsIconBadge: View {
    let icon: String
    let tint: SettingsTint
    var fullColorIcon = false

    var body: some View {
        RoundedRectangle(cornerRadius: SettingsLayout.badgeRadius, style: .continuous)
            .fill(tint.gradient)
            .overlay {
                if fullColorIcon {
                    Image(icon)
                        .resizable()
                        .scaledToFill()
                        .frame(width: SettingsLayout.badgeSize, height: SettingsLayout.badgeSize)
                        .clipShape(RoundedRectangle(cornerRadius: SettingsLayout.badgeRadius, style: .continuous))
                } else {
                    templateIcon
                }
            }
            .frame(width: SettingsLayout.badgeSize, height: SettingsLayout.badgeSize)
            .accessibilityHidden(true)
    }

    private var templateIcon: some View {
        Image(icon)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: SettingsLayout.badgeIconSize, height: SettingsLayout.badgeIconSize)
            .foregroundStyle(tint.iconColor)
            .shadow(
                color: Theme.colors.white.opacity(SettingsLayout.iconHighlightOpacity),
                radius: SettingsLayout.iconHighlightRadius,
                y: 1
            )
            .shadow(
                color: Theme.colors.black.opacity(SettingsLayout.iconShadeOpacity),
                radius: SettingsLayout.iconShadeRadius,
                y: SettingsLayout.iconShadeOffset
            )
    }
}
