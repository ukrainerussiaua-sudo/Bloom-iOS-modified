//
//  SkeletonStyle+Bloom.swift
//  Bloom
//

import SkulletX
import SwiftUI
import UIKit

extension SkeletonStyle {
    /// A translucent white or black so the same skeleton reads on every background.
    static func bloom(radius: CGFloat) -> SkeletonStyle {
        var style = SkeletonStyle()
        style.base = .dynamic(lightHex: "0000001a", darkHex: "ffffff1a")
        style.highlight = .dynamic(lightHex: "ffffffb3", darkHex: "ffffff1a")
        style.radius = radius
        return style
    }
}
