//
//  ChatForwardView.swift
//  Bloom
//

import BlurSwiftUI
import BlurUIKit
import SwiftUI

/// A detached Liquid Glass sheet with the chat list; rows bend in 3D as they leave the viewport.
struct ChatForwardView: View {
    private enum Layout {
        static let bottomBlurHeight: CGFloat = 44
        static let closeIconSize: CGFloat = 28
    }

    let messageID: Int

    @Environment(BloomManager.self) private var bloomManager
    @Environment(Router.self) private var router
    @State private var users: [User] = []
    @State private var content: String?
    @State private var isSending = false
    @State private var hasLoaded = false

    var body: some View {
        GeometryReader { _ in
            NavigationStack {
                contentView
                    .navigationBarTitleDisplayMode(.inline)
                    .navigationBarBackButtonHidden(true)
                    .toolbarBackground(.hidden, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .principal) {
                            ToolbarTitle(title: "Forward")
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                router.dismissModal()
                            } label: {
                                Image("x.mark")
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: Layout.closeIconSize, height: Layout.closeIconSize)
                                    .foregroundStyle(Theme.colors.text)
                            }
                            .tint(Theme.colors.text)
                            .accessibilityLabel("Close")
                            .accessibilityIdentifier("chatForwardCloseButton")
                        }
                    }
                    .topVariableBlur(color: Theme.colors.secondaryBackground)
                    .task { load() }
            }
            .overlay(alignment: .bottom) {
                bottomBlur
            }
        }
        .ignoresSafeArea(.container, edges: .bottom)
    }

    @ViewBuilder
    private var contentView: some View {
        if !hasLoaded {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if users.isEmpty {
            ContentUnavailableView {
                Text("No one to forward to")
            } description: {
                Text("Start a chat first, then forward messages to it.")
            }
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(users, id: \.id) { user in
                        NewMessageRowView(user: user) {
                            forward(to: user)
                        }
                    }
                }
                .padding(.bottom, Layout.bottomBlurHeight)
            }
            .scrollIndicators(.hidden)
            .bloomScrollEdgeHidden()
            .allowsHitTesting(!isSending && content != nil)
        }
    }

    private var bottomBlur: some View {
        VariableBlur(direction: .up)
            .maximumBlurRadius(VariableBlurView.maximumBlurRadius)
            .dimmingTintColor(Theme.colors.secondaryBackground)
            .dimmingAlpha(.constant(alpha: 0.7))
            .dimmingClearExtension(nil)
            .passesTouchesThrough(true)
            .frame(maxWidth: .infinity)
            .frame(height: Layout.bottomBlurHeight)
            .allowsHitTesting(false)
    }

    private func load() {
        var seen = Set<String>()
        users = bloomManager.conversations
            .compactMap(\.recipient)
            .filter { seen.insert($0.id).inserted }
        content = bloomManager.activeMessagesStore?.data.first { $0.id == messageID }?.content
        hasLoaded = true
    }

    private func forward(to user: User) {
        guard let content, !isSending else { return }
        isSending = true
        Task {
            guard let chatID = await bloomManager.openChat(with: user) else {
                isSending = false
                return
            }
            if let active = bloomManager.activeMessagesStore, active.chatID == chatID {
                // The target chat is on screen: reuse its store so the message lands in the same list.
                active.send(content, asReply: false)
            } else {
                bloomManager.makeMessagesStore(chatID: chatID).send(content, asReply: false)
            }
            router.dismissModal()
        }
    }
}

#if DEBUG
    #Preview {
        ChatForwardView(messageID: 1)
            .environment(Router())
            .environment(BloomManager(backend: MockAPI()))
            .presentationDetents([.medium, .large])
    }
#endif
