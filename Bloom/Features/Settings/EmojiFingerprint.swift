//
//  EmojiFingerprint.swift
//  Bloom
//

import CryptoKit
import Foundation

/// A short emoji fingerprint of the public keys, so two devices can compare them by eye.
enum EmojiFingerprint {
    static let length = 5

    /// 300 single, visually distinct emoji: no near-identical faces, moon phases, clock
    /// faces, colour shapes, flags, keycaps or joined sequences.
    static let palette = [
        "🐶", "🐱", "🐹", "🐰", "🦊", "🐻", "🐼", "🐨", "🐯",
        "🦁", "🐮", "🐷", "🐸", "🐵", "🦍", "🐘", "🦛", "🦏",
        "🦒", "🦘", "🦬", "🐎", "🐑", "🦙", "🐐", "🦌", "🐿️",
        "🦔", "🦦", "🦥", "🦫", "🦨", "🦡", "🦇", "🐺", "🐗",
        "🦄", "🦖", "🦕", "🐊", "🐢", "🦎", "🐍", "🦂", "🕷️",
        "🦗", "🦟", "🐞", "🐜", "🦋", "🐛", "🐌", "🪱", "🐝",
        "🐙", "🦑", "🦐", "🦞", "🦀", "🐡", "🐟", "🐬", "🐳",
        "🦈", "🦭", "🐚", "🪸", "🦩", "🦢", "🦜", "🦚", "🦃",
        "🐓", "🦆", "🦅", "🦉", "🐧", "🕊️", "🪼", "🦠", "🍐",
        "🍊", "🍋", "🍌", "🍉", "🍇", "🍓", "🫐", "🍒", "🍑",
        "🥭", "🍍", "🥥", "🥝", "🍅", "🍆", "🥑", "🥦", "🥒",
        "🌶️", "🫑", "🌽", "🥕", "🧄", "🧅", "🥔", "🍠", "🥐",
        "🍞", "🥨", "🧀", "🥚", "🍳", "🥞", "🥓", "🥩", "🍗",
        "🌭", "🍔", "🍟", "🍕", "🥪", "🌮", "🌯", "🥗", "🍝",
        "🍜", "🍲", "🍛", "🍣", "🍱", "🥟", "🍤", "🍙", "🍚",
        "🍢", "🍨", "🍦", "🥧", "🧁", "🍰", "🎂", "🍭", "🍫",
        "🍿", "🍩", "🍪", "🌰", "🍯", "🥛", "☕️", "🍵", "🧃",
        "🥤", "🧋", "🍶", "🍺", "🥂", "🍷", "🍸", "🍹", "🍾",
        "🫖", "🌍", "🌋", "🗻", "🏝️", "🌅", "🎆", "🌌", "⭐️",
        "✨", "☄️", "🪐", "🌈", "☀️", "⛈️", "❄️", "💨", "🌪️",
        "🌊", "💦", "🔥", "💥", "🌵", "🌲", "🌳", "🌴", "🌱",
        "🎋", "🍁", "🌾", "🌻", "🌹", "🌷", "🪷", "💐", "🪴",
        "🪨", "🚗", "🚌", "🚑", "🚒", "🚚", "🚜", "🚲", "🛵",
        "🏍️", "🛺", "✈️", "🛰️", "🚀", "🛸", "🚁", "⛵️", "🚢",
        "⚓️", "🗺️", "🧭", "🏰", "🗼", "🗽", "🕌", "⛩️", "📱",
        "💻", "⌨️", "🕹️", "💾", "📷", "📹", "☎️", "📺", "📻",
        "🔋", "💡", "🪙", "💰", "💳", "✉️", "📦", "📮", "✏️",
        "💼", "📅", "🔨", "🪓", "⛏️", "🔧", "🔩", "⚙️", "⚖️",
        "🦯", "🔗", "⛓️", "🧰", "🧪", "🧬", "🔬", "🔭", "💉",
        "💊", "🩹", "🩺", "🎵", "🎤", "🎧", "🎷", "🎸", "🎹",
        "🎺", "🎻", "🥁", "⚽️", "🏀", "🏈", "⚾️", "🎱", "🏆",
        "🎲", "🎯", "🎳", "🎮", "🧩", "🧸", "🪩", "💎", "👑",
        "🎓", "🪄", "🪅", "🪆", "🪑", "🪒", "🪕", "🪖", "🪗",
        "🪘", "🪚", "🪛",
    ]

    /// Five emoji derived from the non-empty keys. All-empty input yields no fingerprint.
    static func emojis(for keys: [String]) -> [String] {
        let filtered = keys.filter { !$0.isEmpty }
        guard !filtered.isEmpty else { return [] }

        var digest = Data(SHA256.hash(data: Data(filtered.joined(separator: "|").utf8)))
        var indices: [Int] = []
        var offset = 0
        let count = palette.count
        let limit = (Int(UInt16.max) + 1) / count * count

        while indices.count < length {
            if offset + 2 > digest.count {
                digest = Data(SHA256.hash(data: digest))
                offset = 0
            }
            let value = Int(digest[offset]) << 8 | Int(digest[offset + 1])
            offset += 2
            guard value < limit else { continue }

            var index = value % count
            while indices.contains(index) {
                index = (index + 1) % count
            }
            indices.append(index)
        }
        return indices.map { palette[$0] }
    }

    /// Both sides sort by user id, so the pair row is the same on either device.
    static func pairEmojis(me: User, peer: User) -> [String] {
        let (first, second) = me.id < peer.id ? (me, peer) : (peer, me)
        return emojis(for: publicKeys(of: first) + publicKeys(of: second))
    }

    /// A chat fingerprint from the SDK wins, so both peers see the same row; otherwise
    /// fall back to the canonical pair, or to the peer's own keys for a profile.
    static func chatInputs(chat: ChatResponse?, me: User?, peer: User) -> [String] {
        if let fingerprint = chat?.chatFingerprint, !fingerprint.isEmpty {
            return [fingerprint]
        }
        if let me, me.id != peer.id {
            let (first, second) = me.id < peer.id ? (me, peer) : (peer, me)
            return publicKeys(of: first) + publicKeys(of: second)
        }
        return publicKeys(of: peer)
    }

    /// Full 256-bit SHA-256 of the non-empty keys, lowercase hex.
    static func hex(for keys: [String]) -> String {
        let filtered = keys.filter { !$0.isEmpty }
        guard !filtered.isEmpty else { return "" }
        let digest = SHA256.hash(data: Data(filtered.joined(separator: "|").utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// The same hex grouped by eight characters for reading aloud and comparing.
    static func formattedHex(for keys: [String]) -> String {
        let hex = hex(for: keys)
        guard !hex.isEmpty else { return "" }
        return stride(from: 0, to: hex.count, by: 8).map { start in
            let from = hex.index(hex.startIndex, offsetBy: start)
            let end = hex.index(from, offsetBy: min(8, hex.count - start))
            return String(hex[from ..< end])
        }.joined(separator: " ")
    }

    /// Accepts either the five emoji or the hex, ignoring spaces, newlines and case.
    static func matchesClipboard(_ text: String, keys: [String]) -> Bool {
        let normalized = text.filter { !$0.isWhitespace }.lowercased()
        guard !normalized.isEmpty else { return false }
        let expectedEmojis = emojis(for: keys).joined()
        let expectedHex = hex(for: keys)
        return normalized == expectedEmojis || (!expectedHex.isEmpty && normalized == expectedHex)
    }

    private static func publicKeys(of user: User) -> [String] {
        [user.mlKem768PublicKey, user.x448PublicKey, user.ed448PublicKey].filter { !$0.isEmpty }
    }
}
