//
//  ChatListView.swift
//  Bloom
//
//  Created by Аскольд on 10.08.2026.
//

import SkulletX
import SwiftUI

struct ChatListView: View {
    @Environment(Router.self) private var router
    @Environment(BloomManager.self) private var bloomManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var searchText = ""
    @State private var bottomInset: CGFloat = 0
    @State private var topInset: CGFloat = 0
    @State private var scrollOffset: CGFloat = 0
    @State private var headerBlockBottom: CGFloat = 0
    @State private var lastPinnedRowBottom: CGFloat = 0
    @State private var pinTint: CGFloat = 0
    @State private var previewWidth: CGFloat = 320

    private var searchQuery: String {
        searchText.trim()
    }

    /// The pinned block is the leading run of the list, so its last row is the lowest pinned chat.
    private var lastPinnedID: Int? {
        bloomManager.conversations.last { $0.isPinned }?.id
    }

    /// The pinned run in list order: changes only when a chat is pinned or unpinned.
    private var pinnedSignature: [Int] {
        bloomManager.conversations.filter(\.isPinned).map(\.id)
    }

    private var pinnedCount: Int {
        bloomManager.conversations.count { $0.isPinned }
    }

    /// How much of the pinned block still shows under the header, 0...1.
    private var headerProgress: CGFloat {
        guard pinnedCount > 0, topInset > 0 else { return 0 }
        return min(max(max(headerBlockBottom, lastPinnedRowBottom) / topInset, 0), 1)
    }

    private var visibleChats: [ChatResponse] {
        let query = searchQuery.lowercased()
        guard !query.isEmpty else { return bloomManager.conversations }

        return bloomManager.conversations.filter { chat in
            let name = chat.recipient?.displayName ?? chat.recipient?.username ?? chat.title ?? ""
            return name.lowercased().contains(query)
        }
    }

    var body: some View {
        @Bindable var bloomManager = bloomManager

        // The search field host must live outside `content`: swapping its branches would tear the
        // representable down, and dismantling it removes the search controller mid-typing.
        ZStack {
            content
                .skulletReveal(isLoading: !bloomManager.hasLoadedChats) {
                    ChatListSkeleton()
                }
                // The sweep mask must reach under the tab bar, so the pane ignores that inset and
                // the list puts it back as a content margin.
                .ignoresSafeArea(.container, edges: .bottom)
            ChatSearchField(text: $searchText)
                .frame(width: 0, height: 0)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ChatListToolbar()
        }
        .topVariableBlur(fill: pinnedCount > 0 ? max(0, -scrollOffset) : 0, tintProgress: headerProgress * pinTint)
        .task {
            #if DEBUG
                // Probes: open a mock screen so it can be screenshotted on the device.
                if ProcessInfo.processInfo.arguments.contains("-OpenMockChat") {
                    try? await Task.sleep(for: .milliseconds(800))
                    router.push(.chat(id: 1000))
                }
                if ProcessInfo.processInfo.arguments.contains("-OpenMockProfile") {
                    router.push(.profile(id: "user_1"))
                }
                if ProcessInfo.processInfo.arguments.contains("-OpenMockFingerprint") {
                    try? await Task.sleep(for: .milliseconds(800))
                    router.push(.fingerprint(userID: "user_1"))
                }
                if ProcessInfo.processInfo.arguments.contains("-OpenMockForward") {
                    try? await Task.sleep(for: .milliseconds(800))
                    router.push(.chat(id: 1000))
                    try? await Task.sleep(for: .milliseconds(1200))
                    let id = bloomManager.activeMessagesStore?.data.last?.id ?? 0
                    router.presentModal(.forward(messageID: id))
                }
            #endif
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: {
            bottomInset = $0
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: {
            topInset = $0
        }
        .onChange(of: pinnedCount > 0, initial: true) { _, pinned in
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.22)) {
                pinTint = pinned ? 1 : 0
            }
        }
        .alert("Pin limit", isPresented: $bloomManager.isPinLimitReached) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can pin up to 10 chats.")
        }
    }

    @ViewBuilder
    private var content: some View {
        if !searchQuery.isEmpty {
            ChatSearchResultsView(query: searchQuery, chats: visibleChats, bottomInset: bottomInset)
        } else if !visibleChats.isEmpty {
            chats
        } else if bloomManager.hasLoadedChats {
            emptyState
        } else {
            Color.clear
        }
    }

    private var chats: some View {
        List {
            headerBlock
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)

            ForEach(visibleChats, id: \.id) { chat in
                ChatsListRowView(chat: chat, previewWidth: previewWidth)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { bottom in
                        guard chat.id == lastPinnedID else { return }
                        lastPinnedRowBottom = bottom
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowSeparatorTint(
                        chat.isPinned ? Theme.colors.secondaryBackground : Theme.colors.background
                    )
                    .accessibilityIdentifier("chatRow_\(chat.id)")
            }
        }
        .listStyle(.plain)
        // Rows glide to their new slot only for pin changes; a plain reorder stays instant.
        .animation(reduceMotion ? nil : .smooth, value: pinnedSignature)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { previewWidth = $0 }
        // The tint rides in the scroll content, so the list has to start at the top of the screen
        // and the block stands in for the inset the toolbar would otherwise reserve.
        .contentMargins(.top, 0, for: .scrollContent)
        .contentMargins(.top, topInset, for: .scrollIndicators)
        .contentMargins(.bottom, bottomInset, for: .scrollIndicators)
        .contentMargins(.bottom, bottomInset, for: .scrollContent)
        .ignoresSafeArea(.container, edges: .top)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, offset in
            scrollOffset = offset
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .bloomScrollEdgeHidden()
    }

    /// The tinted band is a row, not a header overlay: it scrolls away with the chats.
    private var headerBlock: some View {
        Theme.colors.secondaryBackground
            .opacity(pinTint)
            .frame(height: topInset)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: {
                headerBlockBottom = $0
            }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            VStack(spacing: Theme.spacing.md) {
                Text("🥲")
                    .font(.system(size: 64))

                Text("No chats here yet.")
                    .font(.system(.title2, design: .rounded, weight: .bold))
            }
        } description: {
            Text("Start a chat: tap the button below → add or select a friend.")
        } actions: {
            Button("Start a new chat") {
                router.presentModal(.newMessage)
            }
            .bloomProminentButtonStyle()
            .tint(Theme.colors.primary)
        }
    }
}
