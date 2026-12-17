//
//  MockAPI+Profile.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    extension MockAPI {
        func editUser(_ request: EditRequest) async throws -> User {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()

            if request.hasUsername {
                me.username = request.username
            }
            if request.hasDisplayName {
                me.displayName = request.displayName.isEmpty ? nil : request.displayName
            }
            if request.hasDescription {
                me.description = request.description.isEmpty ? nil : request.description
            }
            onUserUpdate?(me)
            return me
        }
    }
#endif
