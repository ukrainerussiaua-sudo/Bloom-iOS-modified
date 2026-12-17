//
//  Theme.swift
//  Bloom
//
//  Created by Аскольд on 11.08.2026.
//

import SwiftUI
import UIKit

enum Theme {
    enum spacing {
        static let xxs: CGFloat = 2
        static let micro: CGFloat = 6
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 28
        static let modal: CGFloat = 40
    }

    enum radius {
        static let xxs: CGFloat = 8
        static let xs: CGFloat = 12
        static let sm: CGFloat = 16
        static let md: CGFloat = 20
        static let lg: CGFloat = 24
        static let xl: CGFloat = 28
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 42
        static let composer: CGFloat = 22
        static let full: CGFloat = 999
    }

    enum borderWidth {
        static let md: CGFloat = 0.85
    }

    /// Every toolbar title except the chat list (see AGENTS.md, "Toolbar titles").
    enum toolbarTitle {
        static let fontSize: CGFloat = 17
        static let fontWeight: Font.Weight = .semibold
        /// Half of the 44 pt navigation bar: the line the toolbar items sit on.
        static let barCenter: CGFloat = 22
    }

    /// The chat list is the only screen with an 18 pt bold title and a leading icon.
    enum chatListTitle {
        static let fontSize: CGFloat = 18
        static let iconSize: CGFloat = 23
        static let spacing: CGFloat = 6
    }

    /// The profile header: the avatar and how far it slides under the navigation bar.
    enum profileHeader {
        static let avatarSize: CGFloat = 120
        /// The avatar slides this far under the navigation bar at rest.
        static let avatarOverlap: CGFloat = 30
        static let actionSize: CGFloat = 52
        static let actionIconSize: CGFloat = 32
        /// The collapsed cutout, 1:1 with the React Native app: 95 pt wide, a plain rectangle,
        /// 32 pt tall on the island phones and 34 pt on the notch ones.
        static let islandWidth: CGFloat = 95
        static let islandHeight: CGFloat = 32
        /// The notch is wider than the island and a little lower.
        static let notchWidth: CGFloat = 95
        static let notchHeight: CGFloat = 30
        /// How far the avatar melts into the cutout: the smooth-minimum constant of the shader.
        static let gooeyness: Float = 30
        /// The name at rest; it scales to `Theme.toolbarTitle.fontSize` as it flies into the toolbar.
        static let nameFontSize: CGFloat = 26
    }

    enum colors {
        static let background = Color.dynamic(lightHex: "ffffff", darkHex: "000000")
        /// The incoming bubble fill (`secondarySystemBackground`): #F2F2F7 light, #1C1C1E dark.
        static let secondaryBackground = Color.dynamic(lightHex: "f2f2f7", darkHex: "1c1c1e")
        /// The profile backdrop: the peer bubble fill (`secondarySystemBackground`) in light, black in dark.
        static let profileBackground = Color.dynamic(lightHex: "f2f2f7", darkHex: "000000")
        /// The profile cards: white in light, the peer bubble fill in dark.
        static let profileCard = Color.dynamic(lightHex: "ffffff", darkHex: "1c1c1e")
        static let text = Color.dynamic(lightHex: "000000", darkHex: "ffffff")
        static let grayBackground = Color.dynamic(lightHex: "f1f1f4", darkHex: "000000ff")
        static let secondaryText = Color.dynamic(lightHex: "00000080", darkHex: "ffffff80")
        static let switcher = Color.dynamic(lightHex: "d7d7db", darkHex: "595959")
        static let pressable = Color.dynamic(lightHex: "d7d6dc", darkHex: "333333")
        static let sectionForeground = Color.dynamic(lightHex: "ffffff", darkHex: "1b1b1d")
        static let foreground = Color.dynamic(lightHex: "f1f1f4", darkHex: "1b1b1d")
        static let foregroundTransparent = Color.dynamic(lightHex: "0000001c", darkHex: "ffffff1c")
        static let indicator = Color.dynamic(lightHex: "0000001a", darkHex: "ffffff26")
        static let border = Color.dynamic(lightHex: "0000000d", darkHex: "ffffff17")
        static let shadow = Color.dynamic(light: Color.black.opacity(0.08), dark: Color.clear)
        static let menuBackdrop = black
        static let liftedShadow = Color.dynamic(light: Color.black.opacity(0.22), dark: Color.black.opacity(0.55))

        static let white = Color(uiColor: UIColor(hex: "ffffff"))
        static let whiteSecondary = white.opacity(0.78)
        static let black = Color(uiColor: UIColor(hex: "000000"))
        static let blue = Color(uiColor: UIColor(hex: "42A1FF"))
        static let primary = Color.accentColor
        static let accentOrange = Color(uiColor: UIColor(hex: "FFB752"))
        static let accentRed = Color(uiColor: UIColor(hex: "F44343"))
        static let accentPurple = Color(uiColor: UIColor(hex: "AF52DE"))
        static let accentGreen = Color(uiColor: UIColor(hex: "34C759"))
        static let accentCyan = Color(uiColor: UIColor(hex: "30B0C7"))
        static let accentPink = Color(uiColor: UIColor(hex: "C47FE6"))
        static let orange = Color(uiColor: UIColor(hex: "FF531B"))
        static let green = Color(uiColor: UIColor(hex: "1AFF7A"))
        static let pink = Color(uiColor: UIColor(hex: "FF1A45"))
        static let yellow = Color(uiColor: UIColor(hex: "FF901A"))
        static let cyan = Color(uiColor: UIColor(hex: "28A8E9"))
        static let purple = Color(uiColor: UIColor(hex: "A41AFF"))
        static let red = Color(uiColor: UIColor(hex: "EE362B"))
        static let gray = Color(uiColor: UIColor(hex: "8C8C8C"))

        static let whiteBackdrop = white.opacity(0.5)
        static let blackBackdrop = black.opacity(0.5)
        static let primaryBackdrop = primary.opacity(0.5)
        static let orangeBackdrop = orange.opacity(0.5)
        static let greenBackdrop = green.opacity(0.5)
        static let pinkBackdrop = pink.opacity(0.5)
        static let yellowBackdrop = yellow.opacity(0.5)
        static let cyanBackdrop = cyan.opacity(0.5)
        static let purpleBackdrop = purple.opacity(0.5)
        static let redBackdrop = red.opacity(0.5)
        static let grayBackdrop = gray.opacity(0.5)
        static let glassBackdrop = pressable.opacity(0.55)
        static let glassTint = pressable.opacity(0.3)
    }
}

private extension Color {
    static func dynamic(light: Color, dark: Color) -> Color {
        Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }

    static func dynamic(lightHex: String, darkHex: String) -> Color {
        Color(uiColor: .dynamic(lightHex: lightHex, darkHex: darkHex))
    }
}
