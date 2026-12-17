import SwiftUI

struct ChatPresenceText: View {
    let isOnline: Bool
    let isTyping: Bool
    let lastSeenAt: Date?
    var fontSize: CGFloat = 15
    var color: Color?

    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var accent: AppAccent {
        AppAccent(rawValue: accentRaw) ?? .blue
    }

    /// "typing…" and "last seen" stay secondary; only an idle online peer gets the accent.
    private var isOnlineIdle: Bool {
        isOnline && !isTyping
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let title = title(at: context.date)

            ZStack(alignment: .leading) {
                Text(title)
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    // The monochrome accent is the text color, so "Online" keeps full contrast
                    // above the secondary instead of blending into it.
                    .foregroundStyle(color ?? (isOnlineIdle ? accent.color : Theme.colors.secondaryText))
                    .lineLimit(1)
                    .id(title)
                    .transition(swap)
            }
            .animation(.smooth(duration: 0.235), value: title)
        }
    }

    private var swap: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .opacity
                .combined(with: .offset(y: -Theme.spacing.md))
                .combined(with: .blur(radius: 4)),
            removal: .opacity
                .combined(with: .offset(y: Theme.spacing.md))
                .combined(with: .blur(radius: 4))
        )
    }

    private func title(at date: Date) -> String {
        if isTyping {
            return String(localized: "typing…")
        }
        if isOnline {
            return String(localized: "Online")
        }
        guard let lastSeenAt else {
            return String(localized: "Last seen recently")
        }
        if lastSeenAt > date.addingTimeInterval(-60) {
            return String(localized: "Last seen recently")
        }
        return String(localized: "Last seen \(shortAgo(for: date.timeIntervalSince(lastSeenAt))) ago")
    }

    /// "8 min", "2 hr": the status line stays short in every language.
    private func shortAgo(for interval: TimeInterval) -> String {
        Self.agoFormatter.string(from: interval) ?? ""
    }

    /// Built once: this text redraws every 30 s and on every chat list row.
    private static let agoFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.minute, .hour, .day]
        formatter.maximumUnitCount = 1
        formatter.unitsStyle = .abbreviated
        return formatter
    }()
}
