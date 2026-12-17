//
//  NewMessageView.swift
//  Bloom
//

import OSLog
import SwiftUI

struct NewMessageView: View {
    @Environment(Router.self) private var router
    @Environment(BloomManager.self) private var bloomManager

    @State private var users: [User] = []
    @State private var loadFailed = false
    @State private var isSearching = false
    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            content
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        ToolbarTitle(title: "New message")
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            router.dismissModal()
                        } label: {
                            Image("x.mark")
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 14, height: 14)
                                .foregroundStyle(Theme.colors.text)
                        }
                        .controlSize(.regular)
                        .accessibilityLabel("Close")
                        .accessibilityIdentifier("newMessageCloseButton")
                    }
                }
                .topVariableBlur()
                .bottomSafeAreaGradient()
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text("Search people")
                )
                .task(id: searchText) {
                    await loadUsers()
                }
        }
    }

    private var query: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @ViewBuilder
    private var content: some View {
        if query.isEmpty {
            ContentUnavailableView {
                Label {
                    Text("Find people")
                } icon: {
                    Image("magnifyingglass")
                        .renderingMode(.template)
                }
            } description: {
                Text("Start typing a name to search.")
            }
        } else if loadFailed {
            ContentUnavailableView {
                Label("Couldn't load people", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try again") {
                    Task { await loadUsers() }
                }
            }
        } else if isSearching {
            ProgressView()
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if users.isEmpty {
            ContentUnavailableView {
                Label("No people found", systemImage: "person.crop.circle.badge.questionmark")
            } description: {
                Text("Try a different search.")
            }
        } else {
            List(users, id: \.id) { user in
                NewMessageRowView(user: user) {
                    openChat(with: user)
                }
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .bloomScrollEdgeHidden()
        }
    }

    private func loadUsers() async {
        guard !query.isEmpty else {
            users = []
            loadFailed = false
            isSearching = false
            return
        }

        isSearching = true
        loadFailed = false

        do {
            try await Task.sleep(for: .milliseconds(250))
        } catch {
            return
        }

        do {
            let result = try await bloomManager.searchUsers(query)
            guard !Task.isCancelled else { return }
            users = result
            loadFailed = false
            isSearching = false
        } catch {
            guard !Task.isCancelled else { return }
            Logger.bloom.error("user list load failed: \(error, privacy: .public)")
            loadFailed = true
            isSearching = false
        }
    }

    private func openChat(with user: User) {
        Task {
            guard let chatID = await bloomManager.openChat(with: user) else { return }
            router.selectChat(id: chatID)
        }
    }
}

#if DEBUG
    #Preview {
        NewMessageView()
            .environment(Router())
            .environment(BloomManager(backend: MockAPI()))
    }
#endif
