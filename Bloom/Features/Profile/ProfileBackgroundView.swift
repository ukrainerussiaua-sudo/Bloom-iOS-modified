//
//  ProfileBackgroundView.swift
//  Bloom
//

import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

/// The same avatar the header shows, stretched over the whole screen and blurred, so the backdrop
/// belongs to the person instead of being a plain tint. The blur is baked once per avatar and cached,
/// so scrolling never pays for a live full-screen blur.
struct ProfileBackgroundView: View {
    let id: String
    let name: String

    @State private var blurredImage: UIImage?

    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 12
        return cache
    }()

    private nonisolated static let ciContext = CIContext()

    /// A quarter of a 3x Retina screen: crisp enough for a uniform 18 pt blur, ~55x cheaper to blur.
    private static let sourceSize = CGSize(width: 180, height: 360)

    init(id: String, name: String) {
        self.id = id
        self.name = name
        _blurredImage = State(initialValue: Self.cache.object(forKey: Self.cacheKey(id: id, name: name) as NSString))
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: avatarGradient(for: id), startPoint: .bottom, endPoint: .top)

            if let blurredImage {
                Image(uiImage: blurredImage)
                    .resizable()
                    .scaledToFill()
            }

            LinearGradient(
                colors: [
                    Theme.colors.profileBackground.opacity(0.7),
                    Theme.colors.profileBackground,
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .clipped()
        .accessibilityHidden(true)
        .task(id: cacheKey) { await bake() }
    }

    private var cacheKey: String {
        Self.cacheKey(id: id, name: name)
    }

    private static func cacheKey(id: String, name: String) -> String {
        "\(id)|\(name)"
    }

    private func bake() async {
        if let cached = Self.cache.object(forKey: cacheKey as NSString) {
            blurredImage = cached
            return
        }
        guard let source = renderSource() else { return }
        let key = cacheKey as NSString
        let task = Task.detached(priority: .userInitiated) {
            Self.blurred(source)
        }
        guard let blurred = await task.value, !Task.isCancelled else { return }
        Self.cache.setObject(blurred, forKey: key)
        blurredImage = blurred
    }

    private func renderSource() -> UIImage? {
        let renderer = ImageRenderer(
            content: AvatarView(size: .xxl, square: true, id: id, name: name, fills: true)
                .frame(width: Self.sourceSize.width, height: Self.sourceSize.height)
        )
        renderer.scale = 1
        return renderer.uiImage
    }

    /// Clamped first so the edges extend instead of darkening, cropped back so the image stays finite.
    private nonisolated static func blurred(_ image: UIImage) -> UIImage? {
        guard let input = CIImage(image: image) else { return nil }
        let filter = CIFilter.gaussianBlur()
        filter.inputImage = input.clampedToExtent()
        filter.radius = 18
        guard let output = filter.outputImage?.cropped(to: input.extent),
              let cgImage = ciContext.createCGImage(output, from: input.extent)
        else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
