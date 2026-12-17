//
//  LegalConsentText.swift
//  Bloom
//

import SwiftUI

/// The 11 pt consent line under the auth buttons. Its two links open the documents as sheets.
struct LegalConsentText: View {
    @State private var document: LegalDocument?

    var body: some View {
        Text(consent)
            .font(.system(size: 11, weight: .medium))
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.colors.secondaryText)
            .environment(\.openURL, OpenURLAction { url in
                guard let link = LegalDocument(link: url) else { return .systemAction }
                document = link
                return .handled
            })
            .sheet(item: $document) { document in
                LegalDocumentView(document: document)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.hidden)
                    .presentationBackground(Theme.colors.secondaryBackground)
            }
    }

    private var consent: AttributedString {
        let source = String(
            localized: """
            By continuing, you agree to our [Privacy Policy](bloom://privacy) & [Terms of Use](bloom://terms)
            """
        )
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        guard var text = try? AttributedString(markdown: source, options: options) else {
            return AttributedString(source)
        }
        for run in text.runs where run.link != nil {
            text[run.range].font = .system(size: 11, weight: .semibold)
            text[run.range].foregroundColor = Theme.colors.text
        }
        return text
    }
}
