//
//  AuthMnemonicView.swift
//  Bloom
//
//  Created by Аскольд on 14.08.2026.
//

import SwiftUI

struct AuthMnemonicView: View {
    @Binding var path: NavigationPath
    @Environment(BloomManager.self) private var bloomManager

    @State private var words: [String] = Array(repeating: "", count: MnemonicPhrase.wordCount)
    @FocusState private var focusedIndex: Int?

    @State private var isLoading = false
    @State private var showErrorAlert = false

    private var isComplete: Bool {
        MnemonicPhrase.isValid(words)
    }

    private var hasAllWords: Bool {
        words.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var body: some View {
        ScrollViewReader { _ in
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: Theme.spacing.md - 2) {
                        Text("Enter mnemonic")
                            .font(.system(size: 32, weight: .bold, design: .rounded))

                        Text("You need to enter 12 words of mnemonic phrase to log in")
                            .font(.system(.headline, design: .rounded, weight: .medium))
                            .foregroundStyle(Theme.colors.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 24)

                    AuthMnemonicInputView(words: $words, focusedIndex: $focusedIndex)
                        .disabled(isLoading)

                    if hasAllWords, !isComplete {
                        Text("Check the words — this phrase isn't valid.")
                            .font(.system(.footnote, design: .rounded, weight: .medium))
                            .foregroundStyle(Theme.colors.accentRed)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 36)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom) {
            AuthMnemonicFooterView(
                isEnabled: isComplete && !isLoading,
                isLoading: isLoading
            ) {
                performLogin()
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .bloomScrollEdgeHidden()
        .topVariableBlur()
        .ignoresSafeArea(.container, edges: .bottom)
        .hidesSensitiveContent()
        .onDisappear {
            words = Array(repeating: "", count: MnemonicPhrase.wordCount)
            focusedIndex = nil
        }
        .alert("Could Not Sign In", isPresented: $showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("We couldn't sign in with this phrase. Check the words or make sure the account exists.")
        }
    }

    private func performLogin() {
        isLoading = true

        let mnemonicPhrase = MnemonicPhrase.phrase(from: words)

        Task {
            let user = await bloomManager.loginUser(recoveryKey: mnemonicPhrase)
            isLoading = false
            if user != nil {
                path.append(AuthRoute.success(isNewAccount: false))
            } else {
                showErrorAlert = true
            }
        }
    }
}
