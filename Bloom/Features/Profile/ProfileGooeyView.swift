//
//  ProfileGooeyView.swift
//  Bloom
//

import SwiftUI

/// The avatar melts into the cutout: the shader draws a black drop, and the blurred avatar fills it,
/// fading into the black edge so the drop keeps its colour and the neck instead of turning orange.
struct ProfileGooeyView: View {
    let frame: CGSize
    let avatarCenter: CGPoint
    let avatarRadius: CGFloat
    let avatarSize: CGFloat
    let avatarID: String
    let avatarName: String
    let imageBlur: CGFloat
    let islandCenter: CGPoint
    let islandSize: CGSize
    let mergeProgress: CGFloat

    var body: some View {
        if mergeProgress <= 0 {
            // Nothing to melt yet: skip the Metal shader and draw the plain avatar.
            ZStack {
                AvatarView(size: .xxl, id: avatarID, name: avatarName, fills: true)
                    .frame(width: avatarSize, height: avatarSize)
                    .clipShape(Circle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityIdentifier("profileAvatar")
                    .position(avatarCenter)
            }
            .frame(width: frame.width, height: frame.height)
        } else {
            merged
        }
    }

    private var merged: some View {
        ZStack {
            silhouette

            AvatarView(size: .xxl, id: avatarID, name: avatarName, fills: true)
                .frame(width: avatarSize, height: avatarSize)
                .overlay { topFade }
                .mask(avatarFade)
                .scaleEffect(imageScale)
                .blur(radius: imageBlur)
                .opacity(1 - 0.5 * Double(mergeProgress))
                .accessibilityElement(children: .ignore)
                .accessibilityIdentifier("profileAvatar")
                .position(avatarCenter)
                .mask(silhouette)
        }
        .frame(width: frame.width, height: frame.height)
        .mask(topClip)
    }

    /// Cuts the black rectangle and everything above it, so the drop flies into nowhere.
    /// The 2 pt fade keeps the cut edge from showing as a line.
    private var topClip: some View {
        let height = max(frame.height, 1)
        let clip = (islandCenter.y + islandSize.height / 2) / height
        let fade = 2 / height
        return LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .clear, location: max(0, clip - fade)),
                .init(color: .black, location: min(1, clip)),
                .init(color: .black, location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var imageScale: CGFloat {
        avatarRadius / (avatarSize / 2)
    }

    /// The avatar fills the drop, then its outer edge fades into the black silhouette as it melts.
    private var avatarFade: some View {
        RadialGradient(
            stops: [
                .init(color: .black, location: 0),
                .init(color: .black, location: 1 - 0.4 * mergeProgress),
                .init(color: .clear, location: 1),
            ],
            center: .center,
            startRadius: 0,
            endRadius: avatarSize / 2
        )
    }

    /// The top of the avatar darkens into the bridge instead of meeting it with a hard colour edge.
    private var topFade: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.8 * Double(mergeProgress)), location: 0),
                .init(color: .clear, location: 0.4),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var silhouette: some View {
        Rectangle()
            .colorEffect(
                ShaderLibrary.profileGooey(
                    .float2(Float(avatarCenter.x), Float(avatarCenter.y)),
                    .float(Float(avatarRadius)),
                    .float2(Float(islandCenter.x), Float(islandCenter.y)),
                    .float2(Float(islandSize.width / 2), Float(islandSize.height / 2)),
                    .float(Theme.profileHeader.gooeyness * Float(min(1, mergeProgress / 0.2))),
                    .float(0.5)
                )
            )
    }
}
