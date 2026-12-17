//
//  ChatContextMenuModel.swift
//  Bloom
//

import OSLog
import SwiftUI
import UIKit

/// Owns the transparent overlay window and the state of the lifted chat menu.
@Observable
@MainActor
final class ChatContextMenuModel {
    private(set) var item: MessageItem?
    private(set) var anchor: CGRect = .zero
    private(set) var bounds: CGRect = .zero
    private(set) var safeArea: UIEdgeInsets = .zero
    private(set) var actions = ChatMenuActions()
    private(set) var isDismissing = false
    private(set) var reactions: [Int: String] = [:]
    var configuration = ChatMenuConfiguration()

    /// Where the row's bubble sits now. The return flight aims at the live frame, because the list
    /// can shift while the menu is open and the lift-time anchor would land on the old spot.
    @ObservationIgnored var anchorProvider: ((MessageItem) -> CGRect?)?

    @ObservationIgnored private var window: UIWindow?
    @ObservationIgnored private var host: UIHostingController<AnyView>?
    @ObservationIgnored private var pendingAction: (() -> Void)?
    @ObservationIgnored private let ref = ChatContextMenuModelRef()

    deinit {
        guard Thread.isMainThread else { return }
        MainActor.assumeIsolated {
            window?.isHidden = true
            window?.rootViewController = nil
            window?.windowScene = nil
        }
    }

    var liftedRenderID: UUID? {
        item?.renderID
    }

    func present(item: MessageItem, anchor: CGRect, actions: ChatMenuActions) {
        guard anchor.width > 0, anchor.height > 0 else { return }
        guard let scene = activeScene else {
            Logger.bloom.error("chat menu: no active window scene")
            return
        }

        self.item = item
        self.anchor = anchor
        anchorProvider = nil
        self.actions = actions
        if #available(iOS 26.0, *) {
            bounds = scene.effectiveGeometry.coordinateSpace.bounds
        } else {
            bounds = scene.coordinateSpace.bounds
        }
        safeArea = scene.keyWindowInsets
        pendingAction = nil
        isDismissing = false

        let window = ensureWindow(in: scene)
        window.frame = bounds
        window.isUserInteractionEnabled = true
        window.isHidden = false
        ChatMenuHaptics.lift()
    }

    func dismiss() {
        guard let item, !isDismissing else { return }
        if let current = anchorProvider?(item) {
            anchor = current
        }
        isDismissing = true
    }

    func dismissImmediately() {
        pendingAction = nil
        isDismissing = false
        item = nil
        window?.isHidden = true
        window?.rootViewController = nil
        window?.windowScene = nil
        window = nil
        host = nil
    }

    /// Runs after the return spring. The row un-hides and the overlay empties in the same update, so no
    /// frame shows both or neither; the window itself is hidden a beat later, once it draws nothing.
    func finishDismiss() {
        isDismissing = false
        let action = pendingAction
        pendingAction = nil
        item = nil
        window?.isUserInteractionEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            guard let self, item == nil, !isDismissing else { return }
            window?.isHidden = true
        }
        action?()
    }

    func react(_ reaction: String) {
        guard let item else { return }
        reactions[item.id] = reactions[item.id] == reaction ? nil : reaction
        ChatMenuHaptics.select()
        dismiss()
    }

    func run(_ action: @escaping () -> Void) {
        pendingAction = action
        ChatMenuHaptics.action()
        dismiss()
    }

    private var activeScene: UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
    }

    /// The overlay lives in its own window, so it does not inherit the app's accent or color scheme.
    private var accent: AppAccent {
        AppAccent(rawValue: UserDefaults.standard.string(forKey: AppAccent.storageKey) ?? "") ?? .blue
    }

    private var interfaceStyle: UIUserInterfaceStyle {
        switch AppearanceMode(rawValue: UserDefaults.standard.string(forKey: AppearanceMode.storageKey) ?? "") {
        case .light: .light
        case .dark: .dark
        default: .unspecified
        }
    }

    private func ensureWindow(in scene: UIWindowScene) -> UIWindow {
        let window: UIWindow
        if let existing = self.window {
            window = existing
        } else {
            window = UIWindow(windowScene: scene)
            window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 1)
            window.backgroundColor = .clear
            window.isHidden = true
            self.window = window
        }

        ref.model = self
        window.overrideUserInterfaceStyle = interfaceStyle
        updateHost(in: window)
        return window
    }

    private func updateHost(in window: UIWindow) {
        let root = AnyView(
            ChatContextMenuRootView(ref: ref)
                .accentColor(accent.color)
                .tint(accent.color)
        )
        if let host {
            host.rootView = root
        } else {
            let host = UIHostingController(rootView: root)
            host.view.backgroundColor = .clear
            window.rootViewController = host
            self.host = host
        }
    }
}

/// The overlay window keeps its hosting view alive; a weak back-reference stops the cycle.
@MainActor
final class ChatContextMenuModelRef {
    weak var model: ChatContextMenuModel?
}

private extension UIWindowScene {
    var keyWindowInsets: UIEdgeInsets {
        (windows.first { $0.isKeyWindow } ?? windows.first)?.safeAreaInsets ?? .zero
    }
}
