//
//  FingerprintTrustStore.swift
//  Bloom
//

import Foundation
import Observation

/// Trust-on-first-use records for fingerprints the user confirmed. Only public hashes are stored.
@Observable
final class FingerprintTrustStore {
    enum Status: Equatable {
        case unverified
        case verified
        case changed
    }

    static let shared = FingerprintTrustStore()

    private static let storageKey = "fingerprintTrust"

    private let defaults: UserDefaults
    private var revision = 0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func status(for userID: String, currentHex: String) -> Status {
        _ = revision
        guard let stored = records[userID], !currentHex.isEmpty else { return .unverified }
        return stored == currentHex ? .verified : .changed
    }

    func markVerified(userID: String, hex: String) {
        guard !userID.isEmpty, !hex.isEmpty else { return }
        var next = records
        next[userID] = hex
        save(next)
    }

    func reset(userID: String) {
        var next = records
        guard next.removeValue(forKey: userID) != nil else { return }
        save(next)
    }

    func clearAll() {
        defaults.removeObject(forKey: Self.storageKey)
        revision += 1
    }

    private var records: [String: String] {
        defaults.dictionary(forKey: Self.storageKey) as? [String: String] ?? [:]
    }

    private func save(_ records: [String: String]) {
        defaults.set(records, forKey: Self.storageKey)
        revision += 1
    }
}
