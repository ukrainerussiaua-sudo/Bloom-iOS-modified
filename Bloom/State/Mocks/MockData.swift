//
//  MockData.swift
//  Bloom
//

#if DEBUG
    import CryptoKit
    import Foundation

    enum MockScenario: String {
        case normal
        case empty
        case error
        case large

        static let current: MockScenario = {
            guard let raw = ProcessInfo.processInfo.arguments
                .first(where: { $0.hasPrefix("-MockScenario=") })?
                .split(separator: "=", maxSplits: 1)
                .last
            else {
                return .normal
            }
            return MockScenario(rawValue: String(raw)) ?? .normal
        }()
    }

    enum MockData {
        static let mnemonic = """
        witch collapse practice feed shame open despair creek road again ice least
        """

        static let me = makeUser(
            id: "user_me",
            username: "mira",
            displayName: "Mira Volkova"
        )

        static let people = [
            makeUser(
                id: "user_1",
                username: "nina",
                displayName: "Nina Petrova"
            ),
            makeUser(
                id: "user_2",
                username: "oleg",
                displayName: "Oleg"
            ),
            makeUser(id: "user_3", username: "group", displayName: "Design team 🎨"),
            makeUser(
                id: "user_4",
                username: "long_name",
                displayName: "Alexandra Konstantinopolskaya"
            ),
            makeUser(
                id: "user_5",
                username: "sam",
                displayName: "Sam"
            ),
            makeUser(id: "user_6", username: "katya", displayName: "Katya Sokolova"),
            makeUser(id: "user_7", username: "ivan", displayName: "Ivan"),
            makeUser(id: "user_8", username: "lena", displayName: "Lena Morozova"),
            makeUser(id: "user_9", username: "pavel", displayName: "Pavel Orlov"),
            makeUser(id: "user_10", username: "sofia", displayName: "Sofia"),
            makeUser(id: "user_11", username: "timur", displayName: "Timur Aliyev"),
            makeUser(id: "user_12", username: "vera", displayName: "Vera Kim"),
        ]

        static func encodedChats(
            mutedChatIDs: Set<Int> = [], pinnedChatIDs: Set<Int> = [], pinnedAt: [Int: Date] = [:]
        ) throws -> Data {
            let count: Int = switch MockScenario.current {
            case .empty: 0
            case .normal, .error: people.count
            case .large: 40
            }
            let chats = (0 ..< count).map {
                makeChat(
                    index: $0,
                    isMuted: mutedChatIDs.contains($0 + 1),
                    isPinned: pinnedChatIDs.contains($0 + 1),
                    pinnedAt: pinnedAt[$0 + 1]
                )
            }
            let data = try encoder().encode(chats)
            assert(
                (try? BloomRootJSON.makeDecoder().decode([ChatResponse].self, from: data))?.count == chats.count,
                "Mock chat payload no longer matches the ChatResponse contract"
            )
            return data
        }

        static func encoded(_ user: User) throws -> Data {
            try encoder().encode(user)
        }

        static func encoded(_ users: [User]) throws -> Data {
            try encoder().encode(users)
        }

        static func encoded(_ chat: MockChat) throws -> Data {
            try encoder().encode(chat)
        }

        static func chat(with user: User) -> MockChat {
            MockChat(
                id: 1000 + (people.firstIndex { $0.id == user.id } ?? 0),
                title: nil,
                type: "direct",
                createdAt: .now,
                me: me,
                recipient: user,
                lastMessage: nil,
                isMuted: false,
                isPinned: false,
                pinnedAt: nil
            )
        }

        static func encoded(_ messages: [DecryptedMessageWithReply]) throws -> Data {
            try encoder().encode(messages)
        }

        static func encoded(_ message: DecryptedMessageWithReply) throws -> Data {
            try encoder().encode(message)
        }

        static func messages(forChatID chatID: Int) -> [DecryptedMessageWithReply] {
            guard MockScenario.current != .empty else { return [] }

            let recipient = people[max(chatID - 1, 0) % people.count]
            let count = 40
            let now = Date()

            let messages = (0 ..< count).map { index in
                let date = now.addingTimeInterval(-TimeInterval(count - index) * 60)
                let isMine = index.isMultiple(of: 3)
                return DecryptedMessageWithReply(
                    message: DecryptedMessage(
                        id: chatID * 1000 + index + 1,
                        content: isMine
                            ? "Reply #\(index + 1)"
                            : "Message #\(index + 1) from \(recipient.displayName ?? recipient.username)",
                        authorId: isMine ? me.id : recipient.id,
                        timestamp: Int64(date.timeIntervalSince1970 * 1000),
                        createdAt: date
                    ),
                    seen: isMine && index >= count - 12 ? date.addingTimeInterval(90) : nil
                )
            }
            // Seed one thread so replies and quotes are visible in mock mode.
            return seededReplies(messages)
        }

        private static func seededReplies(_ messages: [DecryptedMessageWithReply]) -> [DecryptedMessageWithReply] {
            guard messages.count >= 8 else { return messages }
            var result = messages
            let parentIndex = messages.count - 8
            let parent = result[parentIndex].message
            let firstReplyIndex = messages.count - 3
            let secondReplyIndex = messages.count - 2
            let lastReplyIndex = messages.count - 1

            // Two replies to the root and one reply to a reply, all in the same flat thread.
            for index in [firstReplyIndex, secondReplyIndex] {
                result[index].replyTo = parent
                result[index].message.threadRootId = parent.id
            }
            result[lastReplyIndex].replyTo = result[secondReplyIndex].message
            result[lastReplyIndex].message.threadRootId = parent.id

            let thread = MessageThreadInfo(
                rootId: parent.id,
                replyCount: 3,
                lastReplyId: result[lastReplyIndex].id
            )
            result[parentIndex].message.thread = thread
            for index in [firstReplyIndex, secondReplyIndex, lastReplyIndex] {
                result[index].message.thread = thread
            }
            return result
        }

        private static func encoder() -> JSONEncoder {
            BloomRootJSON.makeEncoder()
        }

        private static func makeUser(
            id: String,
            username: String,
            displayName: String
        ) -> User {
            User(
                id: id,
                username: username,
                displayName: displayName,
                description: nil,
                mlKem768PublicKey: mockKey(id, "ml-kem"),
                x448PublicKey: mockKey(id, "x448"),
                ed448PublicKey: mockKey(id, "ed448"),
                date: Date(timeIntervalSince1970: 1_700_000_000)
            )
        }

        private static func mockKey(_ id: String, _ purpose: String) -> String {
            let digest = SHA256.hash(data: Data("\(id)|\(purpose)".utf8))
            return digest.map { String(format: "%02x", $0) }.joined()
        }

        private static func makeChat(
            index: Int, isMuted: Bool = false, isPinned: Bool = false, pinnedAt: Date? = nil
        ) -> MockChat {
            let recipient = people[index % people.count]
            let date = Date().addingTimeInterval(-TimeInterval(index + 1) * 60)
            let lastMessage = DecryptedMessageWithReply(
                message: DecryptedMessage(
                    id: index + 1,
                    content: "Mock message #\(index + 1)",
                    authorId: recipient.id,
                    timestamp: Int64(date.timeIntervalSince1970 * 1000),
                    createdAt: date
                )
            )
            return MockChat(
                id: index + 1,
                title: nil,
                type: "direct",
                createdAt: date,
                me: me,
                recipient: recipient,
                lastMessage: lastMessage,
                isMuted: isMuted,
                isPinned: isPinned,
                pinnedAt: pinnedAt
            )
        }
    }

#endif
