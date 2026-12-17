//
//  ProfileEditView.swift
//  Bloom
//

import SwiftUI

/// Editing your own name, bio and username. Pushed from the profile screen and built from the same
/// parts: the blurred avatar backdrop, the gooey avatar that merges into the cutout, the same cards.
struct ProfileEditView: View {
    let user: User

    @Environment(BloomManager.self) private var bloomManager
    @Environment(\.dismiss) private var dismiss
    @State private var displayName: String
    @State private var bio: String
    @State private var username: String
    @State private var isSaving = false
    @State private var didFail = false
    @State private var scrollState = ProfileScrollState()

    private static let bioLimit = 100
    private static let usernamePattern = "^[a-zA-Z0-9_-]{3,}$"

    init(user: User) {
        self.user = user
        _displayName = State(initialValue: user.displayName ?? "")
        _bio = State(initialValue: user.description ?? "")
        _username = State(initialValue: user.username)
    }

    private var trimmedName: String {
        displayName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedBio: String {
        bio.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isUsernameValid: Bool {
        username.range(of: Self.usernamePattern, options: .regularExpression) != nil
    }

    private var hasChanges: Bool {
        trimmedName != (user.displayName ?? "") || trimmedBio != (user.description ?? "")
            || username != user.username
    }

    private var canSave: Bool {
        isUsernameValid && hasChanges && !isSaving
    }

    private var avatarName: String {
        trimmedName.isEmpty ? username : trimmedName
    }

    var body: some View {
        ZStack {
            ProfileBackgroundView(id: user.id, name: avatarName)
                .ignoresSafeArea()

            form
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .profileToolbarBlur(scrollState: scrollState)
        .overlay {
            ProfileFloatingAvatarView(scrollState: scrollState, avatarID: user.id, avatarName: avatarName)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                saveButton
            }
        }
        .alert("Could not save the profile.", isPresented: $didFail) {
            Button("OK", role: .cancel) {}
        }
        .task {
            scrollState.updateStatusBarInset(ProfileScrollState.windowTopInset)
        }
        .onChange(of: bio) { _, value in
            if value.count > Self.bioLimit {
                bio = String(value.prefix(Self.bioLimit))
            }
        }
    }

    private var form: some View {
        ScrollView {
            VStack(spacing: Theme.spacing.xxl) {
                Color.clear
                    .frame(width: Theme.profileHeader.avatarSize, height: Theme.profileHeader.avatarSize)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).midY } action: { midY in
                        scrollState.reportAvatarMidY(midY)
                    }

                nameSection
                bioSection
                usernameSection
            }
            .fontDesign(.rounded)
            .padding(.horizontal, Theme.spacing.lg)
            .padding(.top, Theme.spacing.md)
            .padding(.bottom, Theme.spacing.xxxl)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .bloomScrollEdgeHidden()
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top <= 1
            } action: { _, atRest in
                scrollState.isAtRest = atRest
            }
        .contentMargins(.bottom, SettingsLayout.bottomContentMargin, for: .scrollContent)
    }

    private var saveButton: some View {
        Button {
            Task { await save() }
        } label: {
            Text("Save")
                .font(.system(size: Theme.toolbarTitle.fontSize, weight: .medium, design: .rounded))
                .foregroundStyle(canSave ? Theme.colors.white : Theme.colors.whiteSecondary)
        }
        .bloomProminentButtonStyle()
        .tint(Theme.colors.primary)
        .disabled(!canSave)
        .accessibilityIdentifier("profileSaveButton")
    }

    private var nameSection: some View {
        section(caption: "Optional. If left blank, your username will be shown instead") {
            ProfileEditField(prompt: "Name", text: $displayName)
        }
    }

    private var bioSection: some View {
        section(caption: "Your bio will be visible to everyone") {
            ProfileEditField(
                prompt: "Just some info about me...",
                text: $bio,
                counter: Self.bioLimit - bio.count,
                isMultiline: true
            )
        }
    }

    private var usernameSection: some View {
        section(caption: "Username in Bloom must be at least 3 characters and contain only a-z, A-Z, 0-9, - and _") {
            ProfileEditField(
                prompt: "Username",
                text: $username,
                prefix: "@",
                isClearable: true,
                isUsername: true
            )
        }
    }

    private func section(caption: LocalizedStringKey, @ViewBuilder field: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: SettingsLayout.captionSpacing) {
            field()
                .profileCard()
            Text(caption)
                .font(.system(size: SettingsLayout.captionFontSize, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.colors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, SettingsLayout.captionInset)
        }
    }

    private func save() async {
        isSaving = true
        let saved = await bloomManager.updateProfile(
            username: username,
            displayName: trimmedName.isEmpty ? nil : trimmedName,
            description: trimmedBio.isEmpty ? nil : trimmedBio
        )
        isSaving = false

        if saved {
            dismiss()
        } else {
            didFail = true
        }
    }
}
