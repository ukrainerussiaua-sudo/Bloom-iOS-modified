//
//  ChatMessageCollectionController+Scale.swift
//  Bloom
//

import UIKit

extension ChatMessageCollectionController {
    /// The feed's bottom in window space, ignoring its own layer transform, so scaling the list
    /// (a thread opened on top of it) never moves the insets.
    var viewportBottom: CGFloat {
        guard let superview = view.superview else { return view.bounds.maxY }
        let size = view.bounds.size
        let rect = CGRect(
            x: view.center.x - size.width / 2,
            y: view.center.y - size.height / 2,
            width: size.width,
            height: size.height
        )
        return superview.convert(rect, to: nil).maxY
    }
}
