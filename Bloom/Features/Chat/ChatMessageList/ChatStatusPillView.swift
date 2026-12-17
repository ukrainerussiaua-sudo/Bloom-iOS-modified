//
//  ChatStatusPillView.swift
//  Bloom
//

import SwiftUI

/// The 21 pt Liquid Glass receipt in a bubble's bottom-right corner. SwiftUI draws the pill;
/// the UIKit list only hosts it.
struct ChatStatusPillView: View {
    let model: ChatStatusPillModel

    @AppStorage(ClearGlassSetting.storageKey) private var clearGlass = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let size = ChatBubbleLayout.statusPillSize
    private static let checkSize: CGFloat = 12
    private static let checkInset: CGFloat = 2
    private static let checkOverlap: CGFloat = 8

    static let hitSize: CGFloat = 36
    static let hostWidth: CGFloat = 120
    static let hostHeight: CGFloat = 180
    static let rightInset: CGFloat = 110
    static let bottomInset: CGFloat = 31
    static let expandedHeight: CGFloat = 29

    var body: some View {
        let width = model.expandedWidth
        let collapsed = model.collapsedSize
        let visibleWidth = model.isExpanded ? width : collapsed
        let height = model.isExpanded ? model.expandedHeight : collapsed
        let hitInset = max(0, (Self.hitSize - visibleWidth) / 2)
        let hitY = Self.bottomInset - height - (Self.hitSize - height) / 2
        let hitX = Self.rightInset - visibleWidth - hitInset
        let pillX = Self.rightInset - width
        let pillY = Self.bottomInset - height
        let anchorX = width > 0 ? (width - 10.5) / width : 1
        let morphX = model.morphOffset.x * (1 - model.morphProgress)
        let morphY = model.morphOffset.y * (1 - model.morphProgress)

        ZStack(alignment: .topLeading) {
            pill(width: width, visibleWidth: visibleWidth, height: height)
                .modifier(
                    ChatStatusPillFlight(
                        progress: reduceMotion ? 1 : model.flightProgress,
                        scaleProgress: reduceMotion ? 1 : model.scaleProgress,
                        rise: reduceMotion ? 0 : model.rise,
                        scale: 0.6,
                        anchorX: anchorX
                    )
                )
                .offset(x: pillX + morphX, y: pillY + morphY)
                .blur(radius: reduceMotion ? 0 : model.blur)
                .opacity(model.opacity)
                .allowsHitTesting(false)

            hitTarget(width: visibleWidth + hitInset * 2)
                .offset(x: hitX, y: hitY)
        }
        .frame(width: Self.hostWidth, height: Self.hostHeight, alignment: .topLeading)
    }

    private func pill(width: CGFloat, visibleWidth: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .trailing) {
            if model.isExpanded {
                expandedLabel
                    .transition(.blurReplace)
            } else {
                collapsedContent
                    .transition(.blurReplace)
            }
        }
        .frame(width: width, height: height, alignment: .trailing)
        .bloomGlass(
            (clearGlass ? BloomGlass.clear : BloomGlass.regular).interactive().tint(tint),
            in: Capsule()
        )
        .mask(ChatStatusPillMask(width: visibleWidth))
    }

    private var collapsedContent: some View {
        ZStack(alignment: .trailing) {
            ticks
            if model.phase == .sending {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(model.accent.contentColor)
                    .scaleEffect(0.55)
                    .frame(width: model.collapsedSize, height: model.collapsedSize)
            }
        }
    }

    private var expandedLabel: some View {
        Text(model.expandedText)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(model.accent.contentColor)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 10)
    }

    private var tint: Color {
        let base = model.accent.color
        guard model.phase != .read else { return base.opacity(0.5) }
        return base.desaturatedHSL(by: 0.5).opacity(0.5)
    }

    private var ticks: some View {
        ZStack(alignment: .trailing) {
            tick(drawn: model.secondDrawn, cutout: false)
                .offset(x: -4)
            tick(drawn: model.firstDrawn, cutout: model.phase == .read)
        }
        .frame(width: Self.checkSize * 2 - Self.checkOverlap, height: Self.checkSize, alignment: .trailing)
        .padding(.trailing, Self.checkInset)
        .offset(x: model.tickShift)
    }

    @ViewBuilder
    private func tick(drawn: Bool, cutout: Bool) -> some View {
        let image = Image("checkmark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(model.accent.contentColor)
            .frame(width: Self.checkSize, height: Self.checkSize)
            .mask(
                ChatStatusCheckShape()
                    .trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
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
                .trim(from: 0, to: model.secondDrawn ? 1 : 0)
                .stroke(style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                .offset(x: -4)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
    }

    private func hitTarget(width: CGFloat) -> some View {
        Color.clear
            .frame(width: width, height: Self.hitSize)
            .contentShape(Rectangle())
            .onTapGesture { model.tap() }
            .allowsHitTesting(model.isInteractive)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(model.isExpanded ? model.expandedText : model.text))
            .accessibilityAddTraits(model.phase == .read ? .isButton : AccessibilityTraits())
            .accessibilityAction { model.tap() }
    }
}

/// The pill's flight: a scale from its trailing edge plus the exit orbit. The appearance keeps
/// the offset at zero and rides the host with the bubble, so there is no second travel to desync.
private struct ChatStatusPillFlight: ViewModifier, Animatable {
    var progress: CGFloat
    var scaleProgress: CGFloat
    let rise: CGFloat
    let scale: CGFloat
    let anchorX: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(progress, scaleProgress) }
        set {
            progress = newValue.first
            scaleProgress = newValue.second
        }
    }

    func body(content: Content) -> some View {
        let point = orbitPoint(progress)
        content
            .scaleEffect(scale + (1 - scale) * scaleProgress, anchor: UnitPoint(x: anchorX, y: 0.5))
            .offset(x: point.x, y: point.y)
    }

    /// A cubic arc around the bubble's bottom corner: up from under the message, then into place.
    /// Reversing `progress` (1 → 0) retraces the same orbit for the exit.
    private func orbitPoint(_ fraction: CGFloat) -> CGPoint {
        let remaining = 1 - fraction
        let start = CGPoint(x: 0, y: rise)
        let first = CGPoint(x: 0, y: rise * 0.6)
        let second = CGPoint(x: 18, y: 18)
        let startWeight = remaining * remaining * remaining
        let firstWeight = 3 * remaining * remaining * fraction
        let secondWeight = 3 * remaining * fraction * fraction
        return CGPoint(
            x: startWeight * start.x + firstWeight * first.x + secondWeight * second.x,
            y: startWeight * start.y + firstWeight * first.y + secondWeight * second.y
        )
    }
}

/// A capsule anchored at the trailing edge, so the pill grows leftwards.
private struct ChatStatusPillMask: Shape {
    var width: CGFloat

    var animatableData: CGFloat {
        get { width }
        set { width = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let visible = min(max(width, 0), rect.width)
        let capsule = CGRect(x: rect.maxX - visible, y: rect.minY, width: visible, height: rect.height)
        return Path(roundedRect: capsule, cornerRadius: rect.height / 2)
    }
}

/// The tick path from `checkmark.imageset`, used as a stroked reveal mask.
struct ChatStatusCheckShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.13, y: rect.minY + rect.height * 0.53))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.minY + rect.height * 0.78))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.88, y: rect.minY + rect.height * 0.21))
        return path
    }
}
