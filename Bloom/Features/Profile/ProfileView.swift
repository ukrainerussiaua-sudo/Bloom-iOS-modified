//
//  ProfileView.swift
//  Bloom
//

import SkulletX
import SwiftUI

struct ProfileView: View {
    let userID: String
    let fingerprintDestination: FingerprintDestination

    @Environment(BloomManager.self) private var bloomManager
    @Environment(Router.self) private var router
    @State private var user: User?
    @State private var loadFailed = false
    @State private var exportBytes: Int?
    @State private var isEditingProfile = false
    @State private var scrollState = ProfileScrollState()

    private var chat: ChatResponse? {
        bloomManager.conversations.first { $0.recipient?.id == userID }
    }

    var isMe: Bool {
        userID == bloomManager.currentUser?.id
    }

    /// Shown until `load()` returns: the chat's recipient or the signed-in user, so a profile opened
    /// from a chat paints its content on the first frame instead of a skeleton.
    private var resolvedUser: User? {
        user ?? chat?.recipient ?? (isMe ? bloomManager.currentUser : nil)
    }

    private var avatarName: String {
        resolvedUser?.displayName ?? resolvedUser?.username ?? ""
    }

    var body: some View {
        ZStack {
            ProfileBackgroundView(id: userID, name: avatarName)
                .ignoresSafeArea()

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .skulletReveal(isLoading: resolvedUser == nil && !loadFailed) { ProfileSkeleton(isMe: isMe) }
        }
        .profileToolbarBlur(scrollState: scrollState)
        .overlay {
            ProfileFloatingAvatarView(scrollState: scrollState, avatarID: userID, avatarName: avatarName)
        }
        .overlay {
            ProfileFloatingNameView(scrollState: scrollState, name: avatarName)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            profileToolbar(isEditing: $isEditingProfile)
        }
        .task {
            scrollState.updateStatusBarInset(ProfileScrollState.windowTopInset)
            await load()
            exportBytes = exportEstimate()
        }
        .onChange(of: bloomManager.currentUser) { _, current in
            if isMe, let current {
                user = current
            }
        }
    }

    private func load() async {
        guard var loaded = await bloomManager.user(id: userID) else {
            user = nil
            loadFailed = true
            return
        }
        if !isMe {
            // The user payload carries no block state; the header reads it from this field.
            loaded.isBlocked = await bloomManager.isUserBlocked(id: userID)
        }
        user = loaded
        loadFailed = false
    }

    /// Estimated export size of this chat, computed once instead of on every body evaluation.
    private func exportEstimate() -> Int? {
        guard let store = bloomManager.lastMessagesStore, store.chatID == chat?.id, !store.data.isEmpty else {
            return nil
        }
        return ChatExport.estimatedBytes(store.data)
    }
}

extension ProfileView {
    @ViewBuilder
    private var content: some View {
        if let user = resolvedUser {
            ScrollView {
                VStack(spacing: Theme.spacing.xxl) {
                    ProfileHeaderView(
                        user: user,
                        chat: chat,
                        isTyping: bloomManager.isTyping(chatID: chat?.id ?? 0),
                        isMe: isMe,
                        scrollState: scrollState
                    )
                    ProfileDetailsView(user: user)
                    ProfileLinksView(
                        user: user, chat: chat, me: bloomManager.currentUser,
                        exportBytes: exportBytes, destination: fingerprintDestination,
                        onExport: isMe ? nil : chat.map { chat in
                            { router.presentModal(.chatExport(chatID: chat.id)) }
                        }
                    )
                    if isMe {
                        ProfileAccountActionsView()
                    }
                }
                .fontDesign(.rounded)
                .padding(.horizontal, Theme.spacing.lg)
                .padding(.top, -Theme.profileHeader.avatarOverlap)
                .padding(.bottom, Theme.spacing.xxxl)
            }
            .scrollIndicators(.hidden)
            .bloomScrollEdgeHidden()
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top <= 1
            } action: { _, atRest in
                scrollState.isAtRest = atRest
            }
            .navigationDestination(isPresented: $isEditingProfile) {
                ProfileEditView(user: user)
            }
        } else if loadFailed {
            ContentUnavailableView {
                Label("Couldn't load profile", image: "cloud")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") {
                    Task { await load() }
                }
            }
        } else {
            Color.clear
        }
    }
}
