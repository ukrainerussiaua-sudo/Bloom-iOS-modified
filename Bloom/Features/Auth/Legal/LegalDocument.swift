//
//  LegalDocument.swift
//  Bloom
//

import SwiftUI

/// A document behind the consent line on the welcome screen.
enum LegalDocument: String, Identifiable, Hashable {
    case privacy
    case terms

    var id: String {
        rawValue
    }

    var title: LocalizedStringKey {
        switch self {
        case .privacy:
            "Privacy Policy"
        case .terms:
            "Terms of Use"
        }
    }

    /// Path on thebloom.pw, which serves the document as markdown.
    var remotePath: String {
        switch self {
        case .privacy:
            "privacy"
        case .terms:
            "tos"
        }
    }

    /// Links inside the consent text are `bloom://privacy` and `bloom://terms`.
    init?(link: URL) {
        guard link.scheme == "bloom", let host = link.host else { return nil }
        self.init(rawValue: host)
    }
}
