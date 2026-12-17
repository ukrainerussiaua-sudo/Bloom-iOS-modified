//
//  ProfileView+Toolbar.swift
//  Bloom
//

import SwiftUI

extension ProfileView {
    /// Only your own profile, opened from Settings, offers editing; a peer profile never does.
    @ToolbarContentBuilder
    func profileToolbar(isEditing: Binding<Bool>) -> some ToolbarContent {
        if isMe {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isEditing.wrappedValue = true
                } label: {
                    Text("Edit")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                }
                .tint(Theme.colors.text)
                .accessibilityIdentifier("profileEditButton")
            }
        }
    }
}
