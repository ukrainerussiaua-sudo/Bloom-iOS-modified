//
//  ChatDayPillView.swift
//  Bloom
//

import SwiftUI
import UIKit

/// Drives the glass date capsule. SwiftUI owns the blur so the sticky copy can fade in and out.
@Observable
final class ChatDayPillModel {
    var title = ""
    var opacity: Double = 1
    var blur: CGFloat = 0
}

/// A Liquid Glass capsule for the date separator. The chat feed also pins one at the top.
final class ChatDayPillView: UIView {
    static let height: CGFloat = 24
    static let horizontalPadding: CGFloat = 12

    private let model = ChatDayPillModel()
    private let hosting: UIHostingController<ChatDayPillContent>
    private var visibilityTask: Task<Void, Never>?
    private var cachedWidth: CGFloat = 0

    init() {
        hosting = UIHostingController(rootView: ChatDayPillContent(model: model))
        super.init(frame: .zero)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        hosting.view.backgroundColor = .clear
        hosting.view.isUserInteractionEnabled = false
        hosting.safeAreaRegions = []
        hosting.view.frame = bounds
        hosting.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(hosting.view)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        hosting.view.frame = bounds
    }

    /// Returns the width the capsule needs for `title`.
    @discardableResult
    func configure(title: String, animated: Bool = false) -> CGFloat {
        // Called on every scroll frame with the same title: measuring the text again each time
        // is wasted work, so the width is cached until the title changes.
        guard title != model.title else { return cachedWidth }
        let width = Self.width(for: title)
        cachedWidth = width
        if animated {
            withAnimation(.smooth(duration: 0.32)) {
                model.title = title
            }
        } else {
            model.title = title
        }
        return width
    }

    func show(animated: Bool) {
        visibilityTask?.cancel()
        let wasHidden = isHidden
        isHidden = false
        guard animated else {
            model.opacity = 1
            model.blur = 0
            return
        }
        if wasHidden {
            model.opacity = 0
            model.blur = 16
        }
        visibilityTask = Task { @MainActor [weak self] in
            await Task.yield()
            guard !Task.isCancelled, let self else { return }
            withAnimation(.smooth(duration: 0.34)) {
                self.model.opacity = 1
                self.model.blur = 0
            }
        }
    }

    func hide(animated: Bool) {
        guard !isHidden else { return }
        visibilityTask?.cancel()
        guard animated else {
            model.opacity = 0
            model.blur = 16
            isHidden = true
            return
        }
        withAnimation(.smooth(duration: 0.3)) {
            model.opacity = 0
            model.blur = 16
        }
        visibilityTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(0.3))
            guard !Task.isCancelled else { return }
            self?.isHidden = true
        }
    }

    private static func width(for title: String) -> CGFloat {
        let text = ceil((title as NSString).size(withAttributes: [.font: ChatBubbleLayout.dayFont]).width)
        return text + horizontalPadding * 2
    }
}

private struct ChatDayPillContent: View {
    let model: ChatDayPillModel

    @AppStorage(ClearGlassSetting.storageKey) private var clearGlass = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(model.title)
            .id(model.title)
            .transition(.asymmetric(insertion: .dayBlur, removal: .identity))
            .font(.system(size: 13, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.colors.secondaryText)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, ChatDayPillView.horizontalPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .bloomGlass(clearGlass ? BloomGlass.clear : BloomGlass.regular, in: Capsule())
            .blur(radius: reduceMotion ? 0 : model.blur)
            .opacity(model.opacity)
    }
}

private struct ChatDayBlur: ViewModifier {
    let radius: CGFloat
    let scale: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .blur(radius: radius)
            .scaleEffect(scale)
            .opacity(opacity)
    }
}

private extension AnyTransition {
    static var dayBlur: AnyTransition {
        .modifier(
            active: ChatDayBlur(radius: 12, scale: 0.94, opacity: 0),
            identity: ChatDayBlur(radius: 0, scale: 1, opacity: 1)
        )
    }
}
