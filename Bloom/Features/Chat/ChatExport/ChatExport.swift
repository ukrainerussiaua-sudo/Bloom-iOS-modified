//
//  ChatExport.swift
//  Bloom
//

import Foundation
import SwiftUI

/// The file the share sheet hands out.
nonisolated enum ChatExportFormat: String, CaseIterable, Identifiable, Sendable {
    case json
    case text

    var id: String {
        rawValue
    }

    var title: LocalizedStringKey {
        switch self {
        case .json: "JSON"
        case .text: "Text"
        }
    }

    var fileExtension: String {
        switch self {
        case .json: "json"
        case .text: "txt"
        }
    }
}

/// Builds the copy of a chat and the file the share sheet hands out.
nonisolated enum ChatExport {
    /// The JSON shape: `MessageItem` also carries render-only fields the file does not need.
    private struct Document: Encodable {
        struct Message: Encodable {
            let id: Int
            let sentAt: Date
            let author: String
            let text: String
            let replyToID: Int?
        }

        let chat: String
        let exportedAt: Date
        let messages: [Message]
    }

    nonisolated static func text(title: String, messages: [MessageItem]) -> String {
        var lines: [String] = []
        lines.reserveCapacity(messages.count + 3)
        lines.append(contentsOf: [
            String(localized: "Chat with \(title)"),
            String(localized: "Exported \(Date.now.formatted(date: .abbreviated, time: .shortened))"),
            "",
        ])
        for message in messages where !message.isTyping {
            let time = message.sentAt.formatted(date: .numeric, time: .shortened)
            lines.append("[\(time)] \(author(for: message, title: title)): \(message.content)")
        }
        return lines.joined(separator: "\n")
    }

    /// Rough size of the export without building it: the text plus a timestamp and an author per line.
    nonisolated static func estimatedBytes(_ messages: some Sequence<MessageItem>) -> Int {
        messages.reduce(0) { total, message in
            message.isTyping ? total : total + message.content.utf8.count + 60
        }
    }

    nonisolated static func sizeText(_ bytes: Int) -> String {
        "~" + Int64(bytes).formatted(.byteCount(style: .file))
    }

    private nonisolated static var exportDirectory: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("BloomExports", isDirectory: true)
    }

    nonisolated static func file(
        title: String,
        format: ChatExportFormat,
        messages: [MessageItem]
    ) throws -> URL {
        let data = try payload(title: title, format: format, messages: messages)
        let directory = exportDirectory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory
            .appendingPathComponent("Bloom \(fileName(title)).\(format.fileExtension)")
        try data.write(to: file, options: [.atomic, .completeFileProtection])
        return file
    }

    /// Deletes a file this type wrote, so exported chat data does not linger in the temporary directory.
    nonisolated static func removeFile(at url: URL) {
        guard url.path.hasPrefix(exportDirectory.path) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    private nonisolated static func payload(
        title: String,
        format: ChatExportFormat,
        messages: [MessageItem]
    ) throws -> Data {
        switch format {
        case .text:
            return Data(text(title: title, messages: messages).utf8)
        case .json:
            let document = Document(
                chat: title,
                exportedAt: .now,
                messages: messages.compactMap { message in
                    guard !message.isTyping else { return nil }
                    return Document.Message(
                        id: message.id,
                        sentAt: message.sentAt,
                        author: author(for: message, title: title),
                        text: message.content,
                        replyToID: message.replyToID
                    )
                }
            )
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(document)
        }
    }

    private nonisolated static func author(for message: MessageItem, title: String) -> String {
        message.me ? String(localized: "You") : title
    }

    private nonisolated static func fileName(_ title: String) -> String {
        let name = title
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let fallback = String(localized: "Chat")
        return name.isEmpty ? fallback : name
    }
}
