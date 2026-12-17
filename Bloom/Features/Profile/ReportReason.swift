//
//  ReportReason.swift
//  Bloom
//

import SwiftUI

/// Reasons accepted by the backend report endpoint.
enum ReportReason: String, CaseIterable {
    case spam
    case harassment
    case illegalContent = "illegal_content"
    case scam
    case other

    var title: LocalizedStringKey {
        switch self {
        case .spam: "Spam"
        case .harassment: "Harassment"
        case .illegalContent: "Illegal content"
        case .scam: "Scam"
        case .other: "Other"
        }
    }
}
