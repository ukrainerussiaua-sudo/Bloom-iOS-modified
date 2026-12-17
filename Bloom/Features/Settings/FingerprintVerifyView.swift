//
//  FingerprintVerifyView.swift
//  Bloom
//

import SwiftUI
import UIKit

/// Fingerprint verification for a chat or a profile: emoji, hex, clipboard check and TOFU state.
struct FingerprintVerifyView: View {
    let userID: String

    @Environment(BloomManager.self) private var bloomManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue
    @State private var user: User?
    @State private var loadFailed = false
    @State private var trust = FingerprintTrustStore.shared
    @State private var feedback = 0
    @State private var copyCount = 0

    private var me: User? {
        bloomManager.currentUser
    }

    private var chat: ChatResponse? {
        bloomManager.conversations.first { $0.recipient?.id == userID }
    }

    private var peer: User? {
        user ?? chat?.recipient ?? (userID == me?.id ? me : nil)
    }

    private var isMe: Bool {
        userID == me?.id
    }

    private var keys: [String] {
        guard let peer else { return [] }
        return EmojiFingerprint.chatInputs(chat: chat, me: me, peer: peer)
    }

    private var hex: String {
        EmojiFingerprint.hex(for: keys)
    }

    private var status: FingerprintTrustStore.Status {
        trust.status(for: userID, currentHex: hex)
    }

    private var accent: AppAccent {
        AppAccent(rawValue: accentRaw) ?? .blue
    }

    var body: some View {
        ScrollView {
            VStack(spacing: SettingsLayout.sectionSpacing) {
                if !keys.isEmpty {
                    VStack(spacing: SettingsLayout.captionSpacing) {
                        EncryptionFingerprintCard(
                            emojis: EmojiFingerprint.emojis(for: keys),
                            caption: caption,
                            onCopy: copy
                        )
                        statusArea
                    }
                    FingerprintHexView(keys: keys)
                } else if loadFailed {
                    unavailable
                } else if peer != nil {
                    noKeys
                } else {
                    ProgressView()
                }
            }
            .padding(.horizontal, Theme.spacing.lg)
            .padding(.vertical, Theme.spacing.xxl)
            .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: status)
        }
        .scrollIndicators(.hidden)
        .background(Theme.colors.background)
        .bloomScrollEdgeHidden()
        .contentMargins(.bottom, SettingsLayout.bottomContentMargin, for: .scrollContent)
        .toolbarTitle("Fingerprint")
        .toolbar {
            if !isMe {
                ToolbarItem(id: "fingerprintTrust", placement: .topBarTrailing) {
                    verifyButton
                }
            }
        }
        .topVariableBlur()
        .sensoryFeedback(.impact(weight: .light), trigger: feedback)
        .sensoryFeedback(.impact(weight: .light), trigger: copyCount)
        .task { await load() }
    }

    private var caption: LocalizedStringKey {
        isMe ? "Emoji fingerprint of all your encryption keys" : "Emoji fingerprint of current chat"
    }

    @ViewBuilder
    private var statusArea: some View {
        if isMe {
            captionText("Share with a friend to verify")
        } else {
            switch status {
            case .unverified:
                captionText("Compare with @\(peer?.username ?? "")")
            case .verified:
                verifiedLine
            case .changed:
                changedBanner
            }
        }
    }

    private func captionText(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.system(size: SettingsLayout.captionFontSize, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.colors.secondaryText)
            .lineLimit(1)
            .minimumScaleFactor(0.9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, SettingsLayout.captionInset)
            .transition(.opacity)
    }

    private var verifiedLine: some View {
        HStack(spacing: Theme.spacing.xs) {
            Image("checkmark")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 14, height: 14)
            Text("Verified")
                .font(.system(size: SettingsLayout.captionFontSize, weight: .medium, design: .rounded))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.colors.primary)
        .padding(.horizontal, SettingsLayout.captionInset)
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    private var changedBanner: some View {
        HStack(spacing: Theme.spacing.sm) {
            Image("shield")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
            Text("Encryption keys changed — verify again")
                .font(.system(size: SettingsLayout.captionFontSize, weight: .semibold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.colors.orange)
        .padding(.horizontal, Theme.spacing.lg)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(
            Theme.colors.orange.opacity(0.15),
            in: RoundedRectangle(cornerRadius: Theme.radius.xl, style: .continuous)
        )
        .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
    }

    private var verifyButton: some View {
        Button(action: toggleTrust) {
            Text(status == .verified ? LocalizedStringKey("Reset") : LocalizedStringKey("Verify"))
                .font(.system(size: Theme.toolbarTitle.fontSize, weight: .medium, design: .rounded))
                .foregroundStyle(status == .verified ? Theme.colors.text : accent.contentColor)
        }
        .bloomProminentButtonStyle()
        .tint(Theme.colors.primary.opacity(status == .verified ? 0 : 1))
    }

    private var noKeys: some View {
        Text("No keys available.")
            .font(.system(size: SettingsLayout.rowFontSize, weight: .regular, design: .rounded))
            .foregroundStyle(Theme.colors.secondaryText)
    }

    private var unavailable: some View {
        ContentUnavailableView {
            Label("Couldn't load profile", image: "cloud")
        } description: {
            Text("Check your connection and try again.")
        } actions: {
            Button("Try again") {
                Task { await load() }
            }
        }
    }

    private func toggleTrust() {
        guard !hex.isEmpty else { return }
        if status == .verified {
            trust.reset(userID: userID)
        } else {
            trust.markVerified(userID: userID, hex: hex)
        }
        feedback += 1
    }

    private func copy(_ text: String) {
        UIPasteboard.general.string = text
        copyCount += 1
    }

    private func load() async {
        if isMe, let me {
            user = me
            return
        }
        let loaded = await bloomManager.freshUser(id: userID)
        user = loaded
        loadFailed = loaded == nil
    }
}
