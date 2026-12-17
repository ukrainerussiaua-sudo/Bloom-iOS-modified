//
//  ChatView.swift
//  Bloom
//

import SwiftUI

struct ChatView: View {
    let chatId: Int
    let profileZoom: Namespace.ID

    @Environment(BloomManager.self) private var bloomManager
    @Environment(NetworkMonitor.self) private var networkMonitor
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var store: MessagesStore?
    @State private var keyboard = KeyboardTracker()
    @State private var contextMenu = ChatContextMenuModel()
    @State private var thread = ChatThreadModel()
    @State private var toolbarIdealWidth: CGFloat = 0
    @State private var topInset: CGFloat = 0
    @State private var composerHeight: CGFloat = 0
    @State private var avatarFrame: CGRect = .zero
    @State private var scroll = ChatScrollModel()
    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue

    private var chat: ChatResponse? {
        bloomManager.conversations.first { $0.id == (store?.chatID ?? chatId) } ?? store?.chat
    }

    private var avatarID: String {
        chat?.recipient?.id ?? String(chat?.id ?? 0)
    }

    private var threadOpen: Bool {
        thread.parentID != nil
    }

    private var accent: AppAccent {
        AppAccent(rawValue: accentRaw) ?? .blue
    }

    private var scaffold: some View {
        Group {
            if let store {
                content(store)
                    .environment(store)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .environment(contextMenu)
        .environment(thread)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            toolbarIdealWidth = width
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottom in
            keyboard.update(safeAreaBottom: bottom)
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            toolbar
        }
    }

    var body: some View {
        scaffold
            .overlay {
                if avatarFrame.width > 0 {
                    ChatAvatarZoomAnchor(avatarID: avatarID, avatarFrame: avatarFrame, profileZoom: profileZoom)
                }
            }
            .environment(keyboard)
            .background {
                KeyboardTrackerHost(tracker: keyboard)
            }
            .onChange(of: contextMenu.liftedRenderID) { _, id in
                if id == nil {
                    keyboard.resumeAfterContextMenu()
                }
            }
            .bottomSafeAreaGradient()
            .topVariableBlur()
            .onAppear {
                guard let store else { return }
                bloomManager.activateMessagesStore(store)
                store.setPeerTyping(bloomManager.isTyping(chatID: store.chatID))
                guard store.chatID > 0 else { return }
                Task {
                    await bloomManager.openChat(id: store.chatID)
                    if store.data.isEmpty {
                        await store.load()
                    } else {
                        await store.sync()
                    }
                }
            }
            .onDisappear {
                let chatID = store?.chatID ?? chatId
                store?.setPeerTyping(false)
                if let store {
                    bloomManager.deactivateMessagesStore(store)
                }
                keyboard.dismiss()
                keyboard.resetContextMenuLock()
                contextMenu.dismissImmediately()
                thread.close()
                Task { await bloomManager.closeChat(id: chatID) }
            }
            .onChange(of: store?.chatID) { _, chatID in
                guard let chatID, chatID > 0 else { return }
                Task { await bloomManager.openChat(id: chatID) }
            }
            .onChange(of: bloomManager.isTyping(chatID: store?.chatID ?? chatId)) { _, typing in
                store?.setPeerTyping(typing)
            }
            .onChange(of: thread.parentID) { _, id in
                store?.threadRootID = id
                if id == nil {
                    store?.cancelReply()
                } else if store?.replyTarget != nil {
                    // Reply opens the thread with the composer already up, ready to type.
                    keyboard.focusComposer()
                } else {
                    keyboard.dismiss()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                guard let store else { return }

                switch phase {
                case .active:
                    Task {
                        await bloomManager.openChat(id: store.chatID)
                        await store.sync()
                        await store.retryUnsentMessages()
                    }
                case .inactive, .background:
                    Task { await bloomManager.closeChat(id: store.chatID) }
                @unknown default:
                    break
                }
            }
            .onChange(of: networkMonitor.isOnline) { _, online in
                guard online, let store else { return }

                Task {
                    await store.sync()
                    if store.hasMore {
                        await store.loadOlder()
                    }
                    await store.retryUnsentMessages()
                }
            }
            .task {
                guard store == nil else { return }
                let store = bloomManager.makeMessagesStore(chatID: chatId)
                self.store = store
                bloomManager.activateMessagesStore(store)
                store.setPeerTyping(bloomManager.isTyping(chatID: store.chatID))
                if store.chatID > 0 {
                    await bloomManager.openChat(id: store.chatID)
                }
                await store.load()
            }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ChatViewToolbar(
            chat: chat,
            chatID: store?.chatID ?? chatId,
            idealWidth: toolbarIdealWidth,
            threadOpen: threadOpen,
            onThreadClose: { thread.close() },
            onExport: { router.presentModal(.chatExport(chatID: $0)) },
            onAvatarFrame: { avatarFrame = $0 }
        )
    }

    private func content(_ store: MessagesStore) -> some View {
        messages(store)
            .overlay {
                if store.data.isEmpty, !store.isLoading {
                    if store.loadFailed {
                        ContentUnavailableView {
                            Label("Couldn't load messages", systemImage: "exclamationmark.bubble")
                        } description: {
                            Text("Check your connection and try again.")
                        } actions: {
                            Button("Try again") { Task { await store.load() } }
                        }
                    } else {
                        ContentUnavailableView("No messages yet", systemImage: "bubble.left")
                    }
                }
            }
    }
}

extension ChatView {
    private func messages(_ store: MessagesStore) -> some View {
        feed(store)
            .overlay {
                ChatThreadOverlay(store: store, accent: accent, topInset: topInset, composerHeight: composerHeight)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ChatComposerInset(scroll: scroll) { composerHeight = $0 }
                    .disabled(store.data.isEmpty && (store.isLoading || store.loadFailed))
            }
            .ignoresSafeArea(.container, edges: .bottom)
    }

    @ViewBuilder
    private func feed(_ store: MessagesStore) -> some View {
        if store.data.isEmpty, store.isLoading {
            ChatMessagesSkeleton()
                .ignoresSafeArea()
        } else {
            ChatMessageCollectionView(
                store: store,
                accent: accent,
                topInset: topInset,
                composerHeight: composerHeight,
                scroll: scroll
            )
            .ignoresSafeArea()
            .accessibilityIdentifier("chatMessageList")
            .bloomScrollEdgeHidden()
            // The chat behind a thread is blurred, darkened and pushed back; no extra backdrop layer.
            // The scale lives in the UIKit feed (a layer transform) so the list never re-wraps.
            .blur(radius: threadOpen ? 11 : 0)
            .opacity(threadOpen ? 0.5 : 1)
            .animation(reduceMotion ? nil : .smooth(duration: 0.5), value: threadOpen)
        }
    }
}
