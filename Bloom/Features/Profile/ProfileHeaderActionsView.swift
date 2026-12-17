//
//  ProfileHeaderActionsView.swift
//  Bloom
//

import SwiftUI

/// Report, mute and block controls, kept apart from the header so its alerts stay readable.
struct ProfileHeaderActionsView: View {
    let user: User
    let chat: ChatResponse?

    @Environment(BloomManager.self) private var bloomManager
    @State private var activeAlert: ActiveAlert?
    @State private var isBlocked: Bool

    private enum ActiveAlert: Identifiable {
        case block
        case report
        case reportSent
        case failure

        var id: String {
            switch self {
            case .block: "block"
            case .report: "report"
            case .reportSent: "report-sent"
            case .failure: "failure"
            }
        }

        var title: LocalizedStringKey {
            switch self {
            case .block: "Block user?"
            case .report: "Report user"
            case .reportSent: "Report sent"
            case .failure: "Action failed. Try again."
            }
        }
    }

    init(user: User, chat: ChatResponse?) {
        self.user = user
        self.chat = chat
        _isBlocked = State(initialValue: user.isBlocked)
    }

    private var muteTitle: LocalizedStringKey {
        chat?.isMuted == true ? "Unmute" : "Mute"
    }

    private var canMute: Bool {
        chat != nil
    }

    private var blockTitle: LocalizedStringKey {
        isBlocked ? "Unblock" : "Block"
    }

    private var blockTint: Color {
        isBlocked ? Theme.colors.text : Theme.colors.accentRed
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { activeAlert != nil },
            set: { presented in
                if !presented {
                    activeAlert = nil
                }
            }
        )
    }

    var body: some View {
        HStack(spacing: 0) {
            reportAction
            muteAction
            blockAction
        }
        .frame(maxWidth: .infinity)
        .alert(activeAlert?.title ?? "", isPresented: alertBinding) {
            alertActions
        } message: {
            alertMessage
        }
        .onChange(of: user.isBlocked) { _, newValue in
            isBlocked = newValue
        }
    }

    private var reportAction: some View {
        action(image: Image("shield"), title: "Report", tint: Theme.colors.accentRed, isAccessible: true)
            .contentShape(.rect)
            .onTapGesture { activeAlert = .report }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(Text("Report"))
    }

    private var muteAction: some View {
        action(
            image: Image(chat?.isMuted == true ? "bell.slashed" : "bell"),
            title: muteTitle,
            isAccessible: canMute,
            iconID: chat?.isMuted == true ? "muted" : "unmuted"
        )
        .contentShape(.rect)
        .onTapGesture(perform: toggleMute)
        .opacity(canMute ? 1 : 0.4)
        .allowsHitTesting(canMute)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(Text(muteTitle))
    }

    private var blockAction: some View {
        action(image: Image("x.circle"), title: blockTitle, tint: blockTint, isAccessible: true)
            .contentShape(.rect)
            .onTapGesture {
                if isBlocked {
                    unblock()
                } else {
                    activeAlert = .block
                }
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(Text(blockTitle))
    }

    private var name: String {
        user.displayName ?? user.username
    }

    private func action(
        image: Image,
        title: LocalizedStringKey,
        tint: Color = Theme.colors.text,
        isAccessible: Bool = false,
        iconID: String = ""
    ) -> some View {
        VStack(spacing: Theme.spacing.micro) {
            ZStack {
                image
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: Theme.profileHeader.actionIconSize, height: Theme.profileHeader.actionIconSize)
                    .id(iconID)
                    .transition(.blurReplace)
            }
            .frame(width: Theme.profileHeader.actionSize, height: Theme.profileHeader.actionSize)
            .foregroundStyle(tint)
            .bloomGlass(.regular.interactive(), in: .circle)
            .animation(.smooth, value: iconID)

            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(tint)
                .contentTransition(.numericText())
                .animation(.smooth, value: title)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(!isAccessible)
    }

    private func toggleMute() {
        guard let chat else { return }
        Task { await bloomManager.setChatMuted(chatID: chat.id, isMuted: !chat.isMuted) }
    }

    private func block() {
        Task {
            if await bloomManager.blockUser(id: user.id) {
                isBlocked = true
            } else {
                activeAlert = .failure
            }
        }
    }

    private func unblock() {
        Task {
            if await bloomManager.unblockUser(id: user.id) {
                isBlocked = false
            } else {
                activeAlert = .failure
            }
        }
    }

    private func report(_ reason: ReportReason) {
        Task {
            let reported = await bloomManager.reportUser(id: user.id, reason: reason.rawValue)
            activeAlert = reported ? .reportSent : .failure
        }
    }
}

extension ProfileHeaderActionsView {
    @ViewBuilder
    private var alertActions: some View {
        switch activeAlert {
        case .report:
            ForEach(ReportReason.allCases, id: \.self) { reason in
                Button(reason.title) { report(reason) }
            }
            Button("Cancel", role: .cancel) {}
        case .block:
            Button("Block", role: .destructive) { block() }
            Button("Cancel", role: .cancel) {}
        case .failure, .reportSent:
            Button("OK", role: .cancel) {}
        case nil:
            EmptyView()
        }
    }

    @ViewBuilder
    private var alertMessage: some View {
        switch activeAlert {
        case .report:
            Text("The report goes to the Bloom team. \(name) is not told about it.")
        case .block:
            Text("You will no longer see messages from this person.")
        case .failure:
            Text("Check your connection and try again.")
        case .reportSent, nil:
            EmptyView()
        }
    }
}
