//
//  MessageGroupingTests.swift
//  Bloom
//

@testable import Bloom
import Foundation
import Testing

@Suite("Message grouping")
struct MessageGroupingTests {
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    private static func item(_ id: Int, minutes: Double, me: Bool = false) -> MessageItem {
        MessageItem(
            id: id,
            content: "message \(id)",
            date: "",
            sentAt: Date(timeIntervalSince1970: 1_700_000_000 + minutes * 60),
            me: me
        )
    }

    @Test("Older messages joining a group keep the row ids of the newer ones")
    func keepsRowIDsWhenPrepending() {
        let first = Self.item(2, minutes: 0)
        let second = Self.item(3, minutes: 1)
        let older = Self.item(1, minutes: -1)

        let page = MessageGrouping.rows(from: [first, second], calendar: Self.calendar)
        let extended = MessageGrouping.rows(from: [older, first, second], calendar: Self.calendar)

        let pageIDs = page.map(\.id)
        let extendedIDs = extended.map(\.id).filter { $0 != .message(older.renderID) }

        #expect(pageIDs == extendedIDs)
    }

    @Test("Marks the first and last message of a group")
    func marksGroupEdges() {
        let rows = MessageGrouping.rows(
            from: [Self.item(1, minutes: 0), Self.item(2, minutes: 1)],
            calendar: Self.calendar
        )

        guard case let .message(_, firstStart, firstEnd) = rows[1],
              case let .message(_, secondStart, secondEnd) = rows[2]
        else {
            Issue.record("expected two message rows after the day header")
            return
        }

        #expect(firstStart)
        #expect(!firstEnd)
        #expect(!secondStart)
        #expect(secondEnd)
    }
}
