//
//  AuthSuccessView.swift
//  Bloom
//

import SwiftUI

struct AuthSuccessView: View {
    let isNewAccount: Bool
    @Environment(AppState.self) private var appState

    private var title: LocalizedStringKey {
        isNewAccount ? "Welcome to Bloom!" : "Welcome back!"
    }

    var body: some View {
        VStack(spacing: Theme.spacing.xl) {
            Spacer()

            Text(title)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)

            Spacer()

            Button("Continue to chats") {
                appState.authenticate()
            }
            .font(.system(.headline, design: .rounded, weight: .semibold))
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("continueToChatsButton")
            .frame(maxWidth: .infinity)
        }
        .padding(Theme.spacing.xxl)
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    AuthSuccessView(isNewAccount: true)
        .environment(AppState())
}
