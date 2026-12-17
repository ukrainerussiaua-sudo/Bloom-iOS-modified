//
//  LegalDocumentView.swift
//  Bloom
//

import OSLog
import SwiftUI

/// Full-height sheet with a legal document fetched from thebloom.pw.
struct LegalDocumentView: View {
    let document: LegalDocument

    private enum Layout {
        static let closeIconSize: CGFloat = 28
    }

    @Environment(\.dismiss) private var dismiss
    @State private var markdown: String?
    @State private var isFailed = false

    var body: some View {
        NavigationStack {
            content
                .toolbarTitle(document.title)
                .navigationBarBackButtonHidden(true)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            dismiss()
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
                        .accessibilityIdentifier("legalDocumentCloseButton")
                    }
                }
                .topVariableBlur(color: Theme.colors.secondaryBackground)
                .task { await load() }
        }
        .ignoresSafeArea(.container, edges: .bottom)
    }

    @ViewBuilder private var content: some View {
        if let markdown {
            ScrollView {
                LegalMarkdownView(text: markdown)
                    .padding(.horizontal, Theme.spacing.xl)
                    .padding(.vertical, Theme.spacing.lg)
            }
            .scrollIndicators(.hidden)
            .bloomScrollEdgeHidden()
        } else if isFailed {
            VStack(spacing: Theme.spacing.md) {
                Text("The document could not be loaded.")
                    .font(.system(.subheadline))
                    .foregroundStyle(Theme.colors.secondaryText)
                Button("Try again") {
                    Task { await load() }
                }
                .font(.system(.subheadline, weight: .semibold))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, Theme.spacing.xl)
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func load() async {
        isFailed = false
        markdown = await publishedMarkdown()
        isFailed = markdown == nil
    }

    private func publishedMarkdown() async -> String? {
        guard let url = URL(string: "https://thebloom.pw/\(document.remotePath)") else { return nil }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let text = String(data: data, encoding: .utf8),
                  !text.isEmpty,
                  !text.hasPrefix("<")
            else {
                Logger.bloom.notice("legal: no markdown at \(document.remotePath, privacy: .public)")
                return nil
            }
            return text
        } catch {
            Logger.bloom.notice("legal: fetch failed \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
