//
//  Color+HSL.swift
//  Bloom
//

import SwiftUI
import UIKit

extension Color {
    /// Reduces HSL saturation while keeping hue, lightness and alpha.
    func desaturatedHSL(by amount: Double) -> Color {
        guard let components = hslComponents else { return self }
        return Self.hsl(
            hue: components.hue,
            saturation: max(0, components.saturation * (1 - amount)),
            lightness: components.lightness,
            alpha: components.alpha
        )
    }

    private var hslComponents: HSLComponents? {
        let color = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }
        return Self.hslComponents(red: red, green: green, blue: blue, alpha: alpha)
    }

    private static func hslComponents(
        red: CGFloat,
        green: CGFloat,
        blue: CGFloat,
        alpha: CGFloat
    ) -> HSLComponents {
        let high = max(red, green, blue)
        let low = min(red, green, blue)
        let lightness = (high + low) / 2
        let delta = high - low
        guard delta > 0 else {
            return HSLComponents(hue: 0, saturation: 0, lightness: lightness, alpha: alpha)
        }
        let saturation = lightness > 0.5
            ? delta / (2 - high - low)
            : delta / (high + low)
        let hue: CGFloat
        if high == red {
            hue = (green - blue) / delta + (green < blue ? 6 : 0)
        } else if high == green {
            hue = (blue - red) / delta + 2
        } else {
            hue = (red - green) / delta + 4
        }
        return HSLComponents(hue: hue / 6, saturation: saturation, lightness: lightness, alpha: alpha)
    }

    private static func hsl(
        hue: CGFloat,
        saturation: CGFloat,
        lightness: CGFloat,
        alpha: CGFloat
    ) -> Color {
        let high = lightness < 0.5
            ? lightness * (1 + saturation)
            : lightness + saturation - lightness * saturation
        let low = 2 * lightness - high
        return Color(
            red: Double(channel(hue + 1.0 / 3.0, high: high, low: low)),
            green: Double(channel(hue, high: high, low: low)),
            blue: Double(channel(hue - 1.0 / 3.0, high: high, low: low)),
            opacity: Double(alpha)
        )
    }

    private static func channel(_ value: CGFloat, high: CGFloat, low: CGFloat) -> CGFloat {
        var value = value
        if value < 0 {
            value += 1
        }
        if value > 1 {
            value -= 1
        }
        if value < 1.0 / 6.0 {
            return low + (high - low) * 6 * value
        }
        if value < 0.5 {
            return high
        }
        if value < 2.0 / 3.0 {
            return low + (high - low) * (2.0 / 3.0 - value) * 6
        }
        return low
    }
}

private struct HSLComponents {
    let hue: CGFloat
    let saturation: CGFloat
    let lightness: CGFloat
    let alpha: CGFloat
}
