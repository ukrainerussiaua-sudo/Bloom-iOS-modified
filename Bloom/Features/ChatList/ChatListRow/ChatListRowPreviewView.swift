//
//  ChatListRowPreviewView.swift
//  Bloom
//

import BlurSwiftUI
import BlurUIKit
import SkulletX
import SwiftUI

/// Uses the active chat's store when it matches, otherwise an isolated store for the preview.
struct ChatPreviewView: View {
    let chat: ChatResponse
    let store: MessagesStore
    let width: CGFloat
    let isTyping: Bool

    private var name: String {
        chat.recipient?.displayName ?? chat.recipient?.username ?? chat.title ?? "Chat"
    }

    private var avatarID: String {
        chat.recipient?.id ?? String(chat.id)
    }

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(store.data, id: \.renderID) { item in
                        ChatRowView(item: item, isSeen: item.id > 0 && item.id <= store.lastSeenId)
                            .padding(.horizontal, Theme.spacing.lg)
                    }
                }
                .padding(.top, 68)
                .padding(.bottom, Theme.spacing.lg)
            }
            .defaultScrollAnchor(.bottom)
            .scrollIndicators(.hidden)
            .bloomScrollEdgeHidden()
            .allowsHitTesting(false)
            // Same reveal as the chat screen, and only until the first messages land, so a store
            // that was already loaded never gets a skeleton on top of its rows.
            .skulletReveal(isLoading: store.data.isEmpty && store.isLoading) {
                ChatMessagesSkeleton()
                    .padding(.bottom, Theme.spacing.lg)
            }
            .overlay {
                if store.loadFailed {
                    Text("Couldn't load messages")
                } else if store.data.isEmpty, !store.isLoading {
                    Text("No messages yet")
                }
            }

            header
        }
        .frame(width: width, height: 480)
        .background(Theme.colors.background)
        .task {
            guard store.data.isEmpty, !store.isLoading else { return }
            await store.loadPreview()
        }
    }

    private var header: some View {
        ZStack(alignment: .top) {
            VariableBlurView(height: 76, color: Theme.colors.background)

            HStack(spacing: Theme.spacing.md) {
                AvatarView(size: .md, id: avatarID, name: name)

                VStack(alignment: .leading, spacing: Theme.spacing.xs) {
                    Text(name)
                        .font(.system(.headline, design: .rounded, weight: .semibold))
                        .foregroundStyle(Theme.colors.text)
                        .lineLimit(1)

                    ChatPresenceText(
                        isOnline: chat.online,
                        isTyping: isTyping,
                        lastSeenAt: chat.lastSeenAt
                    )
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.spacing.lg)
            .padding(.top, Theme.spacing.md)
            .padding(.bottom, Theme.spacing.md)
        }
    }
}
