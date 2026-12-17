//
//  ProfileEditField.swift
//  Bloom
//

import SwiftUI

/// One editable row of the profile editor: an optional leading mark, the field, and trailing extras.
struct ProfileEditField: View {
    let prompt: LocalizedStringKey
    @Binding var text: String
    var prefix: String?
    var counter: Int?
    var isClearable = false
    var isUsername = false
    var isMultiline = false

    var body: some View {
        HStack(alignment: isMultiline ? .top : .center, spacing: Theme.spacing.xs) {
            if let prefix {
                Text(prefix)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.colors.secondaryText)
            }

            TextField(prompt, text: $text, axis: isMultiline ? .vertical : .horizontal)
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.colors.text)
                .textInputAutocapitalization(isUsername ? .never : .sentences)
                .autocorrectionDisabled(isUsername)
                .lineLimit(isMultiline ? 1 ... 6 : 1 ... 1)

            if let counter {
                Text(verbatim: "\(counter)")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.colors.secondaryText)
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .padding(.top, isMultiline ? Theme.spacing.xxs : 0)
            }

            if isClearable, !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image("x.mark.circle")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(Theme.colors.secondaryText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Clear"))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Theme.spacing.md)
        .padding(.horizontal, Theme.spacing.lg)
        .frame(minHeight: 52)
        .animation(.smooth, value: counter)
    }
}
