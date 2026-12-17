//
//  ContentView.swift
//  Bloom
//
//  Created by Аскольд on 10.08.2026.
//

import Foundation
import OSLog
import SwiftUI
import UIKit
import UserNotifications

struct ContentView: View {
    @State private var router = Router()

    var body: some View {
        MainTabView()
            .sheet(
                item: $router.presentedSheet,
                onDismiss: { router.pushPendingRouteIfNeeded() },
                content: sheetContent
            )
            .environment(router)
            .onAppear {
                router.pushPendingRouteIfNeeded()
            }
            .task {
                openPendingChat()
                await requestPushAuthorization()

                for await _ in NotificationCenter.default.notifications(named: .openChatFromPush) {
                    openPendingChat()
                }
            }
    }

    private func openPendingChat() {
        guard let chatID = PushNotificationCoordinator.shared.consumePendingChatID() else { return }
        router.openChatFromPush(id: chatID)
    }

    private func requestPushAuthorization() async {
        guard AppMode.current.allowsRealAPI else { return }
        let center = UNUserNotificationCenter.current()
        guard await center.notificationSettings().authorizationStatus == .notDetermined else {
            return
        }
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            if granted {
                UIApplication.shared.registerForRemoteNotifications()
            }
        } catch {
            Logger.bloom.error("notification authorization failed: \(error, privacy: .public)")
        }
    }

    @ViewBuilder
    private func sheetContent(_ modal: ModalRoute) -> some View {
        switch modal {
        case .newMessage:
            NewMessageView()
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
        case let .mnemonicQuiz(phrase):
            AuthMnemonicQuizView(phrase: phrase) {
                router.dismissModal()
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.hidden)
            .presentationBackground(Theme.colors.background)
        case let .chatExport(chatID):
            ChatExportView(chatID: chatID)
                .presentationDragIndicator(.hidden)
                .presentationBackground(Theme.colors.secondaryBackground)
        case let .forward(messageID):
            ChatForwardView(messageID: messageID)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
                .presentationBackground(Theme.colors.secondaryBackground)
        case let .legalDocument(document):
            legalDocumentSheet(document)
        }
    }

    private func legalDocumentSheet(_ document: LegalDocument) -> some View {
        LegalDocumentView(document: document)
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
            .presentationBackground(Theme.colors.secondaryBackground)
    }
}
