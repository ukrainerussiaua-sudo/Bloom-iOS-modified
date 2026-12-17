//
//  LegalMarkdownView.swift
//  Bloom
//

import SwiftUI

/// Just enough markdown for the legal documents: headings, bullets and paragraphs, with inline
/// emphasis inside them.
struct LegalMarkdownView: View {
    let text: String

    private enum Block {
        case heading(String)
        case paragraph(String)
        case bullet(String)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.md) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                line(for: block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var blocks: [Block] {
        text.components(separatedBy: .newlines).compactMap { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return nil }
            if trimmed.hasPrefix("## ") {
                return .heading(String(trimmed.dropFirst(3)))
            }
            if trimmed.hasPrefix("# ") {
                return .heading(String(trimmed.dropFirst(2)))
            }
            if trimmed.hasPrefix("- ") {
                return .bullet(String(trimmed.dropFirst(2)))
            }
            return .paragraph(trimmed)
        }
    }

    @ViewBuilder private func line(for block: Block) -> some View {
        switch block {
        case let .heading(text):
            Text(inline(text))
                .font(.system(.headline, design: .rounded, weight: .semibold))
                .padding(.top, Theme.spacing.sm)
        case let .paragraph(text):
            Text(inline(text))
                .font(.system(.subheadline))
        case let .bullet(text):
            HStack(alignment: .firstTextBaseline, spacing: Theme.spacing.sm) {
                Text("•")
                Text(inline(text))
            }
            .font(.system(.subheadline))
        }
    }

    private func inline(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}
