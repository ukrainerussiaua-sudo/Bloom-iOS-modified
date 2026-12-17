//
//  MnemonicPhrase.swift
//  Bloom
//

import Bip39
import Foundation

/// Validation for the 12-word login phrase.
enum MnemonicPhrase {
    enum ConversionError: LocalizedError {
        case invalidPhrase
        case invalidKey

        var errorDescription: String? {
            switch self {
            case .invalidPhrase: return "The recovery phrase is invalid."
            case .invalidKey: return "The recovery key is invalid."
            }
        }
    }

    static let wordCount = 12

    /// Trims and lowercases every word. The Bip39 word list compares exact
    /// strings, so the normalisation has to happen before validation.
    static func normalize(_ words: [String]) -> [String] {
        words.map {
            $0.precomposedStringWithCompatibilityMapping
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
        }
    }

    /// Splits pasted text on any whitespace run.
    static func words(from text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    struct PasteResult {
        let words: [String]
        let focus: Int?
    }

    /// A paste carries several words in one change; a completed word carries a trailing space.
    /// Returns nil for ordinary typing inside a single field.
    static func paste(_ text: String, into current: [String], at index: Int) -> PasteResult? {
        let parts = words(from: text)
        if parts.count > 1 {
            var updated = current
            let start = parts.count >= wordCount ? 0 : index
            for offset in parts.indices where start + offset < updated.count {
                updated[start + offset] = parts[offset]
            }
            return PasteResult(
                words: updated,
                focus: updated.indices.first { $0 >= start && updated[$0].isEmpty }
            )
        }

        guard parts.count == 1, text.last?.isWhitespace == true, current.indices.contains(index) else {
            return nil
        }
        var updated = current
        updated[index] = parts[0]
        return PasteResult(words: updated, focus: index + 1 < updated.count ? index + 1 : nil)
    }

    static func isValid(_ words: [String]) -> Bool {
        let normalized = normalize(words)
        guard normalized.count == wordCount, !normalized.contains(where: \.isEmpty) else {
            return false
        }
        return Mnemonic.isValid(phrase: normalized)
    }

    static func phrase(from words: [String]) -> String {
        normalize(words).joined(separator: " ")
    }

    static func rawKey(from phrase: String) throws -> String {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)

        if !trimmed.contains(where: \.isWhitespace) {
            let key = trimmed.lowercased()
            guard key.count.isMultiple(of: 2), key.allSatisfy(\.isHexDigit) else {
                throw ConversionError.invalidKey
            }
            return key
        }

        let normalized = normalize(words(from: trimmed))
        guard isValid(normalized) else {
            throw ConversionError.invalidPhrase
        }

        let mnemonic = try Mnemonic(mnemonic: normalized)
        return mnemonic.entropy.map { String(format: "%02x", $0) }.joined()
    }

    static func phrase(fromRawKey rawKey: String) throws -> String {
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.contains(where: \.isWhitespace) {
            return phrase(from: words(from: trimmed))
        }

        let key = trimmed.lowercased()
        guard key.count.isMultiple(of: 2), key.allSatisfy(\.isHexDigit) else {
            throw ConversionError.invalidKey
        }

        let entropy = key.hexToBytes()
        guard !entropy.isEmpty else {
            throw ConversionError.invalidKey
        }

        let mnemonic = try Mnemonic(entropy: entropy)
        return mnemonic.mnemonic().joined(separator: " ")
    }
}
