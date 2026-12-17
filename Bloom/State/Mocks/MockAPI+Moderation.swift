//
//  MockAPI+Moderation.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    extension MockAPI {
        func blockUser(id: String) async throws {
            try await Task.sleep(for: .milliseconds(150))
            blockedUserIDs.insert(id)
        }

        func unblockUser(id: String) async throws {
            try await Task.sleep(for: .milliseconds(150))
            blockedUserIDs.remove(id)
        }

        func isUserBlocked(id: String) async throws -> Bool {
            try await Task.sleep(for: .milliseconds(150))
            return blockedUserIDs.contains(id)
        }

        func reportUser(id _: String, reason _: String) async throws {
            try await Task.sleep(for: .milliseconds(150))
        }

        func deleteAccount() async throws {
            try await Task.sleep(for: .milliseconds(150))
        }
    }
#endif
