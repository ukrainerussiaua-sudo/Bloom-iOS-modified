//
//  MainTabView.swift
//  Bloom
//

import SwiftUI
import UIKit

struct MainTabView: View {
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Namespace private var profileZoom

    /// DEBUG probe: opens Storage directly so it can be screenshotted on the device.
    private static var opensStorageProbe: Bool {
        #if DEBUG
            ProcessInfo.processInfo.arguments.contains("-OpenMockStorage")
        #else
            false
        #endif
    }

    var body: some View {
        @Bindable var router = router

        TabView(selection: $router.selectedTab) {
            NavigationStack(path: $router.path) {
                ChatListView()
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .chatList:
                            ChatListView()
                        case let .chat(id):
                            ChatView(chatId: id, profileZoom: profileZoom)
                        case let .profile(id):
                            ProfileView(userID: id, fingerprintDestination: .chat)
                                .navigationTransition(.zoom(sourceID: id, in: profileZoom))
                        case let .fingerprint(userID):
                            FingerprintVerifyView(userID: userID)
                        }
                    }
            }
            .toolbar(router.path.isEmpty ? .visible : .hidden, for: .tabBar)
            .animation(reduceMotion ? nil : .smooth(duration: 0.235), value: router.path.isEmpty)
            .tabItem {
                tabIcon("chat.bubbles", label: "Chats")
            }
            .tag(AppTab.chats)

            NavigationStack {
                if Self.opensStorageProbe {
                    SettingsStorageView()
                } else {
                    SettingsView()
                }
            }
            .tabItem {
                tabIcon("gear", label: "Settings")
            }
            .tag(AppTab.settings)
        }
        .tint(Theme.colors.primary)
        .onAppear {
            if Self.opensStorageProbe {
                router.selectedTab = .settings
            }
        }
    }

    /// Icons only, 32 pt: the tab bar carries no labels.
    private func tabIcon(_ name: String, label: LocalizedStringKey) -> some View {
        Image(uiImage: Self.tabImages[name] ?? Self.renderTabImage(name))
            .accessibilityLabel(label)
    }

    /// A tab item draws its image at the natural size, so each icon is rendered at 32 pt once:
    /// `body` runs on every state change and rebuilding these bitmaps there costs a full redraw.
    private static let tabImages: [String: UIImage] = ["chat.bubbles", "gear"].reduce(into: [String: UIImage]()) {
        $0[$1] = renderTabImage($1)
    }

    private static func renderTabImage(_ name: String) -> UIImage {
        let size = CGSize(width: 32, height: 32)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            UIImage(named: name)?.draw(in: CGRect(origin: .zero, size: size))
        }
        return image.withRenderingMode(.alwaysTemplate)
    }
}

#if DEBUG
    #Preview {
        MainTabView()
            .environment(Router())
            .environment(AppState())
            .environment(BloomManager(backend: MockAPI()))
    }
#endif
