//
//  View+GlassCompat.swift
//  Bloom
//
//  Liquid Glass on iOS 26, material fallback on iOS 18+.
//

import SwiftUI
import UIKit

/// Stand-in for `Glass` that also exists on iOS 18.
struct BloomGlass {
    var isClear = false
    var tintColor: Color?
    var isInteractive = false

    static let regular = BloomGlass()
    static let clear = BloomGlass(isClear: true)

    func tint(_ color: Color?) -> BloomGlass {
        var copy = self
        copy.tintColor = color
        return copy
    }

    func interactive() -> BloomGlass {
        var copy = self
        copy.isInteractive = true
        return copy
    }

    @available(iOS 26.0, *)
    var native: Glass {
        var glass: Glass = isClear ? .clear : .regular
        if let tintColor { glass = glass.tint(tintColor) }
        if isInteractive { glass = glass.interactive() }
        return glass
    }
}

private struct GlassFallback<S: Shape>: ViewModifier {
    let glass: BloomGlass
    let shape: S

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(glass.isClear ? Material.ultraThinMaterial : Material.regularMaterial)
                    if let tint = glass.tintColor {
                        shape.fill(tint)
                    }
                }
            }
            .overlay { shape.stroke(Color.primary.opacity(0.08), lineWidth: 0.5) }
    }
}

extension View {
    @ViewBuilder
    func bloomGlass<S: Shape>(_ glass: BloomGlass = .regular, in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(glass.native, in: shape)
        } else {
            modifier(GlassFallback(glass: glass, shape: shape))
        }
    }

    func bloomGlass(_ glass: BloomGlass = .regular) -> some View {
        bloomGlass(glass, in: Capsule())
    }

    @ViewBuilder
    func bloomGlassID(_ id: some Hashable & Sendable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 26.0, *) {
            glassEffectID(id, in: namespace)
        } else {
            self
        }
    }

    /// Morphs the glass into place on iOS 26; plain fade on older systems.
    @ViewBuilder
    func bloomGlassTransition(reduceMotion: Bool) -> some View {
        if #available(iOS 26.0, *) {
            glassEffectTransition(reduceMotion ? .identity : .matchedGeometry)
        } else {
            self
        }
    }

    @ViewBuilder
    func bloomScrollEdgeHidden() -> some View {
        if #available(iOS 26.0, *) {
            scrollEdgeEffectHidden(true, for: .all)
        } else {
            self
        }
    }

    @ViewBuilder
    func bloomProminentButtonStyle() -> some View {
        if #available(iOS 26.0, *) {
            buttonStyle(.glassProminent)
        } else {
            buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
        }
    }
}

/// `GlassEffectContainer` on iOS 26, a transparent pass-through before that.
struct BloomGlassContainer<Content: View>: View {
    private let spacing: CGFloat?
    private let content: Content

    init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}

extension UIVisualEffect {
    /// `UIGlassEffect` on iOS 26, a system blur before that.
    static func bloomGlass(clear: Bool) -> UIVisualEffect {
        if #available(iOS 26.0, *) {
            return UIGlassEffect(style: clear ? .clear : .regular)
        }
        return UIBlurEffect(style: clear ? .systemUltraThinMaterial : .systemThinMaterial)
    }
}
