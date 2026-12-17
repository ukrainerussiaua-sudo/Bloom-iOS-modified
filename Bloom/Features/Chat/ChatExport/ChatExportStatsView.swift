//
//  ChatExportStatsView.swift
//  Bloom
//

import SwiftUI

/// The format picker and the export numbers under the hero illustration.
struct ChatExportStatsView: View {
    @Binding var format: ChatExportFormat
    let messageCount: Int?
    let fileSize: Int?
    let status: LocalizedStringKey?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.xxxl) {
            HStack(spacing: Theme.spacing.sm) {
                label("Export format:")
                formatMenu
            }
            row("Estimated size:", value: sizeText)
            row("Messages count:", value: messageCount?.formatted() ?? "—")
            if let status {
                Text(status)
                    .font(.system(size: 15, weight: .regular, design: .rounded))
                    .foregroundStyle(Theme.colors.secondaryText)
            }
        }
    }

    private var sizeText: String {
        guard let fileSize else { return "—" }
        let size = Int64(fileSize).formatted(.byteCount(style: .file))
        let kilobytes = (fileSize / 1024).formatted()
        return "\(size) (\(kilobytes) KB)"
    }

    private var formatMenu: some View {
        Menu {
            ForEach(ChatExportFormat.allCases) { option in
                Button {
                    format = option
                } label: {
                    if option == format {
                        Label(option.title, image: "checkmark")
                    } else {
                        Text(option.title)
                    }
                }
            }
        } label: {
            HStack(spacing: Theme.spacing.xs) {
                Text(format.title)
                Image("chevron.up.chevron.down")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 10, height: 10)
            }
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.colors.text)
            .padding(.horizontal, Theme.spacing.md)
            .padding(.vertical, Theme.spacing.xs)
            .background(Theme.colors.pressable, in: Capsule())
        }
    }

    private func label(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold, design: .rounded))
    }

    private func row(_ title: LocalizedStringKey, value: String) -> some View {
        HStack(spacing: Theme.spacing.sm) {
            label(title)
            Text(verbatim: value)
                .font(.system(size: 15, weight: .regular, design: .rounded))
        }
    }
}
