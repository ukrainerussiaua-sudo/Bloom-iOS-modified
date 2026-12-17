//
//  ProfileSkeleton.swift
//  Bloom
//

import SkulletX
import SwiftUI

/// Loading stand-in for the profile: the same header and card stack the real screen shows.
struct ProfileSkeleton: View {
    let isMe: Bool

    private static let style = SkeletonStyle.bloom(radius: Theme.radius.full)

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.spacing.xxl) {
                header
                detailsCard
                linksCard
                if isMe {
                    accountCard
                    accountCard
                }
            }
            .padding(.horizontal, Theme.spacing.lg)
            .padding(.bottom, Theme.spacing.xxxl)
        }
        .scrollIndicators(.hidden)
        .bloomScrollEdgeHidden()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var header: some View {
        VStack(spacing: Theme.spacing.xxl) {
            VStack(spacing: Theme.spacing.lg) {
                SkeletonBar(
                    width: Theme.profileHeader.avatarSize,
                    height: Theme.profileHeader.avatarSize,
                    style: Self.style,
                    isCircular: true
                )

                VStack(spacing: Theme.spacing.micro) {
                    SkeletonBar(
                        width: 150,
                        height: Theme.profileHeader.nameFontSize,
                        style: Self.style
                    )
                    SkeletonBar(width: 190, height: 16, style: Self.style)
                }
            }

            if !isMe {
                actions
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var actions: some View {
        HStack(spacing: 0) {
            ForEach(0 ..< 3, id: \.self) { _ in
                VStack(spacing: Theme.spacing.micro) {
                    SkeletonBar(
                        width: Theme.profileHeader.actionSize,
                        height: Theme.profileHeader.actionSize,
                        style: Self.style,
                        isCircular: true
                    )
                    SkeletonBar(width: 44, height: 14, style: Self.style)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            detailRow
            divider
            detailRow
        }
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: Self.style.base), in: sectionShape)
    }

    private var detailRow: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.micro) {
            SkeletonBar(width: 70, height: 14, style: Self.style)
            SkeletonBar(height: 17, style: Self.style)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Theme.spacing.md)
        .padding(.horizontal, Theme.spacing.lg)
    }

    private var linksCard: some View {
        VStack(spacing: 0) {
            linkRow
            divider
            linkRow
        }
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: Self.style.base), in: sectionShape)
    }

    private var linkRow: some View {
        HStack(spacing: 0) {
            SkeletonBar(width: 100, height: 17, style: Self.style)
            Spacer(minLength: Theme.spacing.md)
            SkeletonBar(width: 80, height: 17, style: Self.style)
        }
        .padding(.vertical, Theme.spacing.md)
        .padding(.horizontal, Theme.spacing.lg)
        .frame(minHeight: 52)
    }

    private var accountCard: some View {
        HStack(spacing: 0) {
            SkeletonBar(width: 100, height: 17, style: Self.style)
            Spacer(minLength: Theme.spacing.md)
        }
        .padding(.vertical, Theme.spacing.md)
        .padding(.horizontal, Theme.spacing.lg)
        .frame(minHeight: 52)
        .background(Color(uiColor: Self.style.base), in: sectionShape)
    }

    private var divider: some View {
        Rectangle()
            .fill(Theme.colors.border)
            .frame(height: 1)
    }

    private var sectionShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.radius.xl, style: .continuous)
    }
}

#Preview {
    ProfileSkeleton(isMe: false)
}
