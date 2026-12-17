//
//  ChatViewToolbar.swift
//  Bloom
//
//  Created by Аскольд on 12.08.2026.
//

import Foundation
import SwiftUI

struct ChatViewToolbar: ToolbarContent {
    let chat: ChatResponse?
    let chatID: Int
    let idealWidth: CGFloat
    let threadOpen: Bool
    let onThreadClose: () -> Void
    let onExport: (Int) -> Void
    let onAvatarFrame: (CGRect) -> Void

    private var principalUser: some View {
        ChatViewToolbarUser(chat: chat, onAvatarFrame: onAvatarFrame)
            .frame(minWidth: 0, idealWidth: idealWidth, maxWidth: .infinity, alignment: .leading)
    }

    @ToolbarContentBuilder
    var body: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .principal) { principalUser }
                .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .principal) { principalUser }
        }

        ToolbarItem(placement: .topBarTrailing) {
            Group {
                if threadOpen {
                    Button(action: onThreadClose) {
                        Image("x.mark")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 28, height: 28)
                    }
                    .tint(Theme.colors.text)
                    .accessibilityLabel("Close")
                    .accessibilityIdentifier("chatOptionsButton")
                } else {
                    Menu {
                        Button {
                            onExport(chatID)
                        } label: {
                            Label("Export chat", image: "chat.bubble.badge.arrow")
                        }
                        .disabled(chatID < 0)
                    } label: {
                        Image("dots.row")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 28, height: 28)
                    }
                    .tint(Theme.colors.text)
                    .accessibilityLabel("Chat options")
                    .accessibilityIdentifier("chatOptionsButton")
                }
            }
            .animation(.smooth, value: threadOpen)
        }
    }
}

struct ChatViewToolbarUser: View {
    let chat: ChatResponse?
    let onAvatarFrame: (CGRect) -> Void

    @Environment(BloomManager.self) private var bloomManager
    @Environment(KeyboardTracker.self) private var keyboard
    @Environment(Router.self) private var router

    private var name: String {
        chat?.title ?? chat?.recipient?.displayName ?? chat?.recipient?.username ?? String(localized: "Chat")
    }

    private var avatarID: String {
        chat?.recipient?.id ?? String(chat?.id ?? 0)
    }

    var body: some View {
        Button {
            keyboard.dismiss()
            router.push(.profile(id: avatarID))
        } label: {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Chat profile: \(name)")
        .accessibilityIdentifier("chatProfileButton")
    }

    private var content: some View {
        HStack(spacing: Theme.spacing.md) {
            AvatarView(
                size: .md,
                id: avatarID,
                name: name
            )
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                onAvatarFrame(frame)
            }

            VStack(alignment: .leading, spacing: Theme.spacing.xs) {
                Text(name)
                    .font(.system(.headline, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.colors.text)
                    .lineLimit(1)

                ChatPresenceText(
                    isOnline: chat?.online ?? false,
                    isTyping: bloomManager.isTyping(chatID: chat?.id ?? 0),
                    lastSeenAt: chat?.lastSeenAt
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The zoom's source for the profile transition. A `matchedTransitionSource` inside a toolbar item
/// resolves against the bar's own space, so the real avatar reports its global frame and this
/// invisible copy sits exactly over it in the screen's space.
struct ChatAvatarZoomAnchor: View {
    let avatarID: String
    let avatarFrame: CGRect
    let profileZoom: Namespace.ID

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            Color.clear
                .frame(width: avatarFrame.width, height: avatarFrame.height)
                .clipShape(Circle())
                .offset(x: avatarFrame.minX - origin.x, y: avatarFrame.minY - origin.y)
                .matchedTransitionSource(id: avatarID, in: profileZoom) {
                    $0.background(.clear)
                        .clipShape(RoundedRectangle(cornerRadius: avatarFrame.width / 2))
                }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
