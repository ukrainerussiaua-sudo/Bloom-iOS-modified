//
//  ProfileCards.swift
//  Bloom
//

import SwiftUI

/// "About me" and "Member since", the two fields a peer profile can always show.
struct ProfileDetailsView: View {
    let user: User

    private var bio: String {
        guard let description = user.description, !description.isEmpty else {
            return String(localized: "No bio yet")
        }
        return description
    }

    private var memberSince: String {
        user.date.formatted(.dateTime.day().month(.wide).year())
    }

    var body: some View {
        VStack(spacing: 0) {
            section("About me", text: bio)
            divider
            section("Member since", text: memberSince)
        }
        .profileCard()
    }

    private func section(_ title: LocalizedStringKey, text: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.spacing.micro) {
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.colors.secondaryText)
            Text(text)
                .font(.system(size: 17, weight: .medium, design: .rounded))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Theme.spacing.md)
        .padding(.horizontal, Theme.spacing.lg)
    }
}

/// The key fingerprint and the chat export entry. The fingerprint opens the verification screen.
struct ProfileLinksView: View {
    let user: User
    let chat: ChatResponse?
    let me: User?
    /// Rough export size of the chat these messages belong to, nil while it is unknown.
    let exportBytes: Int?
    let destination: FingerprintDestination
    let onExport: (() -> Void)?

    @State private var trust = FingerprintTrustStore.shared
    @State private var emojis: [String] = []
    @State private var hex = ""

    /// SHA-256 of the keys is expensive; it is computed once per participant set, never in `body`.
    private var fingerprintKey: String {
        "\(user.id)|\(chat?.chatFingerprint ?? "")|\(me?.id ?? "")"
    }

    private var isMe: Bool {
        user.id == me?.id
    }

    private var showsExport: Bool {
        !isMe && chat != nil && onExport != nil
    }

    private var status: FingerprintTrustStore.Status {
        trust.status(for: user.id, currentHex: hex)
    }

    var body: some View {
        VStack(spacing: 0) {
            fingerprintLink
            if showsExport {
                divider
                exportRow
            }
        }
        .profileCard()
        .task(id: fingerprintKey) {
            let keys = EmojiFingerprint.chatInputs(chat: chat, me: me, peer: user)
            emojis = EmojiFingerprint.emojis(for: keys)
            hex = EmojiFingerprint.hex(for: keys)
        }
    }

    private var fingerprintLink: some View {
        Group {
            switch destination {
            case .chat:
                NavigationLink(value: Route.fingerprint(userID: user.id)) {
                    fingerprintLabel
                }
            case .settings:
                NavigationLink(value: SettingsRoute.fingerprint(id: user.id)) {
                    fingerprintLabel
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the encryption fingerprint")
    }

    private var fingerprintLabel: some View {
        HStack(spacing: 0) {
            HStack(spacing: Theme.spacing.xs) {
                Text("Fingerprint")
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                statusMark
            }
            Spacer(minLength: Theme.spacing.md)
            emojiRow
                .padding(.trailing, Theme.spacing.sm)
            chevron(color: Theme.colors.secondaryText)
        }
        .padding(.vertical, Theme.spacing.md)
        .padding(.horizontal, Theme.spacing.lg)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    private var emojiRow: some View {
        HStack(spacing: Theme.spacing.sm) {
            ForEach(Array(emojis.enumerated()), id: \.offset) { _, emoji in
                Text(emoji)
                    .font(.system(size: 16))
            }
        }
    }

    @ViewBuilder
    private var statusMark: some View {
        if !isMe {
            switch status {
            case .unverified:
                EmptyView()
            case .verified:
                statusIcon("checkmark", color: Theme.colors.primary)
            case .changed:
                statusIcon("shield", color: Theme.colors.orange)
                    .accessibilityLabel("Keys changed")
            }
        }
    }

    private func statusIcon(_ name: String, color: Color) -> some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 18, height: 18)
            .foregroundStyle(color)
    }

    private var exportRow: some View {
        Button {
            onExport?()
        } label: {
            row("Export chat", chevronGap: Theme.spacing.xs) {
                if let exportBytes {
                    Text(verbatim: ChatExport.sizeText(exportBytes))
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.colors.secondaryText)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func row(
        _ title: LocalizedStringKey,
        chevronGap: CGFloat,
        @ViewBuilder trailing: () -> some View
    ) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(.system(size: 17, weight: .medium, design: .rounded))
            Spacer(minLength: Theme.spacing.md)
            trailing()
                .padding(.trailing, chevronGap)
            chevron(color: Theme.colors.secondaryText)
        }
        .padding(.vertical, Theme.spacing.md)
        .padding(.horizontal, Theme.spacing.lg)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}

extension View {
    func profileCard() -> some View {
        bloomGlass(.regular, in: RoundedRectangle(cornerRadius: Theme.radius.xl, style: .continuous))
    }

    func chevron(color: Color) -> some View {
        Image("chevron.right")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 18, height: 18)
            .foregroundStyle(color)
    }
}

private extension View {
    var divider: some View {
        Rectangle()
            .fill(Theme.colors.border)
            .frame(height: 1)
    }
}
