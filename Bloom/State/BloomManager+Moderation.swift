//
//  BloomManager+Moderation.swift
//  Bloom
//

import OSLog

extension BloomManager {
    @discardableResult
    func blockUser(id: String) async -> Bool {
        do {
            try await backend.blockUser(id: id)
            return true
        } catch {
            Logger.bloom.error("block user failed: \(error, privacy: .public)")
            return false
        }
    }

    @discardableResult
    func unblockUser(id: String) async -> Bool {
        do {
            try await backend.unblockUser(id: id)
            return true
        } catch {
            Logger.bloom.error("unblock user failed: \(error, privacy: .public)")
            return false
        }
    }

    func isUserBlocked(id: String) async -> Bool {
        do {
            return try await backend.isUserBlocked(id: id)
        } catch {
            Logger.bloom.error("blocked state load failed: \(error, privacy: .public)")
            return false
        }
    }

    @discardableResult
    func reportUser(id: String, reason: String) async -> Bool {
        do {
            try await backend.reportUser(id: id, reason: reason)
            return true
        } catch {
            Logger.bloom.error("report user failed: \(error, privacy: .public)")
            return false
        }
    }

    @discardableResult
    func deleteAccount() async -> Bool {
        do {
            try await backend.deleteAccount()
        } catch {
            Logger.bloom.error("delete account failed: \(error, privacy: .public)")
            return false
        }
        backend.clearRecoveryKey()
        await logout()
        return true
    }
}
