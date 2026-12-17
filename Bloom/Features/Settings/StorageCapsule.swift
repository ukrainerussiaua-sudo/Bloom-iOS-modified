//
//  StorageCapsule.swift
//  Bloom
//

import SwiftUI

/// A liquid-glass tube whose colored fill splits the app's data between Documents and temporary files.
struct StorageCapsule: View {
    private enum Segment: Equatable {
        case documents
        case temporary
    }

    let documents: Int64
    let temporary: Int64

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fill: Double = 0
    @State private var pressed: Segment?

    var body: some View {
        VStack(spacing: Theme.spacing.md) {
            tube
            header
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Storage")
        .accessibilityValue(String(localized: "\(StorageUsage.format(total)) used"))
        .onAppear(perform: restartFill)
        .onChange(of: documents) { restartFill() }
        .onChange(of: temporary) { restartFill() }
    }

    private var tube: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Color.clear
                    .bloomGlass(.regular, in: Capsule())

                liquid(width: proxy.size.width)
                    .scaleEffect(x: fill, anchor: .leading)
            }
            .contentShape(Capsule())
            .simultaneousGesture(pressGesture(width: proxy.size.width))
        }
        .frame(height: SettingsLayout.storageTubeHeight)
    }

    private var header: some View {
        VStack(spacing: Theme.spacing.xxs) {
            Text(StorageUsage.format(total))
                .font(.system(
                    size: SettingsLayout.storageTubeTotalFontSize,
                    weight: .semibold,
                    design: .rounded
                ))
                .foregroundStyle(Theme.colors.text)
                .contentTransition(.numericText())

            Text("Used")
                .font(.system(
                    size: SettingsLayout.storageTubeCaptionFontSize,
                    weight: .medium,
                    design: .rounded
                ))
                .foregroundStyle(Theme.colors.secondaryText)
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.4), value: total)
    }

    private func pressGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                pressed = segment(at: value.location.x, width: width)
            }
            .onEnded { _ in
                pressed = nil
            }
    }

    private func liquid(width: CGFloat) -> some View {
        let inner = max(width - SettingsLayout.storageTubeInset * 2, 0)
        let usable = max(inner - segmentSpacing, 0)

        return HStack(spacing: segmentSpacing) {
            if documents > 0 {
                segment(.documents, color: Theme.colors.primary, width: usable * share(documents))
            }
            if temporary > 0 {
                segment(.temporary, color: Theme.colors.orange, width: usable * share(temporary))
            }
        }
        .padding(SettingsLayout.storageTubeInset)
        .frame(width: width, height: SettingsLayout.storageTubeHeight)
        .animation(.smooth(duration: 0.15), value: pressed)
    }

    private func segment(_ segment: Segment, color: Color, width: CGFloat) -> some View {
        Capsule()
            .fill(color)
            .overlay {
                Capsule()
                    .fill(Theme.colors.white.opacity(
                        pressed == segment ? SettingsLayout.storageTubeHighlightOpacity : 0
                    ))
            }
            .frame(width: width)
    }

    private func segment(at position: CGFloat, width: CGFloat) -> Segment? {
        guard total > 0 else { return nil }

        let inner = max(width - SettingsLayout.storageTubeInset * 2, 0)
        let usable = max(inner - segmentSpacing, 0)
        let boundary = SettingsLayout.storageTubeInset + usable * share(documents) + segmentSpacing / 2

        if documents > 0, position < boundary {
            return .documents
        }
        return temporary > 0 ? .temporary : .documents
    }

    private var segmentSpacing: CGFloat {
        documents > 0 && temporary > 0 ? SettingsLayout.storageTubeGap : 0
    }

    private func share(_ value: Int64) -> CGFloat {
        total > 0 ? CGFloat(Double(value) / Double(total)) : 0
    }

    private var total: Int64 {
        max(documents + temporary, 0)
    }

    private func restartFill() {
        guard !reduceMotion else {
            fill = 1
            return
        }
        fill = 0
        withAnimation(.spring(duration: SettingsLayout.storageTubeFillDuration, bounce: 0.1)) {
            fill = 1
        }
    }
}

#if DEBUG
    #Preview {
        StorageCapsule(documents: 24_000_000, temporary: 9_000_000)
            .padding()
            .background(Theme.colors.background)
    }
#endif
