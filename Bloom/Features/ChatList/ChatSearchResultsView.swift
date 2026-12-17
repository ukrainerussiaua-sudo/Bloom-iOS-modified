//
//  ChatSearchResultsView.swift
//  Bloom
//

import OSLog
import SwiftUI

/// Chat list search results: matching conversations as an avatar strip, people from the
/// backend below. Shown only while the search field holds a query.
struct ChatSearchResultsView: View {
    let query: String
    let chats: [ChatResponse]
    let bottomInset: CGFloat

    @Environment(Router.self) private var router
    @Environment(BloomManager.self) private var bloomManager
    @State private var users: [User] = []
    @State private var isLoading = true

    var body: some View {
        Group {
            if chats.isEmpty, users.isEmpty {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ContentUnavailableView.search(text: query)
                }
            } else {
                results
            }
        }
        .task(id: query) {
            await searchUsers()
        }
    }

    private var results: some View {
        List {
            if !chats.isEmpty {
                header("Friends / Chats")
                chatsStrip
            }

            if !users.isEmpty {
                header("Global search")
                ForEach(users, id: \.id) { user in
                    NewMessageRowView(user: user) {
                        openChat(with: user)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .overlay(alignment: .bottom) {
                        Divider()
                            .padding(.leading, AvatarSize.md.dimension + Theme.spacing.lg)
                    }
                }
            }
        }
        .listStyle(.plain)
        .contentMargins(.bottom, bottomInset, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .bloomScrollEdgeHidden()
    }

    private func header(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.system(.subheadline, design: .rounded, weight: .semibold))
            .foregroundStyle(Theme.colors.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.spacing.lg)
            .padding(.top, Theme.spacing.lg)
            .padding(.bottom, Theme.spacing.sm)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
    }

    private var chatsStrip: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: SearchResultsLayout.itemSpacing) {
                ForEach(chats, id: \.id) { chat in
                    ChatSearchItemView(chat: chat)
                }
            }
            .padding(.horizontal, Theme.spacing.lg)
        }
        .scrollIndicators(.hidden)
        .bloomScrollEdgeHidden()
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
    }

    /// `.task(id:)` cancels the previous run on every keystroke, so the sleep debounces the query.
    private func searchUsers() async {
        users = []
        isLoading = true

        try? await Task.sleep(for: .milliseconds(SearchResultsLayout.debounceMilliseconds))
        guard !Task.isCancelled else { return }

        do {
            let found = try await bloomManager.searchUsers(query)
            users = found.filter { $0.id != bloomManager.currentUser?.id }
        } catch {
            guard !Task.isCancelled else { return }
            Logger.bloom.error("user search failed: \(error, privacy: .public)")
        }

        isLoading = false
    }

    private func openChat(with user: User) {
        Task {
            guard let chatID = await bloomManager.openChat(with: user) else { return }
            router.push(.chat(id: chatID))
        }
    }
}

private struct ChatSearchItemView: View {
    let chat: ChatResponse
    @Environment(Router.self) private var router

    private var name: String {
        chat.recipient?.displayName ?? chat.recipient?.username ?? chat.title ?? ""
    }

    var body: some View {
        Button {
            router.push(.chat(id: chat.id))
        } label: {
            VStack(spacing: Theme.spacing.micro) {
                AvatarView(
                    size: .md,
                    id: chat.recipient?.id ?? String(chat.id),
                    name: name
                )

                Text(name)
                    .font(.system(.caption, design: .rounded, weight: .medium))
                    .foregroundStyle(Theme.colors.text)
                    .lineLimit(1)
            }
            .frame(width: SearchResultsLayout.itemWidth)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityIdentifier("searchChat_\(chat.id)")
    }
}

private enum SearchResultsLayout {
    static let itemWidth: CGFloat = 72
    static let itemSpacing: CGFloat = Theme.spacing.sm
    static let debounceMilliseconds = 250
}
