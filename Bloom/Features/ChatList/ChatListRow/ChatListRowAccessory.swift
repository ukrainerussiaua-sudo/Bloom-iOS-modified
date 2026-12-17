//
//  ChatListRowAccessory.swift
//  Bloom
//

import SwiftUI

/// The trailing slot of a chat row: an unread badge, or the chat bubble's receipt ticks.
struct ChatListRowAccessory: View {
    enum Receipt: Equatable {
        case sending
        case sent
        case read
    }

    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let unreadCount: Int
    let receipt: Receipt?

    private enum Layout {
        static let badgeSize: CGFloat = 20
        static let badgeInset: CGFloat = Theme.spacing.micro
        static let receiptSize: CGFloat = 22
        static let checkSize: CGFloat = 15
        static let checkInset: CGFloat = 2
        static let checkOverlap: CGFloat = 8
        static let checkOffset: CGFloat = checkOverlap / 2
        static let checkStroke: CGFloat = 2.2 * (checkSize / 12)
        static let cutoutStroke: CGFloat = 3.2 * (checkSize / 12)
        static let singleTickShift: CGFloat = -2.5
    }

    private var accent: AppAccent {
        AppAccent(rawValue: accentRaw) ?? .blue
    }

    private var secondDrawn: Bool {
        receipt == .read
    }

    private var tickShift: CGFloat {
        receipt == .sent ? Layout.singleTickShift : 0
    }

    var body: some View {
        if let receipt {
            receiptView(receipt)
                .accessibilityLabel(label(for: receipt))
        } else if unreadCount > 0 {
            Text("\(unreadCount)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.colors.white)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, Layout.badgeInset)
                .frame(minWidth: Layout.badgeSize, minHeight: Layout.badgeSize, maxHeight: Layout.badgeSize)
                .background(Theme.colors.primary, in: Capsule())
                .accessibilityLabel(Text("Unread: \(unreadCount)"))
        }
    }

    private func receiptView(_ receipt: Receipt) -> some View {
        ZStack(alignment: .trailing) {
            if receipt == .sending {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(accent.color)
                    .scaleEffect(0.55)
            } else {
                ticks(cutout: receipt == .read)
            }
        }
        .frame(width: Layout.receiptSize, height: Layout.receiptSize, alignment: .trailing)
    }

    private func ticks(cutout: Bool) -> some View {
        ZStack(alignment: .trailing) {
            tick(drawn: secondDrawn, cutout: false)
                .offset(x: -Layout.checkOffset)
            tick(drawn: true, cutout: cutout)
        }
        .frame(
            width: Layout.checkSize * 2 - Layout.checkOverlap,
            height: Layout.checkSize,
            alignment: .trailing
        )
        .padding(.trailing, Layout.checkInset)
        .offset(x: tickShift)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 1), value: receipt)
    }

    @ViewBuilder
    private func tick(drawn: Bool, cutout: Bool) -> some View {
        let image = Image("checkmark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(accent.color)
            .frame(width: Layout.checkSize, height: Layout.checkSize)
            .mask(
                ChatStatusCheckShape()
                    .trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(style: StrokeStyle(lineWidth: Layout.checkStroke, lineCap: .round, lineJoin: .round))
            )
        if cutout {
            image.mask(cutoutMask)
        } else {
            image
        }
    }

    private var cutoutMask: some View {
        ZStack {
            Rectangle().fill(.white)
            ChatStatusCheckShape()
                .trim(from: 0, to: secondDrawn ? 1 : 0)
                .stroke(style: StrokeStyle(lineWidth: Layout.cutoutStroke, lineCap: .round, lineJoin: .round))
                .offset(x: -Layout.checkOffset)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
    }

    private func label(for receipt: Receipt) -> Text {
        switch receipt {
        case .sending: Text("Sending…")
        case .sent: Text("Sent")
        case .read: Text("Read")
        }
    }
}
