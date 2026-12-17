//
//  MessageGrouping.swift
//  Bloom
//

import Foundation

enum MessageGrouping {
    private static let maxGap: TimeInterval = 5 * 60

    static func rows(from messages: some Sequence<MessageItem>, calendar: Calendar = .current) -> [MessageRow] {
        var rows: [MessageRow] = []
        var dayStart: Date?
        var group: [MessageItem] = []

        for message in messages {
            let day = calendar.startOfDay(for: message.sentAt)
            if dayStart != day {
                appendGroup(group, to: &rows)
                group = []
                dayStart = day
                rows.append(.day(date: day, title: title(for: day, calendar: calendar)))
            }

            if let previous = group.last, !belongsTogether(previous, message) {
                appendGroup(group, to: &rows)
                group = []
            }

            group.append(message)
        }

        appendGroup(group, to: &rows)
        return rows
    }

    /// Prepends an older page without regrouping the whole history.
    static func prepend(_ items: [MessageItem], to rows: inout [MessageRow], calendar: Calendar = .current) {
        guard !items.isEmpty else { return }
        var newRows = Self.rows(from: items, calendar: calendar)
        guard !rows.isEmpty else {
            rows = newRows
            return
        }
        guard let lastNew = newRows.last,
              case let .message(lastItem, _, _) = lastNew,
              let firstIndex = rows.firstIndex(where: { !$0.isDay }),
              case let .message(firstItem, _, _) = rows[firstIndex]
        else {
            rows.insert(contentsOf: newRows, at: 0)
            return
        }
        mergePrepended(
            &newRows,
            into: &rows,
            boundary: PrependBoundary(
                firstIndex: firstIndex,
                lastItem: lastItem,
                firstItem: firstItem,
                calendar: calendar
            )
        )
        rows.insert(contentsOf: newRows, at: 0)
    }

    private struct PrependBoundary {
        let firstIndex: Int
        let lastItem: MessageItem
        let firstItem: MessageItem
        let calendar: Calendar
    }

    private static func mergePrepended(
        _ newRows: inout [MessageRow],
        into rows: inout [MessageRow],
        boundary: PrependBoundary
    ) {
        guard boundary.calendar.startOfDay(for: boundary.lastItem.sentAt)
            == boundary.calendar.startOfDay(for: boundary.firstItem.sentAt)
        else { return }
        let hadDay = rows.first?.isDay == true
        if hadDay {
            rows.removeFirst()
        }
        let existingIndex = hadDay ? boundary.firstIndex - 1 : boundary.firstIndex
        guard belongsTogether(boundary.lastItem, boundary.firstItem) else { return }
        if case let .message(item, start, _) = newRows[newRows.count - 1] {
            newRows[newRows.count - 1] = .message(item: item, isGroupStart: start, isGroupEnd: false)
        }
        if case let .message(item, _, end) = rows[existingIndex] {
            rows[existingIndex] = .message(item: item, isGroupStart: false, isGroupEnd: end)
        }
    }

    /// Appends a newer message without regrouping the whole history.
    static func append(_ message: MessageItem, to rows: inout [MessageRow], calendar: Calendar = .current) {
        let day = calendar.startOfDay(for: message.sentAt)
        guard let last = rows.last else {
            rows.append(.day(date: day, title: title(for: day, calendar: calendar)))
            rows.append(.message(item: message, isGroupStart: true, isGroupEnd: true))
            return
        }

        switch last {
        case let .day(date, _):
            if date != day {
                rows.removeLast()
                rows.append(.day(date: day, title: title(for: day, calendar: calendar)))
            }
            rows.append(.message(item: message, isGroupStart: true, isGroupEnd: true))
        case let .message(previous, isGroupStart, _):
            let sameDay = calendar.startOfDay(for: previous.sentAt) == day
            if sameDay, belongsTogether(previous, message) {
                rows[rows.count - 1] = .message(item: previous, isGroupStart: isGroupStart, isGroupEnd: false)
                rows.append(.message(item: message, isGroupStart: false, isGroupEnd: true))
            } else {
                if !sameDay {
                    rows.append(.day(date: day, title: title(for: day, calendar: calendar)))
                }
                rows.append(.message(item: message, isGroupStart: true, isGroupEnd: true))
            }
        }
    }

    private static func belongsTogether(_ previous: MessageItem, _ message: MessageItem) -> Bool {
        previous.me == message.me && message.sentAt.timeIntervalSince(previous.sentAt) <= maxGap
    }

    private static func appendGroup(_ group: [MessageItem], to rows: inout [MessageRow]) {
        for (index, item) in group.enumerated() {
            rows.append(.message(
                item: item,
                isGroupStart: index == 0,
                isGroupEnd: index == group.count - 1
            ))
        }
    }

    private static func title(for date: Date, calendar: Calendar) -> String {
        if calendar.isDateInToday(date) {
            return String(localized: "Today")
        }
        if calendar.isDateInYesterday(date) {
            return String(localized: "Yesterday")
        }
        return date.formatted(.dateTime.day().month(.wide))
    }
}
