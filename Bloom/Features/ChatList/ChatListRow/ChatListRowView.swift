//
//  ChatListRowView.swift
//  Bloom
//
//  Created by Аскольд on 11.08.2026.
//

import Foundation
import SwiftUI

struct ChatsListRowView: View {
    let chat: ChatResponse
    let previewWidth: CGFloat
    @Environment(BloomManager.self) private var bloomManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Layout {
        static let muteIconSize: CGFloat = 16
        static let pinIconSize: CGFloat = 17
    }

    private func formatTime(from timestamp: Int64?) -> String {
        guard let timestamp else { return "" }
        return Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
            .formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }

    /// Reuse the open chat's store so the preview shows the same messages, including pending ones.
    private var previewStore: MessagesStore {
        if let active = bloomManager.activeMessagesStore, active.chatID == chat.id {
            return active
        }
        return bloomManager.makeMessagesStore(chatID: chat.id)
    }

    /// The last own message that has not been confirmed by the backend yet.
    private var pendingLastMessage: MessageItem? {
        guard let store = bloomManager.activeMessagesStore, store.chatID == chat.id,
              let last = store.data.last, last.id < 0, last.me
        else {
            return nil
        }
        return last
    }

    private var lastMessageReceipt: ChatListRowAccessory.Receipt? {
        if pendingLastMessage != nil {
            return .sending
        }
        let currentUserID = bloomManager.currentUser?.id ?? chat.me?.id ?? ""
        guard let last = chat.lastMessage, last.authorId == currentUserID else { return nil }
        return last.seen == nil ? .sent : .read
    }

    private var muteTitle: LocalizedStringKey {
        chat.isMuted ? "Unmute" : "Mute"
    }

    private var pinTitle: LocalizedStringKey {
        chat.isPinned ? "Unpin" : "Pin"
    }

    var body: some View {
        let recipientName = chat.recipient?.displayName ?? chat.recipient?.username ?? String(localized: "Unknown")
        let isTyping = bloomManager.isTyping(chatID: chat.id)
        let lastMsgText = pendingLastMessage?.content ?? chat.lastMessage?.content
            ?? String(localized: "No messages")
        let timeText = formatTime(from: chat.lastMessage?.timestamp)

        HStack(alignment: .top, spacing: 0) {
            AvatarView(
                size: .lg,
                id: chat.recipient?.id ?? String(chat.id),
                name: recipientName
            )
            .padding(.trailing, Theme.spacing.lg)
            .padding(.vertical, Theme.spacing.md)

            VStack(alignment: .center, spacing: Theme.spacing.sm - 2) {
                HStack(alignment: .firstTextBaseline, spacing: Theme.spacing.xs) {
                    Text(recipientName)
                        .font(.system(.headline, design: .rounded, weight: .semibold))
                        .foregroundStyle(Theme.colors.text)
                        .lineLimit(1)

                    Spacer(minLength: Theme.spacing.xs)

                    HStack(alignment: .center, spacing: Theme.spacing.micro) {
                        if chat.isMuted {
                            Image("bell.slashed")
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: Layout.muteIconSize, height: Layout.muteIconSize)
                                .foregroundStyle(Theme.colors.secondaryText)
                                .accessibilityLabel(Text("Muted"))
                        }

                        Text(timeText)
                            .font(.system(.footnote, design: .rounded, weight: .medium))
                            .foregroundStyle(Theme.colors.secondaryText)
                    }
                }

                HStack(alignment: .top, spacing: Theme.spacing.xs) {
                    Group {
                        if isTyping {
                            HStack(spacing: Theme.spacing.micro) {
                                Text("typing")
                                ChatListTypingDots()
                            }
                            .transition(.opacity)
                        } else {
                            Text(lastMsgText)
                                .lineLimit(2)
                                .transition(.opacity)
                        }
                    }
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .foregroundStyle(Theme.colors.secondaryText)
                    .multilineTextAlignment(.leading)
                    .animation(.smooth(duration: 0.2), value: isTyping)

                    Spacer(minLength: Theme.spacing.xs)

                    HStack(alignment: .center, spacing: Theme.spacing.xs - 1) {
                        ChatListRowAccessory(unreadCount: chat.unreadCount, receipt: lastMessageReceipt)

                        if chat.isPinned, chat.unreadCount == 0 {
                            Image("star")
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: Layout.pinIconSize, height: Layout.pinIconSize)
                                .foregroundStyle(Theme.colors.secondaryText)
                                .accessibilityLabel(Text("Pinned"))
                        }
                    }
                }
            }
            .padding(.top, Theme.spacing.md)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.spacing.lg)
        .background {
            if chat.isPinned {
                Theme.colors.secondaryBackground
            }
        }
        .contentShape(.rect)
        .background {
            NavigationLink(value: Route.chat(id: chat.id)) {
                EmptyView()
            }
            .opacity(0)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                Task { await bloomManager.setChatPinned(chatID: chat.id, isPinned: !chat.isPinned) }
            } label: {
                Label {
                    Text(pinTitle)
                } icon: {
                    Image(chat.isPinned ? "star.slashed" : "star")
                        .renderingMode(.template)
                }
            }

            Button {
                Task { await bloomManager.setChatMuted(chatID: chat.id, isMuted: !chat.isMuted) }
            } label: {
                Label {
                    Text(muteTitle)
                } icon: {
                    Image(chat.isMuted ? "bell.slashed" : "bell")
                        .renderingMode(.template)
                }
            }

            // Divider()
            //
            // Button(role: .destructive) {} label: {
            //     Label("Delete chat", systemImage: "trash.fill")
            // }
            // .tint(Theme.colors.red)
        } preview: {
            ChatPreviewView(
                chat: chat,
                store: previewStore,
                width: previewWidth,
                isTyping: isTyping
            )
        }
        .tint(Theme.colors.text)
        .animation(reduceMotion ? nil : .smooth, value: chat.isPinned)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                // Out of the swipe's transaction and after it collapses: a reorder inside it kills the list animation.
                let isPinned = !chat.isPinned
                let id = chat.id
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    Task { await bloomManager.setChatPinned(chatID: id, isPinned: isPinned) }
                }
            } label: {
                Label {
                    Text(pinTitle)
                } icon: {
                    Image(chat.isPinned ? "star.slashed" : "star")
                        .renderingMode(.template)
                }
            }
            .tint(Theme.colors.primary)

            Button {
                let isMuted = !chat.isMuted
                let id = chat.id
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    Task { await bloomManager.setChatMuted(chatID: id, isMuted: isMuted) }
                }
            } label: {
                Label {
                    Text(muteTitle)
                } icon: {
                    Image(chat.isMuted ? "bell.slashed" : "bell")
                        .renderingMode(.template)
                }
            }
            .tint(Theme.colors.switcher)
        }
    }
}
