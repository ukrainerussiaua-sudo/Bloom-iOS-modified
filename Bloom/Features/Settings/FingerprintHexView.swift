//
//  FingerprintHexView.swift
//  Bloom
//

import SwiftUI
import UIKit

/// The full 256-bit fingerprint as eight blocks, with copy and clipboard verification.
struct FingerprintHexView: View {
    let keys: [String]

    private enum ClipboardResult: Equatable {
        case idle
        case match
        case mismatch
        case empty
    }

    private let columns = [
        GridItem(.flexible(), spacing: Theme.spacing.xxl),
        GridItem(.flexible(), spacing: Theme.spacing.xxl),
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var copied = false
    @State private var copiedToken = 0
    @State private var result: ClipboardResult = .idle
    @State private var resultToken = 0
    @State private var feedback = 0

    private var hex: String {
        EmojiFingerprint.hex(for: keys)
    }

    private var chunks: [String] {
        EmojiFingerprint.formattedHex(for: keys).split(separator: " ").map(String.init)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.captionSpacing) {
            Text("Hex fingerprint")
                .font(.system(size: SettingsLayout.rowFontSize, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.colors.secondaryText)
                .padding(.horizontal, SettingsLayout.captionInset)

            card
        }
        .sensoryFeedback(.impact(weight: .light), trigger: feedback)
    }

    private var card: some View {
        VStack(spacing: 0) {
            Button(action: copyHex) {
                ZStack {
                    grid
                        .padding(Theme.spacing.xxl)
                    copiedBadge
                        .opacity(copied ? 1 : 0)
                        .scaleEffect(copied || reduceMotion ? 1 : 0.9)
                        .blur(radius: copied || reduceMotion ? 0 : 4)
                        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.3), value: copied)
                        .allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(copied ? Text("Copied") : Text("Copy"))

            checkButton
        }
        .background {
            ZStack {
                Theme.colors.background
                PhraseBackdropView(icon: "shield")
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Theme.colors.foreground, lineWidth: 1))
    }

    private var grid: some View {
        LazyVGrid(columns: columns, alignment: .center, spacing: Theme.spacing.xxl) {
            ForEach(Array(chunks.enumerated()), id: \.offset) { _, chunk in
                Text(verbatim: chunk)
                    .font(.system(size: SettingsLayout.phraseWordFontSize, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.colors.text)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var copiedBadge: some View {
        HStack(spacing: Theme.spacing.xs) {
            Image("checkmark")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(
                    width: SettingsLayout.captionFontSize - 2,
                    height: SettingsLayout.captionFontSize - 2
                )
            Text("Copied")
        }
        .font(.system(size: SettingsLayout.captionFontSize, weight: .semibold, design: .rounded))
        .foregroundStyle(Theme.colors.text)
        .padding(.horizontal, Theme.spacing.md)
        .padding(.vertical, Theme.spacing.sm)
        .bloomGlass(.regular, in: Capsule())
    }

    private var checkButton: some View {
        Button(action: check) {
            ZStack {
                Text("Check from clipboard")
                    .opacity(result == .idle ? 1 : 0)
                    .scaleEffect(result != .idle && !reduceMotion ? 0.85 : 1)
                    .blur(radius: result != .idle && !reduceMotion ? 4 : 0)
                resultContent
                    .opacity(result == .idle ? 0 : 1)
                    .scaleEffect(result == .idle && !reduceMotion ? 0.85 : 1)
                    .blur(radius: result == .idle && !reduceMotion ? 4 : 0)
            }
            .font(.system(size: SettingsLayout.actionButtonFontSize, weight: .semibold, design: .rounded))
            .foregroundStyle(Theme.colors.text)
            .frame(maxWidth: .infinity)
            .frame(height: SettingsLayout.phraseFooterHeight)
            .background(Theme.colors.foreground)
            .contentShape(Rectangle())
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.3), value: result)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var resultContent: some View {
        switch result {
        case .idle:
            EmptyView()
        case .match:
            resultRow(icon: "checkmark", text: "Matches", color: Theme.colors.accentGreen)
        case .mismatch:
            resultRow(icon: "x.mark", text: "Doesn't match", color: Theme.colors.accentRed)
        case .empty:
            Text("Clipboard is empty.")
                .foregroundStyle(Theme.colors.secondaryText)
        }
    }

    private func resultRow(icon: String, text: LocalizedStringKey, color: Color) -> some View {
        HStack(spacing: Theme.spacing.sm) {
            Image(icon)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: SettingsLayout.copyIconSize, height: SettingsLayout.copyIconSize)
            Text(text)
        }
        .foregroundStyle(color)
    }

    private func copyHex() {
        guard !hex.isEmpty else { return }
        UIPasteboard.general.string = hex
        copiedToken += 1
        let token = copiedToken
        copied = true
        feedback += 1
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            guard copiedToken == token else { return }
            copied = false
        }
    }

    private func check() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            show(.empty)
            return
        }
        show(EmojiFingerprint.matchesClipboard(text, keys: keys) ? .match : .mismatch)
    }

    private func show(_ value: ClipboardResult) {
        result = value
        resultToken += 1
        let token = resultToken
        if value != .empty {
            feedback += 1
        }
        Task {
            try? await Task.sleep(for: .seconds(2))
            guard resultToken == token else { return }
            result = .idle
        }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.radius.xl, style: .continuous)
    }
}
