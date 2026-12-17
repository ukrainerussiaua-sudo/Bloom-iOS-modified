//
//  ChatListTitle.swift
//  Bloom
//

import SwiftUI

/// What the chat list title says about the connection to the backend.
enum ChatListTitleState: Equatable {
    case online
    case connecting
    case offline
    case error

    /// Offline wins over an error, an error over a socket that is still connecting.
    init(isOnline: Bool, isConnected: Bool, hasError: Bool) {
        if !isOnline {
            self = .offline
        } else if hasError {
            self = .error
        } else if !isConnected {
            self = .connecting
        } else {
            self = .online
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .online: "Chats"
        case .connecting: "Connecting…"
        case .offline: "No internet"
        case .error: "Connection error"
        }
    }

    var tint: Color {
        switch self {
        case .online: Theme.colors.primary
        case .connecting: Theme.colors.secondaryText
        case .offline: Theme.colors.orange
        case .error: Theme.colors.red
        }
    }
}

struct ChatListTitle: View {
    let state: ChatListTitleState

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isSpinning = false

    private var spinAnimation: Animation {
        isSpinning
            ? .linear(duration: 1.8).repeatForever(autoreverses: false)
            : .spring(duration: 0.45, bounce: 0.35)
    }

    var body: some View {
        HStack(spacing: Theme.chatListTitle.spacing) {
            Image("logo")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: Theme.chatListTitle.iconSize, height: Theme.chatListTitle.iconSize)
                .foregroundStyle(state.tint)
                .rotationEffect(.degrees(isSpinning ? 360 : 0))
                .animation(spinAnimation, value: isSpinning)

            Text(state.title)
                .font(.system(size: Theme.chatListTitle.fontSize, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
        }
        .fixedSize()
        .animation(.smooth(duration: 0.325), value: state)
        .onAppear { isSpinning = isConnecting }
        .onChange(of: state) { _, _ in isSpinning = isConnecting }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("chatListTitle")
    }

    private var isConnecting: Bool {
        state == .connecting && !reduceMotion
    }
}

#Preview {
    VStack(spacing: Theme.spacing.lg) {
        ChatListTitle(state: .online)
        ChatListTitle(state: .connecting)
        ChatListTitle(state: .offline)
        ChatListTitle(state: .error)
    }
}
