//
//  EmojiFingerprintTests.swift
//  Bloom
//

@testable import Bloom
import Foundation
import Testing

@Suite("Emoji fingerprint")
struct EmojiFingerprintTests {
    @Test("Palette has 300 unique emoji")
    func paletteIsComplete() {
        #expect(EmojiFingerprint.palette.count == 300)
        #expect(Set(EmojiFingerprint.palette).count == 300)
    }

    @Test("Empty keys produce no fingerprint")
    func emptyKeys() {
        #expect(EmojiFingerprint.emojis(for: []).isEmpty)
        #expect(EmojiFingerprint.emojis(for: ["", ""]).isEmpty)
        #expect(EmojiFingerprint.hex(for: []).isEmpty)
    }

    @Test("Partially empty keys ignore blanks")
    func ignoresEmptyKeys() {
        let key = "abc"
        #expect(EmojiFingerprint.emojis(for: ["", key]) == EmojiFingerprint.emojis(for: [key]))
        #expect(EmojiFingerprint.hex(for: ["", key]) == EmojiFingerprint.hex(for: [key]))
    }

    @Test("Fingerprint is deterministic and has five unique emoji")
    func deterministic() {
        let first = EmojiFingerprint.emojis(for: ["ml-kem", "x448", "ed448"])
        let second = EmojiFingerprint.emojis(for: ["ml-kem", "x448", "ed448"])
        #expect(first == second)
        #expect(first.count == EmojiFingerprint.length)
        #expect(Set(first).count == first.count)
    }

    @Test("Indexes above 255 are reachable")
    func reachesWholePalette() {
        var seen = Set<Int>()
        for index in 0 ..< 500 {
            for emoji in EmojiFingerprint.emojis(for: ["key-\(index)"]) {
                if let position = EmojiFingerprint.palette.firstIndex(of: emoji) {
                    seen.insert(position)
                }
            }
        }
        #expect(seen.count > 250)
        #expect(seen.contains { $0 > 255 })
    }

    @Test("Pair fingerprint is the same on both sides")
    func pairIsSymmetric() {
        let me = user("user_a")
        let peer = user("user_b")
        #expect(EmojiFingerprint.pairEmojis(me: me, peer: peer) == EmojiFingerprint.pairEmojis(me: peer, peer: me))
    }

    @Test("Chat fingerprint wins over the key pair")
    func chatFingerprintWins() {
        let me = user("user_a")
        let peer = user("user_b")
        let chat = chat(fingerprint: "chat-fingerprint")
        #expect(EmojiFingerprint.chatInputs(chat: chat, me: me, peer: peer) == ["chat-fingerprint"])
        #expect(
            EmojiFingerprint.chatInputs(chat: nil, me: me, peer: peer)
                == EmojiFingerprint.chatInputs(chat: nil, me: peer, peer: me)
        )
    }

    @Test("Clipboard matches emoji and hex regardless of spacing and case")
    func matchesClipboard() {
        let keys = ["ml-kem", "x448", "ed448"]
        let emojis = EmojiFingerprint.emojis(for: keys)
        let hex = EmojiFingerprint.hex(for: keys)
        #expect(EmojiFingerprint.matchesClipboard(emojis.joined(separator: " "), keys: keys))
        #expect(EmojiFingerprint.matchesClipboard(emojis.joined(separator: "\n"), keys: keys))
        #expect(EmojiFingerprint.matchesClipboard(hex.uppercased(), keys: keys))
        #expect(EmojiFingerprint.matchesClipboard(EmojiFingerprint.formattedHex(for: keys), keys: keys))
        #expect(!EmojiFingerprint.matchesClipboard("nope", keys: keys))
        #expect(!EmojiFingerprint.matchesClipboard("", keys: keys))
    }

    @Test("Trust store moves unverified to verified to changed")
    func trustStore() {
        let suite = "EmojiFingerprintTests"
        guard let defaults = UserDefaults(suiteName: suite) else {
            Issue.record("Could not create a test defaults suite")
            return
        }
        defaults.removePersistentDomain(forName: suite)

        let store = FingerprintTrustStore(defaults: defaults)
        #expect(store.status(for: "user_1", currentHex: "aaa") == .unverified)
        store.markVerified(userID: "user_1", hex: "aaa")
        #expect(store.status(for: "user_1", currentHex: "aaa") == .verified)
        #expect(store.status(for: "user_1", currentHex: "bbb") == .changed)
        store.reset(userID: "user_1")
        #expect(store.status(for: "user_1", currentHex: "aaa") == .unverified)
    }

    private func user(_ id: String) -> User {
        User(
            id: id,
            username: id,
            displayName: nil,
            description: nil,
            mlKem768PublicKey: "\(id)-ml-kem",
            x448PublicKey: "\(id)-x448",
            ed448PublicKey: "\(id)-ed448",
            date: Date(timeIntervalSince1970: 0)
        )
    }

    private func chat(fingerprint: String) -> ChatResponse {
        ChatResponse(
            rawChat: RawChat(
                id: 1,
                members: nil,
                handshake: nil,
                title: nil,
                type: "direct",
                createdAt: Date(timeIntervalSince1970: 0),
                online: nil,
                lastSeenAt: nil,
                isMuted: nil
            ),
            chatFingerprint: fingerprint
        )
    }
}
