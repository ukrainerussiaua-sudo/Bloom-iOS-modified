//
//  Route.swift
//  Bloom
//
//  Created by Аскольд on 10.08.2026.
//

import SwiftUI

enum Route: Hashable, Identifiable {
    case chatList
    case chat(id: Int)
    case profile(id: String)
    case fingerprint(userID: String)

    var id: Self {
        self
    }
}

/// The stack a profile was pushed into, so its fingerprint link uses the matching route type.
enum FingerprintDestination {
    case chat
    case settings
}

enum ModalRoute: Hashable, Identifiable {
    case newMessage
    case mnemonicQuiz(String)
    case chatExport(chatID: Int)
    case forward(messageID: Int)
    case legalDocument(LegalDocument)

    var id: Self {
        self
    }
}

enum AuthRoute: Hashable {
    case mnemonic
    case mnemonicReveal(String)
    case success(isNewAccount: Bool)
}
